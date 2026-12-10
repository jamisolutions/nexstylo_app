import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/mock_exchange_returns.dart';
import '../data/mock_products.dart';
import '../data/mock_tracking_data.dart';
import '../core/network/api_exception.dart';
import '../models/address_model.dart';
import '../models/api/request_mapper.dart';
import '../models/exchange_return_model.dart';
import '../models/order_model.dart';
import '../models/request_item_model.dart';
import '../models/request_status_model.dart';
import '../services/returns_api.dart';

enum RequestFilter { all, exchange, returns }

extension RequestFilterX on RequestFilter {
  String get label {
    switch (this) {
      case RequestFilter.all:
        return 'All';
      case RequestFilter.exchange:
        return 'Exchange';
      case RequestFilter.returns:
        return 'Return';
    }
  }
}

/// Why an order (or one of its items) can / cannot be exchanged or returned.
enum Eligibility { eligible, notDelivered, windowClosed, alreadyRequested }

extension EligibilityX on Eligibility {
  String get message {
    switch (this) {
      case Eligibility.eligible:
        return 'Eligible for exchange / return';
      case Eligibility.notDelivered:
        return 'Exchange / return is available once the order is delivered';
      case Eligibility.windowClosed:
        return 'The ${ReturnPolicy.windowDays}-day exchange / return window '
            'for this order has closed';
      case Eligibility.alreadyRequested:
        return 'All items in this order already have a request';
    }
  }
}

/// The in-progress (unsubmitted) request, shared by the four workflow steps
/// so nothing is lost when navigating back and forth.
class ExchangeReturnDraft {
  final String orderId;

  /// lineKey -> units selected.
  final Map<String, int> quantities = {};
  RequestType? type;

  /// lineKey -> replacement size (exchange only).
  final Map<String, String> sizes = {};

  /// lineKey -> reason.
  final Map<String, ReturnReason> reasons = {};
  String details = '';
  final List<String> photos = [];
  Address? pickupAddress;

  ExchangeReturnDraft(this.orderId);

  bool isSelected(String key) => quantities.containsKey(key);

  bool get needsExplanation => reasons.values.contains(ReturnReason.other);
}

/// Owns exchange / return request history (fixtures + locally submitted
/// requests) and the current draft. Everything is simulated: no request is
/// sent anywhere, and refunds are display values only.
class ExchangeReturnProvider extends ChangeNotifier {
  static const _prefsKey = 'nexstylo_exchange_returns_v1';

  /// Simulated network latency for submission.
  static Duration submitDelay = const Duration(milliseconds: 900);

  /// Remote mode: history comes from the backend (returns = order statuses,
  /// exchanges = `my-exchanges`); nothing is simulated or persisted locally.
  final bool remote;

  /// Reloads the order list (returns live on the order) and returns it.
  final Future<List<Order>> Function()? _ordersLoader;

  ExchangeReturnProvider({
    this.remote = false,
    Future<List<Order>> Function()? ordersLoader,
  }) : _ordersLoader = ordersLoader,
       _requests = remote ? [] : List.of(kMockExchangeReturns);

  final List<ExchangeReturnRequest> _requests;
  bool _loading = false;
  String? _error;
  bool get loading => _loading;
  String? get error => _error;

  /// Server eligibility per order line (sizes in stock), remote only.
  final Map<String, ExchangeEligibility> _eligibility = {};
  final Set<String> _eligibilityLoading = {};
  bool isLoadingSizes(String lineKey) => _eligibilityLoading.contains(lineKey);

  /// PhonePe URL when the last exchange needs the price difference paid.
  String? pendingPaymentUrl;

