import 'package:trama/testing.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// Thrown by [ShopApi] while [ShopApi.offline] is on, as a socket error
/// would be.
final class ShopApiOffline implements Exception {
  /// Creates the error.
  const ShopApiOffline();

  @override
  String toString() => 'ShopApiOffline: no connection';
}

/// The `shop.api` service of the example: an in-memory REST API with a
/// latency, so loading states, cancellation and double taps can be seen.
///
/// - `GET /products?q=` lists the products whose name contains `q`.
/// - `POST /cart/<id>` with `{"quantity": n}` adds to the cart.
/// - `PUT /counter` with `{"value": n}` saves the counter.
/// - `GET /orders?status=&q=&cursor=&limit=` pages through the [orders] with
///   that `status` whose number contains `q`: `{"data": [...], "next": c}`,
///   with `next` `null` on the last page.
///
/// Every request needs the `authorization` header, which the app adds with
/// a `ServiceMiddleware`; without it the answer is 401. [outage] answers
/// every request with that status and [offline] throws [ShopApiOffline].
///
/// The requests go through [fake], a `FakeService` of
/// `package:trama/testing.dart` whose answers come from the data here: it
/// waits the [latency], stops waiting when a request is cancelled, records
/// [requests] and [cancelled], and counts the requests still waiting in
/// `fake.inFlight`, which the tests pump until it is zero.
final class ShopApi implements TramaService {
  /// Creates the API answering after [latency].
  ShopApi({this.latency = const Duration(milliseconds: 600)}) {
    final delay = latency > Duration.zero ? latency : null;
    for (final (method, path) in [
      ('GET', '/products'),
      ('GET', '/orders'),
      ('PUT', '/counter'),
      for (final product in products) ('POST', '/cart/${product['id']}'),
    ]) {
      fake.answer(method, path, _answer, delay: delay);
    }
  }

  /// How long every answer takes.
  final Duration latency;

  /// Where the requests go: it adds the [latency] and records them.
  late final FakeService fake = FakeService(fallback: _answer);

  /// When set, every request is answered with this status.
  int? outage;

  /// When true, every request fails as a network error.
  bool offline = false;

  /// The products on sale.
  final List<Map<String, Object?>> products = [
    {'id': 'p1', 'name': 'Coffee beans', 'price': 12.5},
    {'id': 'p2', 'name': 'Tea sampler', 'price': 8},
    {'id': 'p3', 'name': 'Ceramic mug', 'price': 15},
  ];

  /// The orders of the customer, newest first: 30 open and 30 done.
  final List<Map<String, Object?>> orders = [
    for (var i = 60; i >= 1; i--)
      {
        'id': 'o$i',
        'number': 'Order #${1000 + i}',
        'status': i.isEven ? 'open' : 'done',
        'total': 10.0 + i,
      },
  ];

  /// Quantity in the cart by product id.
  final Map<String, int> cart = {};

  /// The last value saved by `PUT /counter`.
  int counter = 0;

  /// Every request received, in order.
  List<TramaRequest> get requests => fake.requests;

  /// The requests cancelled before they were answered.
  List<TramaRequest> get cancelled => fake.cancelled;

  /// The requests received for `method path`.
  List<TramaRequest> requestsTo(String method, String path) =>
      fake.requestsTo(method, path);

  @override
  Future<TramaResponse> send(TramaRequest request) => fake.send(request);

  /// The answer to [request], once its [latency] is over.
  TramaResponse _answer(TramaRequest request) {
    if (offline) throw const ShopApiOffline();
    if (request.headers['authorization'] == null) {
      return const TramaResponse(401, body: {'message': 'missing token'});
    }
    final status = outage;
    if (status != null) {
      return TramaResponse(status, body: {'message': 'service unavailable'});
    }
    return switch ((request.method, request.path)) {
      ('GET', '/products') => _list(request.query['q'] ?? ''),
      ('GET', '/orders') => _orders(request.query),
      ('PUT', '/counter') => _saveCounter(request.body),
      ('POST', final path) when path.startsWith('/cart/') => _addToCart(
        path.substring('/cart/'.length),
        request.body,
      ),
      _ => TramaResponse(404, body: {'message': 'no route ${request.path}'}),
    };
  }

  /// `GET /products?q=`: the products whose name contains [query].
  TramaResponse _list(String query) {
    final needle = query.trim().toLowerCase();
    return TramaResponse(
      200,
      body: [
        for (final product in products)
          if ('${product['name']}'.toLowerCase().contains(needle)) product,
      ],
    );
  }

  /// `GET /orders`: one page of the orders with the `status` of [query]
  /// whose number contains its `q`; the cursor is where the page starts.
  TramaResponse _orders(Map<String, String> query) {
    final needle = (query['q'] ?? '').trim().toLowerCase();
    final matching = [
      for (final order in orders)
        if (order['status'] == query['status'] &&
            '${order['number']}'.toLowerCase().contains(needle))
          order,
    ];
    final start = int.tryParse(query['cursor'] ?? '') ?? 0;
    final limit = int.tryParse(query['limit'] ?? '') ?? 10;
    final end = start + limit < matching.length
        ? start + limit
        : matching.length;
    return TramaResponse(
      200,
      body: {
        'data': start < matching.length
            ? matching.sublist(start, end)
            : const <Object?>[],
        'next': end < matching.length ? '$end' : null,
      },
    );
  }

  /// `PUT /counter`: keeps the `value` of [body].
  TramaResponse _saveCounter(Object? body) {
    if (body case {'value': final int value}) counter = value;
    return TramaResponse(200, body: {'value': counter});
  }

  /// `POST /cart/<id>`: adds the `quantity` of [body] to the cart.
  TramaResponse _addToCart(String id, Object? body) {
    if (!products.any((p) => p['id'] == id)) {
      return TramaResponse(404, body: {'message': 'unknown product $id'});
    }
    final quantity = switch (body) {
      {'quantity': final int n} when n > 0 => n,
      _ => 1,
    };
    cart[id] = (cart[id] ?? 0) + quantity;
    return TramaResponse(
      200,
      body: {
        'id': id,
        'quantity': cart[id],
        'items': cart.values.fold(0, (a, b) => a + b),
      },
    );
  }
}
