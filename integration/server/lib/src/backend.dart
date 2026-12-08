import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'catalog_data.dart';

/// A request to the JSON API, after the HTTP layer decoded it.
final class ApiRequest {
  /// A request for [path], relative to `/api` (such as `/products`).
  const ApiRequest(
    this.method,
    this.path, {
    this.query = const {},
    this.headers = const {},
    this.body,
  });

  /// `GET`, `POST`...
  final String method;

  /// The path below `/api`, starting with `/`.
  final String path;

  /// The query parameters.
  final Map<String, String> query;

  /// The headers, with lower case names.
  final Map<String, String> headers;

  /// The decoded JSON body.
  final Object? body;
}

/// An answer of the JSON API.
final class ApiResponse {
  /// An answer with [status] and a JSON [body].
  const ApiResponse(this.status, [this.body]);

  /// The HTTP status.
  final int status;

  /// The JSON body.
  final Object? body;

  @override
  String toString() => 'ApiResponse($status, ${jsonEncode(body)})';
}

/// A user that can sign in.
typedef User = ({String email, String password, String name});

/// The in-memory back end of Tramarket: login, catalog with cursor
/// pagination, a cart per user and orders.
///
/// It is pure Dart, so the Docker server, the tests of the screens and the
/// widget tests of the app run the same rules.
///
/// The sign-in issues a JSON Web Token signed with HS256 and [jwtSecret],
/// with the issuer [jwtIssuer] and the audience [jwtAudience]: the same
/// token reads the screens of trama_server, which checks it with the same
/// secret (`TRAMA_AUTH_MODE=hs256`). A request is signed in when its token
/// has a valid signature, has not expired and was not signed out.
final class MarketBackend {
  /// A back end with its seed data; [today] is the first day a delivery
  /// can be booked, [now] the clock of the tokens.
  MarketBackend({
    DateTime Function()? today,
    DateTime Function()? now,
    this.jwtSecret = devJwtSecret,
    this.jwtIssuer = devJwtIssuer,
    this.jwtAudience = devJwtAudience,
    this.tokenLifetime = const Duration(hours: 12),
  }) : _today = today ?? DateTime.now,
       _now = now ?? DateTime.now {
    if (jwtSecret.length < 32) {
      throw ArgumentError.value('***', 'jwtSecret', 'needs 32+ characters');
    }
    reset();
  }

  /// The secret of the tokens when none is given: for the tests in memory
  /// and the local Docker setup only.
  static const devJwtSecret = 'tramarket-local-only-hs256-secret-0123456789';

  /// The `iss` of the tokens when none is given.
  static const devJwtIssuer = 'tramarket';

  /// The `aud` of the tokens when none is given.
  static const devJwtAudience = 'tramarket-app';

  /// The HS256 secret of the tokens.
  final String jwtSecret;

  /// The `iss` claim.
  final String jwtIssuer;

  /// The `aud` claim.
  final String jwtAudience;

  /// How long a token is valid.
  final Duration tokenLifetime;

  final DateTime Function() _today;
  final DateTime Function() _now;

  /// The users that can sign in.
  static const users = <User>[
    (email: 'ada@tramarket.test', password: 'correct-horse-42', name: 'Ada'),
    (
      email: 'grace@tramarket.test',
      password: 'battery-staple-7',
      name: 'Grace',
    ),
  ];

  /// How many past orders each user starts with.
  static const seededOrders = 25;

  /// Signed-in sessions: token id (`jti`) to e-mail.
  final Map<String, String> sessions = {};

  /// The cart of each user: product id to quantity.
  final Map<String, Map<String, int>> carts = {};

  /// The orders of each user, newest first.
  final Map<String, List<Map<String, Object?>>> orders = {};

  var _tokens = 0;
  var _orderNumbers = 0;

  /// Forgets sessions, carts and orders, and seeds the past orders again.
  void reset() {
    sessions.clear();
    carts.clear();
    orders.clear();
    _tokens = 0;
    _orderNumbers = 5000;
    for (final user in users) {
      final list = orders[user.email] = [];
      for (var i = 0; i < seededOrders; i++) {
        list.insert(0, _seedOrder(i));
      }
    }
  }

