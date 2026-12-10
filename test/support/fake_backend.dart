import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexstylo/core/network/api_client.dart';
import 'package:nexstylo/core/network/session_store.dart';

/// In-memory stand-in for the NEXSTYLO backend's auth endpoints, mirroring the
/// real contract (cookie session, `{message}` / `{error}` errors, two OTPs for
/// sign-up). Used so tests never touch the network.
class FakeBackend {
  static const otp = '123456';
  static const cookie = 'jwt-test-token';

  /// email -> password
  final Map<String, String> users = {'priya@example.com': 'Secret@123'};
  final Set<String> registeredMobiles = {'9000011111', '9876543210'};

  /// Every request as `METHOD path`.
  final List<String> calls = [];

  /// Last decoded JSON body per path.
  final Map<String, Map<String, dynamic>> lastBody = {};

  /// Raw body of the last multipart request (`add-user`).
  String lastMultipart = '';

  late final MockClient client = MockClient(_handle);

  /// Makes this backend the app-wide [ApiClient.instance].
  ApiClient install() => ApiClient.instance = api();

  ApiClient api() => ApiClient(
    client: client,
    store: MemorySessionStore(),
    baseUrl: 'https://test.local/api/',
  );

  http.Response _json(
    int status,
    Object body, {
    Map<String, String>? headers,
  }) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json', ...?headers},
  );

  final List<Map<String, dynamic>> addressRows = [
    {
      '_id': 'a1',
      'name': 'Priya Sharma',
      'addresstype': 'Home',
      'mobile': 9876543210,
      'address': '12 MG Road',
      'village': 'Indiranagar',
      'district': 'Bengaluru',
      'state': 'Karnataka',
      'country': 'India',
      'pincode': 560038,
    },
  ];
  String userFirst = 'Priya';
  String userLast = 'Sharma';

  final List<Map<String, dynamic>> tickets = [];

  /// `get-user-orders` rows (one `product_details` entry per unit).
  final List<Map<String, dynamic>> orderRows = [];
  bool freeOrder = false;
  final List<Map<String, dynamic>> comboCartRows = [];
  final Map<String, dynamic> comboJson = {
    '_id': 'c1',
    'name': 'Shirt + Tee',
    'description': 'Two for less',
    'discountType': 'FixedPrice',
    'mainimage': 'combos/c1.jpg',
    'images': [],
    'listTotal': 2000,
    'price': 1499,
    'saving': 501,
    'status': 'live',
    'inStock': true,
    'endDate': '2027-01-01T00:00:00.000Z',
    'items': [
      {
        'product_id': 'p1',
        'quantity': 1,
        'sku': 'M1',
        'name': 'Oxford Shirt',
        'mainimage': 'products/M1.jpg',
        'sale_price': 999,
        'sizes': [
          {'size': 'M', 'stock': 3},
          {'size': 'L', 'stock': 0},
        ],
      },
      {
        'product_id': 'p2',
        'quantity': 1,
        'sku': 'T1',
        'name': 'Tee',
        'mainimage': 'products/T1.jpg',
        'sale_price': 1001,
        'sizes': [
          {'size': 'S', 'stock': 2},
        ],
      },
    ],
  };
  final Map<String, String> paymentCodes = {'MT1': 'PAYMENT_SUCCESS'};
  Map<String, dynamic> trackingData = {
    'ShipmentData': [
      {
        'Shipment': {
          'AWB': 'AWB1',
          'ExpectedDeliveryDate': '2026-12-12T00:00:00',
          'Scans': [
            {
              'ScanDetail': {
                'Scan': 'In Transit',
                'ScannedLocation': 'Bengaluru_Hub',
                'Instructions': 'Shipment picked up',
                'ScanDateTime': '2026-12-09T10:00:00',
              },
            },
            {
              'ScanDetail': {
                'Scan': 'Manifested',
                'ScannedLocation': 'Bengaluru',
                'Instructions': 'Manifest uploaded',
                'ScanDateTime': '2026-12-08T09:00:00',
              },
            },
          ],
        },
      },
    ],
  };
  num walletBalance = 250;
  final List<Map<String, dynamic>> walletRows = [
    {
      '_id': 't1',
      'type': 'credit',
      'source': 'order_reward',
      'status': 'completed',
      'amount': 20,
      'createdAt': '2025-09-01T10:00:00.000Z',
      'delivery_id': 'ORD1',
    },
    {
      '_id': 't2',
      'type': 'debit',
      'source': 'checkout_redemption',
      'status': 'completed',
      'amount': 5.5,
      'createdAt': '2025-08-30T10:00:00.000Z',
    },
    {
      '_id': 't3',
      'type': 'credit',
      'source': 'referral',
      'status': 'locked',
      'amount': 10,
      'createdAt': '2025-08-20T10:00:00.000Z',
    },
  ];

  /// Server cart: `{_id, sku, size, quantity}`; stock is 3 for every size.
  final List<Map<String, dynamic>> cartRows = [];
  final List<String> favouriteSkus = [];

  Map<String, dynamic> _cartRow(Map<String, dynamic> c) => {
    '_id': c['_id'],
    'size': c['size'],
    'quantity': c['quantity'],
    'stock': 3,
    'sizes': [
      {'size': 'M', 'stock': 3},
      {'size': 'L', 'stock': 3},
    ],
    'product_id': c['sku'],
    'mongo_id': 'db-${c['sku']}',
    'name': 'Product ${c['sku']}',
    'brand': 'NEXSTYLO',
    'category_name': 'Shirts',
    'sale_price': 999,
    'regular_price': 1299,
    'mainimage': 'products/${c['sku']}.jpg',
    'product_weight': 300,
  };

  /// Whether the signed-in customer may post a review (delivered >= 7 days).
  bool reviewEligible = true;

  /// Reviews of product `db-M1`: 5, 5, 4 and 1 stars.
  late final List<Map<String, dynamic>> reviewRows = [
    for (final (stars, who) in [
      (5, 'asha'),
      (5, 'ravi'),
      (4, 'meena'),
      (1, 'john'),
    ])
      {
        '_id': 'r$stars$who',
        'reviewTitle': 'Title $stars',
        'reviewText': 'Text $stars',
        'stars': stars,
        'createdAt': '2025-09-01T10:00:00.000Z',
        'username': who,
      },
  ];

  /// Makes every catalogue request fail with a 500.
  bool failCatalog = false;

  /// Simulates an expired / revoked JWT: the server stops accepting the cookie.
  bool rejectSessions = false;

  bool _hasSession(http.Request r) =>
      !rejectSessions && (r.headers['Cookie'] ?? '').contains('token=$cookie');

  Future<http.Response> _handle(http.Request r) async {
    final path = r.url.path.replaceFirst('/api/', '');
    calls.add('${r.method} $path');
    final isMultipart = (r.headers['content-type'] ?? '').contains('multipart');
    Map<String, dynamic> body = {};
    // Text fields of a multipart body (files are ignored).
    final fields = <String, String>{};
    if (isMultipart) {
      lastMultipart = r.body;
      final fieldPattern = RegExp(r'name="([^"]+)"\r\n\r\n([^\r]*)\r\n');
      for (final m in fieldPattern.allMatches(r.body)) {
        fields[m.group(1)!] = m.group(2)!;
      }
    }
    if (isMultipart) {
      // handled above
    } else if (r.body.isNotEmpty) {
      body = jsonDecode(r.body) as Map<String, dynamic>;
      lastBody[path] = body;
    }

    if (path.startsWith('pincode/')) {
      final pin = path.substring('pincode/'.length);
      return _json(200, [
        {
          'Status': pin == '744101' ? 'Error' : 'Success',
          'PostOffice': [
            {'Name': 'GPO', 'District': 'Bengaluru', 'State': 'Karnataka'},
          ],
        },
      ]);
    }

    // ---- Catalogue (two pages for the male list to exercise pagination) ----
    Map<String, dynamic> card(
      String id,
      String name,
      String gender,
      num sale,
    ) => {
      '_id': 'db-$id',
      'product_id': id,
      'name': name,
      'brand': 'NEXSTYLO',
      'gender': gender,
      'regular_price': sale + 200,
      'sale_price': sale,
      'mainimage': 'products/$id.jpg',
    };
    Map<String, dynamic> envelope(
      List<Map<String, dynamic>> data, {
      int page = 1,
      int totalPages = 1,
    }) => {
      'success': true,
      'count': data.length,
      'pagination': {
        'currentPage': page,
        'totalPages': totalPages,
        'total': data.length,
        'limit': 100,
      },
      'data': data,
    };
    if (failCatalog && (path.startsWith('get-') || path.startsWith('search'))) {
      return _json(500, {'message': 'Server error'});
    }
    final page = int.tryParse(r.url.queryParameters['page'] ?? '1') ?? 1;
    if (path == 'get-unique-male-categories') {
      return _json(200, {
        'success': true,
        'count': 1,
        'data': [
          {
            '_id': 'cat-shirts',
            'name': 'Shirts',
            'image': 'products/m1.jpg',
            'count': 2,
          },
        ],
      });
    }
    if (path == 'get-unique-female-categories') {
      return _json(200, {
        'success': true,
        'count': 1,
        'data': [
          {
            '_id': 'cat-dresses',
            'name': 'Dresses',
            'image': 'products/f1.jpg',
            'count': 1,
          },
          {
            '_id': 'cat-unisex',
            'name': 'Hoodies',
            'image': 'products/u1.jpg',
            'count': 1,
          },
        ],
      });
    }
    if (path == 'get-all-semi-products-male') {
      return _json(
        200,
        page == 1
            ? envelope([card('M1', 'Oxford Shirt', 'Male', 999)], totalPages: 2)
            : envelope(
                [card('M2', 'Linen Shirt', 'Male', 1299.5)],
                page: 2,
                totalPages: 2,
              ),
      );
    }
    if (path == 'get-all-semi-products-female') {
      return _json(200, envelope([card('F1', 'Floral Dress', 'Female', 1499)]));
    }
    if (path == 'get-product-by-catogary/cat-shirts') {
      return _json(
        200,
        page == 1
            ? envelope([card('M1', 'Oxford Shirt', 'Male', 999)], totalPages: 2)
            : envelope(
                [card('M2', 'Linen Shirt', 'Male', 1299.5)],
                page: 2,
                totalPages: 2,
              ),
      );
    }
    if (path == 'get-product-by-catogary/cat-dresses') {
      return _json(200, envelope([card('F1', 'Floral Dress', 'Female', 1499)]));
    }
    if (path == 'get-product-by-catogary/cat-unisex') {
      return _json(
        200,
        envelope([card('U1', 'Classic Hoodie', 'Unisex', 1799)]),
      );
    }

    if (path == 'get-cart-items' ||
        path == 'add-to-cart' ||
        path == 'update-cart-item' ||
        path == 'delete-cart-item' ||
        path == 'get-favourite-items' ||
        path == 'add-to-favourite') {
      if (!_hasSession(r)) return _json(401, {'message': 'Unauthorized'});
      switch (path) {
        case 'get-cart-items':
          return _json(200, envelope(cartRows.map(_cartRow).toList()));
        case 'add-to-cart':
          if (cartRows.any((c) => c['sku'] == body['product_id'])) {
            return _json(400, {'error': 'Item already in cart'});
          }
          final row = {
            '_id': 'cart${cartRows.length + 1}',
            'sku': body['product_id'],
            'size': body['size'],
            'quantity': 1,
          };
          cartRows.add(row);
          return _json(201, row);
        case 'update-cart-item':
          final row = cartRows.where((c) => c['_id'] == body['id']).firstOrNull;
          if (row == null) {
            return _json(404, {'message': 'Cart item not found'});
          }
          if ((body['quantity'] as int) > 3) {
            return _json(400, {
              'message': 'Only 3 left in size ${row['size']}',
              'stock': 3,
            });
          }
          row['size'] = body['size'] ?? row['size'];
          row['quantity'] = body['quantity'] ?? row['quantity'];
          return _json(200, {'message': 'Cart item updated'});
        case 'delete-cart-item':
          cartRows.removeWhere((c) => c['_id'] == body['id']);
          return _json(200, {'message': 'Cart item deleted successfully'});
        case 'get-favourite-items':
          return _json(
            200,
            envelope([
              for (final sku in favouriteSkus.reversed)
                {
                  '_id': 'fav-$sku',
                  ...card(sku, 'Product $sku', 'Male', 999),
                  'added_at': '2025-09-01T10:00:00.000Z',
                },
            ]),
          );
        default: // add-to-favourite toggles by SKU
          final sku = '${body['product_id']}';
          if (favouriteSkus.remove(sku)) {
            return _json(200, {'message': 'Item removed from favourites'});
          }
          favouriteSkus.add(sku);
          return _json(201, {
            'message': 'Item added to favourites successfully',
          });
      }
    }
    if (path == 'combos' || path.startsWith('combos/')) {
      if (path == 'combos') return _json(200, envelope([comboJson]));
      return path == 'combos/c1'
          ? _json(200, {'success': true, 'data': comboJson})
          : _json(404, {'success': false, 'message': 'Combo unavailable'});
    }
    if (path == 'add-combo-to-cart' ||
        path == 'get-cart-combos' ||
        path == 'update-combo-cart-item' ||
        path == 'delete-combo-cart-item') {
      if (!_hasSession(r)) return _json(401, {'message': 'Unauthorized'});
      if (path == 'get-cart-combos') {
        return _json(
          200,
          envelope([
            for (final row in comboCartRows) {...row, 'combo': comboJson},
          ]),
        );
      }
      if (path == 'add-combo-to-cart') {
        final sizes = body['sizes'];
        if (sizes is! List || sizes.length != 2) {
          return _json(400, {'message': 'Pick a size for every item'});
        }
        comboCartRows
          ..clear()
          ..add({'_id': 'cc1', 'quantity': 1, 'sizes': sizes});
        return _json(201, {'message': 'Combo added'});
      }
      final row = comboCartRows
          .where((x) => x['_id'] == body['id'])
          .firstOrNull;
      if (row == null) return _json(404, {'message': 'Cart item not found'});
      if (path == 'delete-combo-cart-item') {
        comboCartRows.remove(row);
        return _json(200, {'message': 'Cart item deleted successfully'});
      }
      row['quantity'] = body['quantity'];
      return _json(200, {'message': 'Cart item updated'});
    }
    if (path == 'make-payment' || path.startsWith('check-payment/')) {
      if (!_hasSession(r)) return _json(401, {'message': 'Unauthorized'});
      if (path.startsWith('check-payment/')) {
        final id = path.split('/').last;
        return _json(200, {
          'success': true,
          'code': paymentCodes[id] ?? 'PAYMENT_ERROR',
          'coinsEarned': 12,
        });
      }
      final items = body['items'];
      if (items is! List || items.isEmpty) {
        return _json(400, {'error': 'No products provided'});
      }
      if (body['AddressId'] == null) {
        return _json(400, {'error': 'Address ID is required'});
      }
      if (freeOrder) {
        return _json(200, {'success': true, 'message': 'FREE ORDER'});
      }
      return _json(200, {
        'success': true,
        'code': 'PAYMENT_INITIATED',
        'data': {
          'merchantTransactionId': 'MT1',
          'instrumentResponse': {
            'redirectInfo': {'url': 'https://pay.test/checkout/MT1'},
          },
        },
      });
    }
    if (path == 'get-user-orders' ||
        path == 'track-shipment' ||
        path == 'cancel-shipment') {
      if (!_hasSession(r)) return _json(401, {'message': 'Unauthorized'});
      if (path == 'get-user-orders') {
        return _json(200, {
          'success': true,
          'count': orderRows.length,
          'data': orderRows,
        });
      }
      if (path == 'track-shipment') {
        if (body['waybill'] != 'AWB1') {
          return _json(404, {
            'success': false,
            'message': 'Shipment not found',
          });
        }
        return _json(200, {'success': true, 'data': trackingData});
      }
      final row = orderRows
          .where((o) => o['_id'] == body['orderId'])
          .firstOrNull;
      if (row == null) {
        return _json(400, {'success': false, 'error': 'No order found!'});
      }
      if (row['status'] == 'Delivered') {
        return _json(400, {
          'success': false,
          'error': "You can't cancel at this status.",
        });
      }
      row['status'] = 'Shipment Cancelled';
      return _json(200, {'success': true, 'message': 'cancelled'});
    }
    if (path == 'create-support-ticket' ||
        path == 'get-support-tickets' ||
        path.startsWith('get-support-ticket-thread/') ||
        path.startsWith('send-support-message/') ||
        path.startsWith('delete-support-ticket/')) {
      if (!_hasSession(r)) return _json(401, {'message': 'Unauthorized'});
      Map<String, dynamic>? find(String id) =>
          tickets.where((t) => t['_id'] == id).firstOrNull;
      Map<String, dynamic> withThread(Map<String, dynamic> t) => {
        ...t,
        'thread': [
          {
            '_id': '${t['_id']}-opening',
            'sender': 'user',
            'senderName': t['name'],
            'text': t['description'],
            'imageKeys': [],
            'createdAt': t['createdAt'],
          },
          ...(t['messages'] as List),
        ],
      };
      if (path == 'create-support-ticket') {
        final f = fields;
        if ([
          'name',
          'email',
          'relatedTo',
          'description',
        ].any((k) => (f[k] ?? '').isEmpty)) {
          return _json(400, {'error': 'Missing required fields.'});
        }
        final t = {
          '_id': 't${tickets.length + 1}',
          'ticket_no': 'NEX-0000${tickets.length + 1}',
          'name': f['name'],
          'email': f['email'],
          'mobile': f['mobile'],
          'relatedTo': f['relatedTo'],
          'orderId': f['orderId'],
          'description': f['description'],
          'status': 'open',
          'messages': [],
          'createdAt': '2025-09-01T10:00:00.000Z',
          'updatedAt': '2025-09-01T10:00:00.000Z',
        };
        tickets.insert(0, t);
        return _json(201, {
          'message': 'Support ticket created successfully',
          'data': t,
        });
      }
      if (path == 'get-support-tickets') {
        return _json(
          200,
          envelope(tickets.map((t) => {...t}..remove('messages')).toList()),
        );
      }
      final id = path.split('/').last;
      final t = find(id);
      if (t == null) return _json(404, {'error': 'Ticket not found.'});
      if (path.startsWith('delete-')) {
        tickets.remove(t);
        return _json(200, {'message': 'Deleted successfully.'});
      }
      if (path.startsWith('get-support-ticket-thread/')) {
        return _json(200, {'success': true, 'data': withThread(t)});
      }
      final text = (fields['text'] ?? '').trim();
      if (text.isEmpty) {
        return _json(400, {
          'message': 'A message needs text or at least one image',
        });
      }
      (t['messages'] as List).add({
        '_id': 'm${(t['messages'] as List).length + 1}',
        'sender': 'user',
        'senderName': t['name'],
        'text': text,
        'imageKeys': [],
        'createdAt': '2025-09-01T11:00:00.000Z',
      });
      if (t['status'] == 'resolved') t['status'] = 'pending';
      return _json(201, {'message': 'Message sent', 'data': withThread(t)});
    }
    if (path == 'nexcoins/settings') {
      return _json(200, {
        'redeem': {
          'enabled': true,
          'coinValue': 0.5,
          'maxPercentOfOrder': 50,
          'minOrderAmount': 0,
        },
        'earn': {'enabled': true, 'coinsPer100': 2},
        'withdraw': {'enabled': true, 'coinValue': 0.5, 'minCoins': 100},
        'lockDays': 7,
      });
    }
    if (path == 'user/wallet') {
      if (!_hasSession(r)) return _json(401, {'message': 'Unauthorized'});
      final type = r.url.queryParameters['type'];
      final page = int.tryParse(r.url.queryParameters['page'] ?? '1') ?? 1;
      final rows = [
        for (final t in walletRows)
          if (type == null || t['type'] == type) t,
      ];
      final slice = rows.skip((page - 1) * 2).take(2).toList();
      return _json(200, {
        'success': true,
        'summary': {
          'availableBalance': walletBalance,
          'pendingBalance': 10,
          'totalEarned': 400,
          'totalWithdrawn': 50,
          'totalCancelled': 0,
        },
        'statistics': {'totalCompletedCredits': 400},
        'transactions': slice,
        'pagination': {
          'currentPage': page,
          'totalPages': (rows.length / 2).ceil(),
          'totalTransactions': rows.length,
        },
      });
    }
    if (path == 'user/wallet/withdraw') {
      if (!_hasSession(r)) return _json(401, {'message': 'Unauthorized'});
      final amount = (body['amount'] as num?) ?? 0;
      if (amount < 100) {
        return _json(400, {
          'success': false,
          'message': 'Minimum withdrawal is 100 coins',
        });
      }
      if (amount > walletBalance) {
        return _json(400, {
          'success': false,
          'message': 'Insufficient wallet balance',
        });
      }
      walletBalance -= amount;
      walletRows.insert(0, {
        '_id': 'w${walletRows.length + 1}',
        'type': 'debit',
        'source': 'withdrawal',
        'status': 'pending_admin',
        'amount': amount,
        'payoutAmount': amount * 0.5,
        'createdAt': '2025-09-02T10:00:00.000Z',
      });
      return _json(200, {
        'success': true,
        'message': 'Withdrawal request submitted for approval',
        'transactionId': 'w1',
      });
    }
    if (path == 'check-coupon') {
      final code = '${body['couponCode'] ?? ''}'.toUpperCase();
      final ids = [for (final e in (body['product_ids'] as List? ?? [])) '$e'];
      Map<String, dynamic> coupon(
        String type,
        num d, {
        num? max,
        num min = 0,
      }) => {
        'couponType': 'Sales',
        'discountType': type,
        'couponCode': code,
        'discount': d,
        'minAmount': min,
        'maxDiscount': max,
      };
      switch (code) {
        case 'SAVE10':
          return _json(200, {
            'success': true,
            'data': {
              'coupon': coupon('Percentage', 10, max: 150, min: 500),
              'eligibleProductIds': ids,
            },
          });
        case 'SHIRT200':
          final eligible = ids.where((e) => e == 'M1').toList();
          if (eligible.isEmpty) {
            return _json(200, {
              'success': false,
              'message': 'Coupon not applicable for selected products',
            });
          }
          return _json(200, {
            'success': true,
            'data': {
              'coupon': coupon('Flat', 200),
              'eligibleProductIds': eligible,
            },
          });
        case 'EXPIRED':
          return _json(400, {
            'success': false,
            'message': 'Coupon has expired',
          });
        default:
          return _json(404, {
            'success': false,
            'message': 'Invalid coupon code',
          });
      }
    }
    if (path == 'search/quick') {
      final q = (r.url.queryParameters['q'] ?? '').toLowerCase();
      final hit = q.contains('shirt');
      return _json(200, {
        'success': true,
        'count': hit ? 1 : 0,
        'data': hit
            ? [
                {
                  '_id': 'db-M1',
                  'product_id': 'M1',
                  'name': 'Oxford Shirt',
                  'mainimage': 'products/M1.jpg',
                  'sale_price': 999,
                  'gender': 'Male',
                },
              ]
            : [],
        'categories': hit
            ? [
                {
                  '_id': 'cat-shirts',
                  'name': 'Shirts',
                  'gender': 'Male',
                  'image': 'products/M1.jpg',
                  'count': 2,
                },
              ]
            : [],
      });
    }
    if (path == 'search') {
      final q = (r.url.queryParameters['q'] ?? '').toLowerCase();
      final sizes = r.url.queryParameters['sizes'];
      final rows = <Map<String, dynamic>>[
        if (q.contains('shirt')) ...[
          {
            ...card('M1', 'Oxford Shirt', 'Male', 999),
            'color': ['Navy Blue'],
          },
          if (sizes == null)
            {
              ...card('M2', 'Linen Shirt', 'Male', 1299.5),
              'color': ['Olive'],
            },
        ],
      ];
      return _json(200, {
        ...envelope(rows),
        'filters': {
          'colors': ['Navy Blue', 'Olive'],
          'genders': ['Male'],
          'sizes': ['S', 'M', 'L'],
          'sale_price': {'minPrice': 999, 'maxPrice': 1299.5},
        },
      });
    }
    if (path == 'get-indetail-product/M1') {
      return _json(200, {
        ...card('M1', 'Oxford Shirt', 'Male', 999),
        'description': 'A crisp cotton shirt.',
        'images': ['products/M1.jpg', 'products/M1-b.jpg'],
        'color': ['Navy Blue'],
        'colors': ['M2'],
        'category_name': 'Shirts',
        'fabrics': ['Cotton', 'Linen'],
        'tags': ['formal'],
        'size_chart': 'size/chart.png',
        'ColorProducts': [
          card('M2', 'Linen Shirt', 'Male', 1299.5),
          card('M1', 'Oxford Shirt', 'Male', 999),
        ],
        'relatedProducts': [card('F1', 'Floral Dress', 'Female', 1499)],
        'coupons': [
          {
            'couponType': 'Sales',
            'discountType': 'Percentage',
            'couponCode': 'SAVE10',
            'discount': 10,
            'minAmount': 500,
            'maxDiscount': 150,
          },
        ],
        'sizeRecords': [
          {'sizeKey': 'S', 'sku_number': 'M1-S', 'count': 5},
          {'sizeKey': 'M', 'sku_number': 'M1-M', 'count': 0},
          {'sizeKey': 'L', 'sku_number': 'M1-L', 'count': 2},
        ],
      });
    }
    if (path.startsWith('get-indetail-product/')) {
      return _json(404, {'message': 'Product not found'});
    }
    if (path == 'get-comments/db-M1') {
      return _json(200, envelope(List.of(reviewRows)));
    }
    if (path == 'create-comment') {
      if (!_hasSession(r)) return _json(401, {'message': 'Unauthorized'});
      if (!reviewEligible) {
        return _json(403, {
          'success': false,
          'message':
              'You can review this product only after 7 days of delivery',
        });
      }
      if (reviewRows.any((e) => e['username'] == 'priya_s')) {
        return _json(400, {
          'success': false,
          'message': 'You have already reviewed this product',
        });
      }
      reviewRows.insert(0, {
        '_id': 'mine1',
        'reviewTitle': body['reviewTitle'],
        'reviewText': body['reviewText'],
        'stars': body['stars'],
        'createdAt': '2025-09-10T10:00:00.000Z',
        'username': 'priya_s',
      });
      return _json(201, {
        'success': true,
        'message': 'Review added successfully',
      });
    }
    if (path.startsWith('update-comment/')) {
      final id = path.split('/').last;
      final row = reviewRows.where((e) => e['_id'] == id).firstOrNull;
      if (row == null) {
        return _json(404, {
          'success': false,
          'message': 'Review not found or not allowed to change',
        });
      }
      row['reviewTitle'] = body['reviewTitle'];
      row['reviewText'] = body['reviewText'];
      row['stars'] = body['stars'];
      return _json(200, {'success': true});
    }
    if (path.startsWith('delete-comment/')) {
      final id = path.split('/').last;
      reviewRows.removeWhere(
        (e) => e['_id'] == id && e['username'] == 'priya_s',
      );
      return _json(200, {
        'success': true,
        'message': 'Review deleted successfully',
      });
    }

    switch (path) {
      case 'check-pincode':
        final pin = body['destination_pin'];
        if (pin == '744101') {
          return _json(400, {
            'success': false,
            'serviceable': false,
            'message': 'Delivery is not available for pincode $pin',
          });
        }
        if (pin == '500000') {
          return _json(500, {'error': 'Internal server error'});
        }
        return _json(200, {
          'success': true,
          'serviceable': true,
          'oda': false,
          'pickupDate': '2025-09-16 16:00',
          'tat': 4,
          'expected_delivery_date': '2025-09-20 23:59:59',
        });
      case 'send-otp-1':
        return registeredMobiles.contains(body['value'])
            ? _json(200, {'message': 'OTP sent via WhatsApp'})
            : _json(400, {'error': 'mobile not registered'});
      case 'send-otp':
        return _json(200, {'message': 'OTP sent'});
      case 'user-login':
        return users[body['email']] == body['password']
            ? _json(
                200,
                {'message': 'Login successful'},
                headers: {'set-cookie': 'token=$cookie; Path=/; HttpOnly'},
              )
            : _json(400, {'message': 'Invalid Password'});
      case 'user-otp-login':
        return registeredMobiles.contains(body['value']) && body['otp'] == otp
            ? _json(
                200,
                {'message': 'Login successful'},
                headers: {'set-cookie': 'token=$cookie; Path=/; HttpOnly'},
              )
            : _json(400, {'message': 'Invalid mobile OTP'});
      case 'add-user':
        if (!r.body.contains('123456')) {
          return _json(400, {'message': 'Invalid email OTP'});
        }
        final email = RegExp(
          r'name="email"\r\n\r\n([^\r]*)',
        ).firstMatch(r.body)?.group(1);
        final pw = RegExp(
          r'name="password"\r\n\r\n([^\r]*)',
        ).firstMatch(r.body)?.group(1);
        if (email != null && pw != null) users[email] = pw;
        return _json(201, {'message': 'User created'});
      case 'reset-password':
        return body['otp'] == otp
            ? _json(200, {'message': 'Password reset successfully'})
            : _json(400, {'message': 'Invalid mobile OTP'});
      case 'check-login':
        return _hasSession(r)
            ? _json(200, {
                'message': 'User is Logged in',
                'username': 'priya_s',
                'profile': null,
                'role': 'User',
              })
            : _json(401, {'message': 'Unauthorized'});
      case 'get-user-details':
        return _hasSession(r)
            ? _json(200, {
                'firstname': userFirst,
                'lastname': userLast,
                'email': 'priya@example.com',
                'mobile': '9876543210',
                'username': 'priya_s',
                'gender': 'Female',
                'dateofbirth': '1995-04-12T00:00:00.000Z',
                'address': addressRows,
              })
            : _json(401, {'message': 'Unauthorized'});
      case 'add-new-address':
      case 'update-user-address':
        if (!_hasSession(r)) return _json(401, {'message': 'Unauthorized'});
        for (final k in [
          'name',
          'mobile',
          'address',
          'pincode',
          'village',
          'district',
          'state',
          'country',
        ]) {
          if ('${body[k] ?? ''}'.isEmpty) {
            return _json(400, {'message': 'All fields are required'});
          }
        }
        final row = {
          for (final k in [
            'name',
            'addresstype',
            'mobile',
            'address',
            'pincode',
            'village',
            'district',
            'state',
            'country',
          ])
            k: body[k],
        };
        if (path == 'add-new-address') {
          addressRows.add({'_id': 'a${addressRows.length + 1}', ...row});
          return _json(200, {
            'message': 'Address added successfully',
            'address': addressRows,
          });
        }
        final idx = addressRows.indexWhere(
          (a) => a['_id'] == body['addressId'],
        );
        if (idx == -1) return _json(404, {'message': 'Address not found'});
        addressRows[idx] = {'_id': body['addressId'], ...row};
        return _json(200, {
          'message': 'Address updated successfully',
          'address': addressRows,
        });
      case 'update-user':
        if (!_hasSession(r)) return _json(401, {'message': 'Unauthorized'});
        if (body['email'] != null || body['mobile'] != null) {
          return _json(403, {'message': 'Email Updation not allowed'});
        }
        userFirst = '${body['firstname'] ?? userFirst}';
        userLast = '${body['lastname'] ?? userLast}';
        return _json(200, {'message': 'User updated'});
      case 'user-logout':
        return _json(
          200,
          {'message': 'Logged out successfully'},
          headers: {
            'set-cookie':
                'token=; Path=/; Expires=Thu, 01 Jan 1970 00:00:00 GMT',
          },
        );
    }
    return _json(404, {'message': 'Not found: $path'});
  }
}
