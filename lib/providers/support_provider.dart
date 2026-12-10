import 'package:flutter/foundation.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/support_models.dart';

/// The customer's support tickets (`create-support-ticket`,
/// `get-support-tickets`, `get-support-ticket-thread/:id`,
/// `send-support-message/:id`, `delete-support-ticket/:id`).
///
/// The backend also has an SSE stream (`support-stream`); the app refreshes
/// the open thread by polling instead.
class SupportProvider extends ChangeNotifier {
  SupportProvider({ApiClient? api}) : _api = api;

  final ApiClient? _api;
  ApiClient get _client => _api ?? ApiClient.instance;

  final List<SupportTicket> tickets = [];
  bool loading = false;
  String? error;
  int _page = 1;
  int _totalPages = 1;

  bool get hasMore => _page < _totalPages;

  SupportTicket? byId(String id) {
    for (final t in tickets) {
      if (t.id == id) return t;
    }
    return null;
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await _fetch(1);
    } on ApiException catch (e) {
      error = e.message;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (!hasMore || loading) return;
    loading = true;
    notifyListeners();
    try {
      await _fetch(_page + 1);
    } on ApiException catch (e) {
      error = e.message;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _fetch(int page) async {
    final res = await _client.get(
      'get-support-tickets',
      query: {'page': page, 'limit': 10},
    );
    if (page == 1) tickets.clear();
    for (final e in res.list) {
      if (e is Map) {
        final t = SupportTicket.fromJson(Map<String, dynamic>.from(e));
        final i = tickets.indexWhere((x) => x.id == t.id);
        if (i == -1) {
          tickets.add(t);
        } else {
          tickets[i] = t.withThread(tickets[i].thread);
        }
      }
    }
    final pg = res.map['pagination'];
    _page = pg is Map && pg['currentPage'] is num
        ? (pg['currentPage'] as num).toInt()
        : page;
    _totalPages = pg is Map && pg['totalPages'] is num
        ? (pg['totalPages'] as num).toInt()
        : 1;
  }

  /// Raises a ticket. [imagePaths] (max 3) are uploaded as `images`.
  /// Returns the new ticket's id, or throws [ApiException].
  Future<String> create({
    required String name,
    required String email,
    required String mobile,
    required String relatedTo,
    String? orderId,
    required String description,
    List<String> imagePaths = const [],
  }) async {
    final res = await _client.multipart(
      'create-support-ticket',
      fields: {
        'name': name.trim(),
        'email': email.trim(),
        'mobile': mobile.trim(),
        'relatedTo': relatedTo,
        if (relatedTo == 'orders' && (orderId ?? '').trim().isNotEmpty)
          'orderId': orderId!.trim(),
        'description': description.trim(),
      },
      fileList: [for (final p in imagePaths.take(3)) MapEntry('images', p)],
    );
    final data = res.map['data'];
    final t = SupportTicket.fromJson(
      data is Map ? Map<String, dynamic>.from(data) : const {},
    );
    tickets.insert(0, t);
    notifyListeners();
    return t.id;
  }

  /// Loads (or refreshes) the chat thread of [id].
  Future<void> loadThread(String id) async {
    try {
      final res = await _client.get('get-support-ticket-thread/$id');
      final data = res.map['data'];
      if (data is Map) {
        _store(SupportTicket.fromJson(Map<String, dynamic>.from(data)));
      }
      error = null;
    } on ApiException catch (e) {
      error = e.message;
    }
    notifyListeners();
  }

  void _store(SupportTicket t) {
    final i = tickets.indexWhere((x) => x.id == t.id);
    if (i == -1) {
      tickets.insert(0, t);
    } else {
      tickets[i] = t;
    }
  }

  /// Sends a chat message (text and/or up to 5 images). Returns an error
  /// message, or null on success.
  Future<String?> send(
    String id, {
    String text = '',
    List<String> imagePaths = const [],
  }) async {
    if (text.trim().isEmpty && imagePaths.isEmpty) {
      return 'Type a message or attach an image';
    }
    try {
      final res = await _client.multipart(
        'send-support-message/$id',
        fields: {'text': text.trim()},
        fileList: [for (final p in imagePaths.take(5)) MapEntry('images', p)],
      );
      final data = res.map['data'];
      if (data is Map) {
        _store(SupportTicket.fromJson(Map<String, dynamic>.from(data)));
      }
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> delete(String id) async {
    try {
      await _client.delete('delete-support-ticket/$id');
      tickets.removeWhere((t) => t.id == id);
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  void resetAccount() {
    tickets.clear();
    error = null;
    _page = 1;
    _totalPages = 1;
    notifyListeners();
  }
}