  Map<String, Object?> _seedOrder(int i) {
    _orderNumbers++;
    final items = [
      _line(products[(i * 3) % products.length], 1 + i % 3),
      _line(products[(i * 5 + 1) % products.length], 1),
    ];
    return {
      'id': 'o$_orderNumbers',
      'number': '#$_orderNumbers',
      'status': i == seededOrders - 1 ? 'preparing' : 'delivered',
      'items': items,
      'total': _total(items),
      'address': '12 Elm Street',
      'deliveryDate': '2026-11-${(1 + i % 28).toString().padLeft(2, '0')}',
      'slot': 'morning',
      'payment': 'card',
    };
  }

  /// Answers [request].
  ApiResponse handle(ApiRequest request) {
    final segments = request.path
        .split('/')
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
    final method = request.method.toUpperCase();
    if (segments case ['auth', 'login'] when method == 'POST') {
      return _login(request.body);
    }
    final email = _user(request.headers['authorization']);
    if (email == null) {
      return const ApiResponse(401, {'message': 'Sign in again'});
    }
    return switch ((method, segments)) {
      ('GET', ['me']) => ApiResponse(200, _profile(email)),
      ('POST', ['auth', 'logout']) => _logout(request.headers),
      ('GET', ['categories']) => ApiResponse(200, [
        for (final c in categories)
          {'id': c.id, 'name': c.name, 'color': c.color},
      ]),
      ('GET', ['home', 'recommendations']) => ApiResponse(200, {
        'items': [
          for (final i in [3, 14, 27, 49]) products[i],
        ],
      }),
      ('GET', ['products']) => _products(request.query),
      ('GET', ['products', final id]) => _product(id),
      ('GET', ['cart']) => ApiResponse(200, _cart(email)),
      ('POST', ['cart', 'items']) => _addToCart(email, request.body),
      ('PATCH', ['cart', 'items', final id]) => _setQuantity(
        email,
        id,
        request.body,
      ),
      ('DELETE', ['cart']) => _clearCart(email),
      ('GET', ['orders']) => _orders(email, request.query),
      ('POST', ['orders']) => _placeOrder(email, request.body),
      ('GET', ['orders', final id]) => _order(email, id),
      ('POST', ['orders', final id, 'cancel']) => _cancel(email, id),
      _ => ApiResponse(404, {'message': 'No route $method ${request.path}'}),
    };
  }

  String? _user(String? authorization) {
    if (authorization == null || !authorization.startsWith('Bearer ')) {
      return null;
    }
    final claims = verifyToken(authorization.substring('Bearer '.length));
    if (claims == null) return null;
    final email = sessions[claims['jti']];
    return email != null && email == claims['sub'] ? email : null;
  }

  /// The claims of [token] when its signature is of [jwtSecret], its
  /// issuer and audience are these and it has not expired; `null` when not.
  Map<String, Object?>? verifyToken(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    final expected = _sign('${parts[0]}.${parts[1]}');
    if (!_same(expected, parts[2])) return null;
    try {
      final header = _decodePart(parts[0]);
      final claims = _decodePart(parts[1]);
      if (header['alg'] != 'HS256') return null;
      if (claims['iss'] != jwtIssuer || claims['aud'] != jwtAudience) {
        return null;
      }
      final exp = claims['exp'];
      if (exp is! int || _seconds(_now()) >= exp) return null;
      return claims;
    } on FormatException {
      return null;
    }
  }