  /// Rebuilds the history from [orders] (returns) + `GET my-exchanges`.
  Future<void> loadFromServer(List<Order> orders) async {
    if (!remote) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final list = <ExchangeReturnRequest>[
        for (final o in orders) ?returnRequestFromOrder(o),
      ];
      for (final e in await ReturnsApi.myExchanges()) {
        final r = exchangeRequestFromApi(e, orders);
        if (r != null) list.add(r);
      }
      _requests
        ..clear()
        ..addAll(list);
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Could not load your requests.';
    }
    _loading = false;
    notifyListeners();
  }

  /// Sign-out: forget everything.
  void resetAccount() {
    _requests.clear();
    _eligibility.clear();
    _draft = null;
    pendingPaymentUrl = null;
    _error = null;
    notifyListeners();
  }

  /// Pull-to-refresh / on-open reload (no-op in demo mode).
  Future<void> refresh() => remote ? _refresh() : Future<void>.value();

  Future<void> _refresh() async {
    final loader = _ordersLoader;
    if (loader == null) return;
    await loadFromServer(await loader());
  }

  /// Cancels a request on the server (return pickup / exchange). Returns the
  /// server message on failure, null on success.
  Future<String?> cancelRequest(String id, {required String orderDbId}) async {
    try {
      if (id.startsWith('RET-')) {
        await ReturnsApi.cancelReturn(orderDbId);
      } else {
        await ReturnsApi.cancelExchange(id);
      }
    } on ApiException catch (e) {
      return e.message;
    }
    await _refresh();
    return null;
  }

  /// Whether the customer may still cancel [r] (server rules).
  bool canCancel(ExchangeReturnRequest r, Order? order) {
    if (!remote) return false;
    if (r.isExchange) {
      return r.status == RequestStatus.submitted ||
          r.status == RequestStatus.pickupScheduled;
    }
    return order != null &&
        kReturnCancellableStatuses.contains(order.rawStatus);
  }

  Future<void> _fetchEligibility(Order order, OrderItem item) async {
    if (!remote ||
        item.lineItemIds.isEmpty ||
        _eligibility.containsKey(item.lineKey) ||
        !_eligibilityLoading.add(item.lineKey)) {
      return;
    }
    notifyListeners();
    try {
      _eligibility[item.lineKey] = await ReturnsApi.exchangeEligibility(
        order.dbId,
        item.lineItemIds.first,
      );
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      _eligibilityLoading.remove(item.lineKey);
      notifyListeners();
    }
  }

  /// Sizes offered for exchanging [item]: in-stock sizes from the server in
  /// remote mode (the current size is excluded), else the demo product.
  List<String> sizesFor(OrderItem item) {
    if (!remote) return exchangeSizesFor(item);
    final e = _eligibility[item.lineKey];
    if (e == null) return const [];
    return e.availableSizes.keys.where((z) => z != item.size).toList();
  }

  bool sizeAvailable(OrderItem item, String size) {
    if (!remote) return isSizeAvailable(item, size);
    return (_eligibility[item.lineKey]?.availableSizes[size] ?? 0) > 0;
  }

  RequestFilter _filter = RequestFilter.all;
  ExchangeReturnDraft? _draft;
  bool _submitting = false;

  // ---- History ------------------------------------------------------------

  /// Newest first.
  List<ExchangeReturnRequest> get requests {
    final list = List.of(_requests);
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  RequestFilter get filter => _filter;

  void setFilter(RequestFilter f) {
    _filter = f;
    notifyListeners();
  }

  bool _matches(ExchangeReturnRequest r, RequestFilter f) {
    switch (f) {
      case RequestFilter.all:
        return true;
      case RequestFilter.exchange:
        return r.type == RequestType.exchange;
      case RequestFilter.returns:
        return r.type == RequestType.returnItem;
    }
  }

  int countFor(RequestFilter f) =>
      _requests.where((r) => _matches(r, f)).length;

  List<ExchangeReturnRequest> get visibleRequests =>
      requests.where((r) => _matches(r, _filter)).toList();

  ExchangeReturnRequest? byId(String id) {
    for (final r in _requests) {
      if (r.id == id) return r;
    }
    return null;
  }

  List<ExchangeReturnRequest> requestsForOrder(String orderId) =>
      requests.where((r) => r.orderId == orderId).toList();

  // ---- Eligibility --------------------------------------------------------

  /// Units of a line already covered by a non-cancelled request.
  int requestedQuantity(String orderId, String lineKey) {
    var total = 0;
    for (final r in _requests) {
      if (r.orderId != orderId || r.status == RequestStatus.cancelled) {
        continue;
      }
      for (final i in r.items) {
        if (i.lineKey == lineKey) total += i.quantity;
      }
    }
    return total;
  }

  int remainingQuantity(Order order, OrderItem item) {
    final left = item.quantity - requestedQuantity(order.id, item.lineKey);
    return left < 0 ? 0 : left;
  }

  Eligibility orderEligibility(Order order, {DateTime? now}) {
    if (remote && order.rawStatus != 'Delivered') {
      return Eligibility.notDelivered;
    }
    if (order.status != OrderStatus.delivered || order.deliveredAt == null) {
      return Eligibility.notDelivered;
    }
    if (!ReturnPolicy.isWithinWindow(order.deliveredAt!, now)) {
      return Eligibility.windowClosed;
    }
    final anyLeft = order.items.any((i) => remainingQuantity(order, i) > 0);
    return anyLeft ? Eligibility.eligible : Eligibility.alreadyRequested;
  }

  bool isItemEligible(Order order, OrderItem item, {DateTime? now}) =>
      orderEligibility(order, now: now) == Eligibility.eligible &&
      remainingQuantity(order, item) > 0;

  // ---- Refund allocation --------------------------------------------------

  /// Simulated refundable amount for [units] (lineKey -> qty) of [order]:
  /// the price actually paid minus each line's proportional share of the
  /// order-level coupon. Never uses MRP and never exceeds what was paid for
  /// the goods (shipping is not refunded).
  static int allocateRefundP(Order order, Map<String, int> units) {
    final subtotal = order.price.subtotalP;
    final coupon = order.price.couponDiscountP;
    var total = 0;
    units.forEach((key, qty) {
      final item = order.itemByKey(key);
      if (item == null || qty <= 0) return;
      final q = qty > item.quantity ? item.quantity : qty;
      final paid = item.priceP * q;
      final share = subtotal <= 0 ? 0 : (coupon * paid / subtotal).round();
      final value = paid - share;
      total += value < 0 ? 0 : value;
    });
    final cap = order.price.totalPayableP - order.price.shippingP;
    if (total > cap) total = cap < 0 ? 0 : cap;
    return total;
  }

  // ---- Draft --------------------------------------------------------------

  ExchangeReturnDraft? get draft => _draft;
  bool get isSubmitting => _submitting;

  /// Starts (or resumes) a draft for [order].
  void startDraft(Order order) {
    if (_draft?.orderId == order.id) return;
    _draft = ExchangeReturnDraft(order.id)..pickupAddress = order.address;
    final eligible = order.items
        .where((i) => isItemEligible(order, i))
        .toList();
    // Pre-select the only eligible item for convenience.
    if (eligible.length == 1) {
      _draft!.quantities[eligible.first.lineKey] = 1;
      unawaited(_fetchEligibility(order, eligible.first));
    }
    _draft!.type = RequestType.exchange;
    notifyListeners();
  }

  void discardDraft() {
    _draft = null;
    notifyListeners();
  }

  void toggleItem(Order order, OrderItem item) {
    final d = _draft;
    if (d == null || !isItemEligible(order, item)) return;
    if (d.isSelected(item.lineKey)) {
      d.quantities.remove(item.lineKey);
      d.sizes.remove(item.lineKey);
      d.reasons.remove(item.lineKey);
    } else {
      d.quantities[item.lineKey] = 1;
      unawaited(_fetchEligibility(order, item));
    }
    notifyListeners();
  }

  /// Sets the units requested, bounded by the remaining eligible quantity.
  void setItemQuantity(Order order, OrderItem item, int qty) {
    final d = _draft;
    if (d == null || !d.isSelected(item.lineKey)) return;
    final max = remainingQuantity(order, item);
    d.quantities[item.lineKey] = qty.clamp(1, max < 1 ? 1 : max);
    notifyListeners();
  }

  void setType(RequestType type) {
    final d = _draft;
    if (d == null) return;
    d.type = type;
    notifyListeners();
  }

  void setReplacementSize(String lineKey, String size) {
    _draft?.sizes[lineKey] = size;
    notifyListeners();
  }

  void setReason(String lineKey, ReturnReason reason) {
    _draft?.reasons[lineKey] = reason;
    notifyListeners();
  }

  void setDetails(String text) {
    final d = _draft;
    if (d == null) return;
    d.details = text.length > ReturnPolicy.maxDetailsLength
        ? text.substring(0, ReturnPolicy.maxDetailsLength)
        : text;
    notifyListeners();
  }

  /// Adds photo references, respecting the max count. Returns how many
  /// were actually added.
  int addPhotos(List<String> paths) {
    final d = _draft;
    if (d == null) return 0;
    var added = 0;
    for (final p in paths) {
      if (d.photos.length >= ReturnPolicy.maxPhotos) break;
      if (d.photos.contains(p)) continue;
      d.photos.add(p);
      added++;
    }
    if (added > 0) notifyListeners();
    return added;
  }

  void removePhoto(String path) {
    _draft?.photos.remove(path);
    notifyListeners();
  }

  void setPickupAddress(Address address) {
    _draft?.pickupAddress = address;
    notifyListeners();
  }

  /// Selected order lines of the draft, in order.
  List<OrderItem> selectedItems(Order order) {
    final d = _draft;
    if (d == null) return const [];
    return order.items.where((i) => d.isSelected(i.lineKey)).toList();
  }

  /// Sizes offered for exchanging [item] (from the live product model).
  static List<String> exchangeSizesFor(OrderItem item) {
    final product = productById(item.productId);
    if (product == null || product.sizes.isEmpty) return [item.size];
    return product.sizes;
  }

  static bool isSizeAvailable(OrderItem item, String size) {
    final product = productById(item.productId);
    if (product == null) return size == item.size;
    return product.inStock &&
        product.sizes.contains(size) &&
        product.isVariantAvailable(item.color, size);
  }

  // ---- Step validation (null = valid) -------------------------------------

  String? validateSelection(Order order) {
    final d = _draft;
    if (d == null) return 'Please start a new request';
    final elig = orderEligibility(order);
    if (elig != Eligibility.eligible) return elig.message;
    if (d.quantities.isEmpty) return 'Select at least one item';
    for (final entry in d.quantities.entries) {
      final item = order.itemByKey(entry.key);
      if (item == null) return 'Selected item is no longer in this order';
      final left = remainingQuantity(order, item);
      if (left <= 0) return '${item.name} already has a request';
      if (entry.value > left) {
        return 'You can request at most $left unit(s) of ${item.name}';
      }
    }
    if (d.type == null) return 'Choose Exchange or Return';
    if (d.type == RequestType.exchange) {
      for (final key in d.quantities.keys) {
        final item = order.itemByKey(key)!;
        final size = d.sizes[key];
        if (size == null) return 'Select an exchange size for ${item.name}';
        if (!sizeAvailable(item, size)) {
          return 'Size $size is unavailable for ${item.name}';
        }
      }
    }
    return null;
  }

  String? validateReasons(Order order) {
    final d = _draft;
    if (d == null) return 'Please start a new request';
    for (final key in d.quantities.keys) {
      if (!d.reasons.containsKey(key)) {
        final name = order.itemByKey(key)?.name ?? 'each item';
        return 'Select a reason for $name';
      }
    }
    return null;
  }

  String? validateDetails() {
    final d = _draft;
    if (d == null) return 'Please start a new request';
    if (d.needsExplanation && d.details.trim().isEmpty) {
      return 'Please tell us more about the "Other reason"';
    }
    return null;
  }

  String? validateAll(Order order) =>
      validateSelection(order) ?? validateReasons(order) ?? validateDetails();

  // ---- Submission ---------------------------------------------------------

  /// Validates and stores the draft as a new request (simulated). Throws a
  /// [StateError] with a user-facing message when invalid or when a
  /// submission is already running.
  Future<ExchangeReturnRequest> submit(Order order) async {
    if (_submitting) throw StateError('Your request is already being sent');
    final d = _draft;
    if (d == null || d.orderId != order.id) {
      throw StateError('Please start a new request');
    }
    final error = validateAll(order);
    if (error != null) throw StateError(error);

    _submitting = true;
    notifyListeners();
    try {
      if (remote) return await _submitRemote(order, d);
      await Future<void>.delayed(submitDelay);

      // Re-check quantities after the delay to block duplicates.
      final dupError = validateSelection(order);
      if (dupError != null) throw StateError(dupError);

      final now = DateTime.now();
      final type = d.type!;
      final items = <RequestItem>[];
      for (final item in order.items) {
        final qty = d.quantities[item.lineKey];
        if (qty == null) continue;
        items.add(
          RequestItem(
            item: item,
            quantity: qty,
            reason: d.reasons[item.lineKey]!,
            replacement: type == RequestType.exchange
                ? ReplacementVariant(
                    color: item.color,
                    size: d.sizes[item.lineKey]!,
                  )
                : null,
          ),
        );
      }

      final request = ExchangeReturnRequest(
        id: _generateId(now),
        orderId: order.id,
        type: type,
        items: items,
        details: d.details.trim(),
        photos: List.unmodifiable(d.photos),
        pickupAddress: d.pickupAddress ?? order.address,
        createdAt: now,
        status: RequestStatus.submitted,
        statusTimes: {RequestStatus.submitted: now},
        refundableP: type == RequestType.returnItem
            ? allocateRefundP(order, Map.of(d.quantities))
            : 0,
        paymentLabel: order.paymentLabel,
      );

      _requests.add(request);
      _draft = null; // history is kept; only the draft is reset
      await _persist();
      return request;
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }

  /// Real submission. A return covers the whole order (one reason — the
  /// first item's); an exchange creates one backend request per unit.
  Future<ExchangeReturnRequest> _submitRemote(
    Order order,
    ExchangeReturnDraft d,
  ) async {
    pendingPaymentUrl = null;
    final selected = order.items.where((i) => d.isSelected(i.lineKey)).toList();
    String? firstExchangeId;
    try {
      if (d.type == RequestType.returnItem) {
        final reason = d.reasons[selected.first.lineKey] ?? ReturnReason.other;
        await ReturnsApi.requestReturn(
          order.dbId,
          reason: apiReasonKey(reason),
          comment: d.details,
        );
      } else {
        for (final item in selected) {
          final units = d.quantities[item.lineKey] ?? 1;
          for (var u = 0; u < units && u < item.lineItemIds.length; u++) {
            final started = await ReturnsApi.requestExchange(
              order.dbId,
              lineItemId: item.lineItemIds[u],
              targetSize: d.sizes[item.lineKey]!,
              reason: d.details.isNotEmpty
                  ? d.details
                  : (d.reasons[item.lineKey]?.label ?? ''),
            );
            firstExchangeId ??= '${started.exchange['_id'] ?? ''}';
            if (started.needsPayment) {
              pendingPaymentUrl ??= started.paymentRedirectUrl;
            }
          }
        }
      }
    } on ApiException catch (e) {
      await _refresh();
      throw StateError(e.message);
    }
    await _refresh();
    _draft = null;
    final created = d.type == RequestType.returnItem
        ? byId('RET-${order.id}')
        : (firstExchangeId == null ? null : byId(firstExchangeId)) ??
              requestsForOrder(order.id).firstOrNull;
    if (created == null) {
      throw StateError('Request sent. Check My Exchanges & Returns shortly.');
    }
    return created;
  }

  String _generateId(DateTime now) {
    final date = DateFormat('yyyyMMdd').format(now);
    var seq = now.millisecondsSinceEpoch % 10000;
    String id() => 'NEXR$date${seq.toString().padLeft(4, '0')}';
    while (byId(id()) != null) {
      seq = (seq + 1) % 10000;
    }
    return id();
  }

  // ---- Demo-only status simulation ---------------------------------------

  /// Moves a request one step forward. Only invoked explicitly from a
  /// debug-build demo control — never because a screen was opened.
  Future<void> simulateNextStatus(String id) async {
    final idx = _requests.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    final r = _requests[idx];
    if (r.status.isFinal) return;
    final now = DateTime.now();
    final times = Map.of(r.statusTimes);
    ExchangeReturnRequest next;
    switch (r.status) {
      case RequestStatus.submitted:
        times[RequestStatus.pickupScheduled] = now;
        final tomorrow = now.add(const Duration(days: 1));
        next = r.copyWith(
          status: RequestStatus.pickupScheduled,
          statusTimes: times,
          pickup: PickupInfo(
            scheduledFor: DateTime(
              tomorrow.year,
              tomorrow.month,
              tomorrow.day,
              11,
            ),
            partner: kMockCourier,
            trackingId:
                'NXS${(now.millisecondsSinceEpoch % 10000000000).toString().padLeft(10, '0')}',
          ),
        );
        break;
      case RequestStatus.pickupScheduled:
        times[RequestStatus.pickedUp] = now;
        next = r.copyWith(
          status: RequestStatus.pickedUp,
          statusTimes: times,
          pickup: r.pickup?.copyWith(pickedUpAt: now),
        );
        break;
      case RequestStatus.pickedUp:
        times[RequestStatus.underReview] = now;
        next = r.copyWith(
          status: RequestStatus.underReview,
          statusTimes: times,
        );
        break;
      case RequestStatus.underReview:
        if (r.isExchange) {
          times[RequestStatus.exchangeCompleted] = now;
          next = r.copyWith(
            status: RequestStatus.exchangeCompleted,
            statusTimes: times,
            completion: CompletionInfo(
              completedAt: now,
              deliveredAt: now,
              courierPartner: kMockCourier,
              trackingId:
                  'NXS${(now.microsecondsSinceEpoch % 10000000000).toString().padLeft(10, '0')}',
            ),
          );
        } else {
          times[RequestStatus.refunded] = now;
          next = r.copyWith(
            status: RequestStatus.refunded,
            statusTimes: times,
            refund: RefundInfo(
              amountP: r.refundableP,
              method: 'Original Payment Method (${r.paymentLabel})',
              refundedAt: now,
            ),
          );
        }
        break;
      default:
        return;
    }
    _requests[idx] = next;
    notifyListeners();
    await _persist();
  }

  // ---- Persistence --------------------------------------------------------

  Future<void> load() async {
    if (remote) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return;
    try {
      final list = (jsonDecode(raw) as List)
          .map((e) => ExchangeReturnRequest.fromJson(e as Map<String, dynamic>))
          .toList();
      // Stored requests (and status changes) take precedence over fixtures.
      final ids = list.map((r) => r.id).toSet();
      _requests
        ..removeWhere((r) => ids.contains(r.id))
        ..addAll(list);
      notifyListeners();
    } catch (_) {
      // Ignore corrupt history.
    }
  }

  Future<void> _persist() async {
    if (remote) return;
    final prefs = await SharedPreferences.getInstance();
    final fixtureIds = kMockExchangeReturns.map((r) => r.id).toSet();
    // Persist user requests plus any fixture whose status was simulated.
    final toSave = _requests.where((r) {
      if (!fixtureIds.contains(r.id)) return true;
      final original = kMockExchangeReturns.firstWhere((f) => f.id == r.id);
      return original.status != r.status;
    }).toList();
    await prefs.setString(
      _prefsKey,
      jsonEncode(toSave.map((r) => r.toJson()).toList()),
    );
  }
}