  static Map<String, Object?> _decodePart(String part) {
    final json = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(part))),
    );
    if (json is! Map<String, Object?>) throw const FormatException('not JSON');
    return json;
  }

  static bool _same(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  static int _seconds(DateTime time) => time.millisecondsSinceEpoch ~/ 1000;

  String _sign(String input) => _part(
    Hmac(sha256, utf8.encode(jwtSecret)).convert(utf8.encode(input)).bytes,
  );

  static String _part(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');

  ApiResponse _login(Object? body) {
    final map = body is Map ? body : const <Object?, Object?>{};
    final email = '${map['email'] ?? ''}'.trim().toLowerCase();
    final password = '${map['password'] ?? ''}';
    final errors = <String, String>{
      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[a-z]+$').hasMatch(email))
        'email': 'Enter a valid e-mail',
      if (password.length < 8) 'password': 'At least 8 characters',
    };
    if (errors.isNotEmpty) {
      return ApiResponse(422, {
        'message': 'Check the fields',
        'errors': errors,
      });
    }
    final user = users.where((u) => u.email == email).firstOrNull;
    if (user == null) {
      return const ApiResponse(422, {
        'message': 'No account with this e-mail',
        'errors': {'email': 'No account with this e-mail'},
      });
    }
    if (user.password != password) {
      return const ApiResponse(422, {
        'message': 'Wrong password',
        'errors': {'password': 'Wrong password'},
      });
    }
    final (:token, :id) = _token(user.email);
    sessions[id] = user.email;
    return ApiResponse(200, {'token': token, 'user': _profile(user.email)});
  }

  /// A JSON Web Token signed with HS256 and [jwtSecret].
  ({String token, String id}) _token(String email) {
    _tokens++;
    final now = _seconds(_now());
    final id =
        't$_tokens-${_part(sha256.convert(utf8.encode('$email$now$_tokens')).bytes).substring(0, 12)}';
    String part(Object json) => _part(utf8.encode(jsonEncode(json)));
    final unsigned =
        '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
        '${part({'iss': jwtIssuer, 'aud': jwtAudience, 'sub': email, 'jti': id, 'iat': now, 'exp': now + tokenLifetime.inSeconds})}';
    return (token: '$unsigned.${_sign(unsigned)}', id: id);
  }

  ApiResponse _logout(Map<String, String> headers) {
    final token = headers['authorization']?.substring('Bearer '.length);
    final claims = token == null ? null : verifyToken(token);
    sessions.remove(claims?['jti']);
    return const ApiResponse(204);
  }

  Map<String, Object?> _profile(String email) {
    final user = users.firstWhere((u) => u.email == email);
    return {
      'name': user.name,
      'email': user.email,
      'address': '12 Elm Street',
      'memberSince': '2024-03-01',
    };
  }

  ApiResponse _products(Map<String, String> query) {
    final needle = (query['q'] ?? '').trim().toLowerCase();
    final category = query['category'] ?? '';
    final matching = [
      for (final p in products)
        if ((category.isEmpty || p['category'] == category) &&
            '${p['name']}'.toLowerCase().contains(needle))
          p,
    ];
    switch (query['sort']) {
      case 'price':
        matching.sort((a, b) => (a['price']! as int) - (b['price']! as int));
      case 'name':
        matching.sort((a, b) => '${a['name']}'.compareTo('${b['name']}'));
    }
    return ApiResponse(200, _page(matching, query));
  }

  /// One page of [items]: the cursor is `c<offset>`, `next` is `null` on
  /// the last page.
  static Map<String, Object?> _page(
    List<Map<String, Object?>> items,
    Map<String, String> query,
  ) {
    final cursor = query['cursor'] ?? '';
    final start = cursor.startsWith('c')
        ? int.tryParse(cursor.substring(1)) ?? 0
        : 0;
    final limit = (int.tryParse(query['limit'] ?? '') ?? 20).clamp(1, 50);
    final end = start + limit < items.length ? start + limit : items.length;
    return {
      'items': start < items.length ? items.sublist(start, end) : const [],
      'next': end < items.length ? 'c$end' : null,
      'total': items.length,
    };
  }

  ApiResponse _product(String id) {
    final product = products.where((p) => p['id'] == id).firstOrNull;
    return product == null
        ? ApiResponse(404, {'message': 'No product $id'})
        : ApiResponse(200, product);
  }

  static Map<String, Object?> _line(Map<String, Object?> product, int qty) => {
    'id': product['id'],
    'name': product['name'],
    'price': product['price'],
    'unit': product['unit'],
    'color': product['color'],
    'quantity': qty,
  };

  static int _total(List<Map<String, Object?>> lines) => lines.fold(
    0,
    (sum, l) => sum + (l['price']! as int) * (l['quantity']! as int),
  );

  Map<String, Object?> _cart(String email) {
    final cart = carts[email] ?? const {};
    final lines = [
      for (final MapEntry(:key, :value) in cart.entries)
        _line(products.firstWhere((p) => p['id'] == key), value),
    ];
    return {
      'items': lines,
      'count': cart.values.fold<int>(0, (a, b) => a + b),
      'total': _total(lines),
    };
  }

  ApiResponse _addToCart(String email, Object? body) {
    final map = body is Map ? body : const <Object?, Object?>{};
    final id = '${map['productId']}';
    if (!products.any((p) => p['id'] == id)) {
      return ApiResponse(404, {'message': 'No product $id'});
    }
    final quantity = switch (map['quantity']) {
      final int n when n > 0 => n,
      _ => 1,
    };
    final cart = carts.putIfAbsent(email, () => {});
    cart[id] = (cart[id] ?? 0) + quantity;
    return ApiResponse(200, _cart(email));
  }

  ApiResponse _setQuantity(String email, String id, Object? body) {
    final cart = carts.putIfAbsent(email, () => {});
    final quantity = body is Map && body['quantity'] is int
        ? body['quantity']! as int
        : 0;
    if (quantity <= 0) {
      cart.remove(id);
    } else {
      cart[id] = quantity;
    }
    return ApiResponse(200, _cart(email));
  }

  ApiResponse _clearCart(String email) {
    carts.remove(email);
    return ApiResponse(200, _cart(email));
  }

  ApiResponse _orders(String email, Map<String, String> query) =>
      ApiResponse(200, _page(orders[email]!, query));

  ApiResponse _order(String email, String id) {
    final order = orders[email]!.where((o) => o['id'] == id).firstOrNull;
    return order == null
        ? ApiResponse(404, {'message': 'No order $id'})
        : ApiResponse(200, order);
  }

  ApiResponse _cancel(String email, String id) {
    final list = orders[email]!;
    final index = list.indexWhere((o) => o['id'] == id);
    if (index < 0) return ApiResponse(404, {'message': 'No order $id'});
    if (list[index]['status'] == 'delivered') {
      return const ApiResponse(409, {
        'message': 'A delivered order cannot be cancelled',
      });
    }
    list[index] = {...list[index], 'status': 'cancelled'};
    return ApiResponse(200, list[index]);
  }

  ApiResponse _placeOrder(String email, Object? body) {
    final map = body is Map ? body : const <Object?, Object?>{};
    final cart = _cart(email);
    final lines = (cart['items']! as List).cast<Map<String, Object?>>();
    final address = '${map['address'] ?? ''}'.trim();
    final date = DateTime.tryParse('${map['deliveryDate'] ?? ''}');
    // The app picks the day in its own time zone and the server may be a
    // day ahead (UTC in Docker): yesterday is still accepted.
    final today = _today().subtract(const Duration(days: 1));
    final firstDay = DateTime(today.year, today.month, today.day);
    final errors = <String, String>{
      if (address.isEmpty)
        'address': 'Enter the address'
      else if (!RegExp(r'\d').hasMatch(address))
        'address': 'Add the house number',
      if (date == null)
        'deliveryDate': 'Pick a delivery day'
      else if (date.isBefore(firstDay))
        'deliveryDate': 'Pick a day from today on',
      if (!const {'morning', 'afternoon', 'evening'}.contains(map['slot']))
        'slot': 'Pick a time slot',
      if (!const {'card', 'cash', 'voucher'}.contains(map['payment']))
        'payment': 'Pick a payment method',
    };
    if (lines.isEmpty) {
      return const ApiResponse(422, {
        'message': 'Your cart is empty',
        'errors': <String, String>{},
      });
    }
    if (errors.isNotEmpty) {
      return ApiResponse(422, {
        'message': 'Check the delivery details',
        'errors': errors,
      });
    }
    _orderNumbers++;
    final order = <String, Object?>{
      'id': 'o$_orderNumbers',
      'number': '#$_orderNumbers',
      'status': 'placed',
      'items': lines,
      'total': cart['total'],
      'address': address,
      'deliveryDate': '${map['deliveryDate']}',
      'slot': map['slot'],
      'payment': map['payment'],
      'notes': '${map['notes'] ?? ''}',
    };
    orders[email]!.insert(0, order);
    carts.remove(email);
    return ApiResponse(201, order);
  }
}
