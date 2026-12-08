import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:trama_core/trama.dart';

import 'support/legacy_catalog.dart';

import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';

import 'support/screen.dart';

const _cards = ServiceSpec('cards', version: 2);

Map<String, Object?> _expr(String source) => {r'$': source};

Map<String, Object?> _fetch({
  String service = 'cards',
  Object? path,
  Map<String, Object?> extra = const {},
  bool onError = true,
}) => {
  'do': 'fetch',
  'service': service,
  'path': path ?? _expr(r"'/invoices/${id}'"),
  ...extra,
  'as': 'res',
  if (onError)
    'onError': [
      {'do': 'set', 'path': 'failure', 'value': _expr('error')},
    ],
  'finally': [
    {'do': 'set', 'path': 'done', 'value': _expr('done + 1')},
  ],
};

Map<String, Object?> _doc({
  Map<String, Object?>? step,
  Map<String, Object?> on = const {},
}) => {
  'id': 'ns/invoices',
  'state': {'id': 7, 'failure': null, 'r': null, 'done': 0},
  'actions': {
    'load': [
      step ?? _fetch(),
      {'do': 'set', 'path': 'r', 'value': _expr('res')},
      {'do': 'return', 'value': _expr('res')},
    ],
  },
  'on': on,
};

TestScreen _screen(
  FakeService service, {
  Map<String, Object?>? doc,
  ServiceSpec spec = _cards,
  void Function(TramaRegistry<void> registry)? setup,
}) => TestScreen(
  doc ?? _doc(),
  setup: (r) {
    r
      ..use(sdkActions)
      ..service(spec, service);
    setup?.call(r);
  },
);

void main() {
  group('fetch', () {
    test('success: as receives {status, body, headers}', () async {
      final service = FakeService()
        ..replyJson('GET', '/invoices/7', 200, {'total': 10.5}, {'etag': 'x'});
      final screen = _screen(service);
      final result = await screen.run('load');
      expect(result, {
        'status': 200,
        'body': {'total': 10.5},
        'headers': {'etag': 'x'},
      });
      expect(screen.read('r.body.total'), 10.5);
      expect(screen.read('failure'), isNull);
      expect(screen.read('done'), 1);
      final request = service.requests.single;
      expect(request.method, 'GET');
      expect(request.path, '/invoices/7');
      expect(request.service, 'cards');
      expect(request.body, isNull);
      expect(screen.errors, isEmpty);
    });

    test('method, query, headers and body go in the TramaRequest', () async {
      final service = FakeService()..replyJson('POST', '/pay', 201, 'ok');
      final screen = _screen(
        service,
        doc: _doc(
          step: _fetch(
            path: '/pay',
            extra: {
              'method': 'post',
              'query': {'page': _expr('id'), 'empty': null, 'active': true},
              'headers': {'x-id': _expr('id')},
              'body': {'amount': _expr('id * 2')},
            },
          ),
        ),
      );
      expect(await screen.run('load'), containsPair('status', 201));
      final request = service.requests.single;
      expect(request.method, 'POST');
      expect(request.query, {'page': '7', 'active': 'true'});
      expect(request.headers, {'x-id': '7'});
      expect(request.body, {'amount': 14});
    });

    for (final status in [404, 500]) {
      test(
        '$status goes to onError with error.type http and error.data',
        () async {
          final service = FakeService()
            ..replyJson('GET', '/invoices/7', status, {'reason': 'x'});
          final screen = _screen(service);
          await screen.run('load');
          expect(screen.read('failure.type'), 'http');
          expect(screen.read('failure.data.status'), status);
          expect(screen.read('failure.data.body.reason'), 'x');
          expect(screen.read('failure.message'), contains('$status'));
          expect(screen.read('done'), 1);
          expect(screen.errors, isEmpty);
        },
      );
    }

    test(
      'without onError, the http error is reported and the sequence stops',
      () async {
        final service = FakeService()..replyJson('GET', '/invoices/7', 503);
        final screen = _screen(
          service,
          doc: _doc(step: _fetch(onError: false)),
        );
        expect(await screen.run('load'), isNull);
        expect(screen.read('r'), isNull);
        expect(screen.read('done'), 1);
        expect(screen.errors.single.kind, ErrorKind.action);
        expect(screen.errors.single.message, contains('503'));
      },
    );

    test('a service exception becomes error.type network', () async {
      final service = FakeService()
        ..fail('GET', '/invoices/7', StateError('no network'));
      final screen = _screen(service);
      await screen.run('load');
      expect(screen.read('failure.type'), 'network');
      expect(screen.read('failure.message'), contains('no network'));
      expect(screen.read('done'), 1);
    });

    test('a service ActionException passes through as is', () async {
      final service = FakeService()
        ..fail(
          'GET',
          '/invoices/7',
          ActionException('session expired', type: 'auth', data: 401),
        );
      final screen = _screen(service);
      await screen.run('load');
      expect(screen.read('failure.type'), 'auth');
      expect(screen.read('failure.data'), 401);
    });

    test('ServiceSpec timeout: timeout error and the service sees the '
        'cancellation', () {
      fakeAsync((async) {
        final service = FakeService()
          ..replyJson(
            'GET',
            '/invoices/7',
            200,
            null,
            const {},
            const Duration(seconds: 5),
          );
        final screen = _screen(
          service,
          spec: const ServiceSpec(
            'cards',
            timeout: Duration(milliseconds: 300),
          ),
        );
        unawaited(screen.run('load'));
        async.elapse(const Duration(milliseconds: 299));
        expect(screen.read('failure'), isNull);
        async.elapse(const Duration(milliseconds: 1));
        async.flushMicrotasks();
        expect(screen.read('failure.type'), 'timeout');
        expect(screen.read('done'), 1);
        expect(service.cancelled, hasLength(1));
        expect(service.requests.single.isCancelled, isTrue);
      });
    });

    test(
      'dispose cancels: the service sees it, the result is discarded and the '
      'finally runs',
      () {
        fakeAsync((async) {
          final service = FakeService()
            ..replyJson(
              'GET',
              '/invoices/7',
              200,
              'late',
              const {},
              const Duration(seconds: 1),
            );
          final screen = _screen(service);
          Object? result = 'pending';
          unawaited(screen.run('load').then((value) => result = value));
          async.elapse(const Duration(milliseconds: 100));
          screen.session.dispose();
          async.elapse(const Duration(seconds: 2));
          expect(service.requests.single.isCancelled, isTrue);
          expect(service.cancelled, hasLength(1));
          expect(result, isNull);
          expect(screen.read('r'), isNull);
          expect(screen.read('failure'), isNull);
          expect(screen.read('done'), 1);
          expect(screen.errors, isEmpty);
        });
      },
    );

    test('restart cancels the previous request and the last one wins', () {
      fakeAsync((async) {
        final service = FakeService()
          ..answer('GET', '/invoices/7', (request) async {
            await Future<void>.delayed(const Duration(seconds: 1));
            return TramaResponse(200, body: request.query['n']);
          });
        final screen = _screen(
          service,
          doc: {
            ..._doc(),
            'on': {
              'load': {
                'policy': 'restart',
                'do': [
                  _fetch(
                    extra: {
                      'query': {'n': _expr('event')},
                    },
                  ),
                  {'do': 'set', 'path': 'r', 'value': _expr('res.body')},
                ],
              },
            },
          },
        );
        unawaited(screen.session.dispatch('load', 1));
        async.elapse(const Duration(milliseconds: 200));
        unawaited(screen.session.dispatch('load', 2));
        async.elapse(const Duration(seconds: 2));
        expect(service.requests, hasLength(2));
        expect(service.requests.first.isCancelled, isTrue);
        expect(service.requests.last.isCancelled, isFalse);
        expect(screen.read('r'), '2');
        expect(screen.read('done'), 2);
        expect(screen.errors, isEmpty);
      });
    });

    test('an unregistered service fails with a clear message', () async {
      final screen = TestScreen(_doc(), setup: (r) => r.use(sdkActions));
      await screen.run('load');
      expect(screen.read('failure.type'), 'action');
      expect(screen.read('failure.message'), contains('not registered'));
    });

    test('an absolute path or one with a host is refused', () async {
      final service = FakeService();
      final screen = _screen(
        service,
        doc: _doc(step: _fetch(path: 'https://other.host/x')),
      );
      await screen.run('load');
      expect(screen.read('failure.message'), contains('relative'));
      expect(service.requests, isEmpty);
    });

    test('without sdkActions, fetch is an unregistered action', () async {
      final screen = TestScreen(
        _doc(),
        setup: (r) => r.service(_cards, FakeService()),
      );
      await screen.run('load');
      expect(screen.read('failure.message'), contains('not registered'));
    });
  });

  group('ServiceMiddleware in fetch', () {
    test(
      'global and per service: auth header, in registration order',
      () async {
        final log = <String>[];
        final service = FakeService()..replyJson('GET', '/invoices/7', 200);
        final screen = _screen(
          service,
          setup: (r) => r
            ..serviceMiddleware(
              ServiceMiddleware.of((request, next) {
                log.add('global ${request.service}');
                return next(
                  request.copyWith(
                    headers: {...request.headers, 'authorization': 'Bearer t1'},
                  ),
                );
              }),
            )
            ..serviceMiddleware(
              ServiceMiddleware.of((request, next) {
                log.add('cards');
                return next(
                  request.copyWith(headers: {...request.headers, 'x-app': '1'}),
                );
              }),
              service: 'cards',
            ),
        );
        await screen.run('load');
        expect(log, ['global cards', 'cards']);
        expect(service.requests.single.headers, {
          'authorization': 'Bearer t1',
          'x-app': '1',
        });
      },
    );

    test('token refresh with a retry', () async {
      var token = 'old';
      final service = FakeService()
        ..replyJson('GET', '/invoices/7', 401)
        ..replyJson('GET', '/invoices/7', 200, 'ok');
      final screen = _screen(
        service,
        setup: (r) => r.serviceMiddleware(
          ServiceMiddleware.of((request, next) async {
            TramaRequest signed() =>
                request.copyWith(headers: {'authorization': token});
            final first = await next(signed());
            if (first.status != 401) return first;
            token = 'new';
            return next(signed());
          }),
          service: 'cards',
        ),
      );
      expect(await screen.run('load'), containsPair('body', 'ok'));
      expect(
        [
          for (final request in service.requests)
            request.headers['authorization'],
        ],
        ['old', 'new'],
      );
      expect(screen.read('failure'), isNull);
    });

    test('a short-circuit mock does not reach the service', () async {
      final service = FakeService();
      final screen = _screen(
        service,
        setup: (r) => r.serviceMiddleware(
          ServiceMiddleware.of(
            (request, next) async =>
                const TramaResponse(200, body: {'mock': true}),
          ),
        ),
      );
      expect(await screen.run('load'), containsPair('body', {'mock': true}));
      expect(service.requests, isEmpty);
    });

    test('a retry sees the timeout and tries again with a fresh deadline', () {
      fakeAsync((async) {
        var attempts = 0;
        final service = FakeService()
          ..replyJson(
            'GET',
            '/invoices/7',
            200,
            'slow',
            const {},
            const Duration(seconds: 1),
          )
          ..replyJson('GET', '/invoices/7', 200, 'fast');
        final screen = _screen(
          service,
          spec: const ServiceSpec(
            'cards',
            timeout: Duration(milliseconds: 500),
          ),
          setup: (r) => r.serviceMiddleware(
            ServiceMiddleware.of((request, next) async {
              attempts++;
              try {
                return await next(request);
              } on ActionException catch (error) {
                if (error.type != 'timeout') rethrow;
                attempts++;
                return next(request);
              }
            }),
          ),
        );
        unawaited(screen.run('load'));
        async.elapse(const Duration(seconds: 2));
        expect(attempts, 2);
        expect(screen.read('r.body'), 'fast');
        expect(service.cancelled, hasLength(1));
      });
    });
  });

  group('observers', () {
    test('request and response observed with the service', () async {
      final observer = RecordingObserver();
      final service = FakeService()
        ..replyJson('GET', '/invoices/7', 200, 'ok', {'etag': 'x'});
      final screen = _screen(service, setup: (r) => r.observer(observer));
      await screen.run('load');
      final requested = observer.of<ServiceRequested>().single;
      expect(requested.service, 'cards');
      expect(requested.sensitive, isFalse);
      final responded = observer.of<ServiceResponded>().single;
      expect(responded.response!.body, 'ok');
      expect(observer.of<ActionStarted>().single.args, isNotNull);
    });

    test('sensitive service: only method, path and status', () async {
      final observer = RecordingObserver();
      final service = FakeService()
        ..replyJson('POST', '/pix', 200, {'key': 'secret'}, {'k': 'v'});
      final screen = _screen(
        service,
        spec: const ServiceSpec('cards', sensitive: true),
        doc: _doc(
          step: _fetch(
            path: '/pix',
            extra: {
              'method': 'POST',
              'headers': {'authorization': 'x'},
              'query': {'cpf': '1'},
              'body': {'password': '123'},
            },
          ),
        ),
        setup: (r) => r.observer(observer),
      );
      await screen.run('load');
      final requested = observer.of<ServiceRequested>().single;
      expect(requested.sensitive, isTrue);
      expect(requested.request.method, 'POST');
      expect(requested.request.path, '/pix');
      expect(requested.request.headers, isEmpty);
      expect(requested.request.query, isEmpty);
      expect(requested.request.body, isNull);
      final responded = observer.of<ServiceResponded>().single;
      expect(responded.response!.status, 200);
      expect(responded.response!.body, isNull);
      expect(responded.response!.headers, isEmpty);
      final started = observer.of<ActionStarted>().single;
      expect(started.sensitive, isTrue);
      expect(started.args, isNull);
      expect(observer.of<ActionCompleted>().single.result, isNull);
      expect(screen.read('r.body.key'), 'secret');
    });

    test(
      'failing sensitive service: no error in the event or the report',
      () async {
        final observer = RecordingObserver();
        final service = FakeService()
          ..fail('GET', '/invoices/7', StateError('token abc'));
        final screen = _screen(
          service,
          spec: const ServiceSpec('cards', sensitive: true),
          doc: _doc(step: _fetch(onError: false)),
          setup: (r) => r.observer(observer),
        );
        await screen.run('load');
        final responded = observer.of<ServiceResponded>().single;
        expect(responded.failed, isTrue);
        expect(responded.error, isNull);
        expect(observer.of<ActionFailed>().single.error, isNull);
        expect(observer.of<ActionFailed>().single.errorType, 'network');
        expect(screen.errors.single.cause, isNull);
        expect(screen.errors.single.message, isNot(contains('token abc')));
      },
    );
  });

  group('validation', () {
    final catalog = TramaCatalog.merge([
      legacyCatalog,
      TramaCatalog(services: const [_cards]),
    ]);

    List<(String, String)> issues(Map<String, Object?> step) => [
      for (final issue in tramaValidate(
        TramaDocument.parse({
          'sdui': 1,
          'state': {'id': 1, 'name': 'cards'},
          'root': {
            'type': 'button',
            'on': {
              'tap': [step],
            },
          },
        }),
        catalog,
      ))
        (issue.code, issue.path),
    ];

    test('a valid fetch has no issue', () {
      expect(
        issues({
          'do': 'fetch',
          'service': 'cards',
          'path': _expr(r"'/invoices/${id}'"),
          'method': 'PUT',
        }),
        isEmpty,
      );
    });

    test('service in an expression is an error', () {
      expect(issues({'do': 'fetch', 'service': _expr('name'), 'path': '/x'}), [
        ('service-not-constant', 'root.on.tap[0].service'),
      ]);
    });

    test('a service outside the catalog is an error', () {
      expect(issues({'do': 'fetch', 'service': 'bills', 'path': '/x'}), [
        ('unknown-service', 'root.on.tap[0].service'),
      ]);
    });

    test('a path without a slash or with a host is an error', () {
      expect(issues({'do': 'fetch', 'service': 'cards', 'path': 'x'}), [
        ('fetch-path', 'root.on.tap[0].path'),
      ]);
      expect(
        issues({'do': 'fetch', 'service': 'cards', 'path': '//host/x'}),
        [('fetch-path', 'root.on.tap[0].path')],
      );
    });

    test('no service, no path and an invalid method', () {
      expect(
        issues({'do': 'fetch', 'method': 'TRACE'}),
        unorderedEquals([
          ('missing-arg', 'root.on.tap[0]'),
          ('missing-arg', 'root.on.tap[0]'),
          ('arg-type', 'root.on.tap[0].method'),
        ]),
      );
    });
  });

  group('requirements', () {
    final catalog = TramaCatalog.merge([
      legacyCatalog,
      TramaCatalog(
        services: const [_cards, ServiceSpec('bills', version: 3)],
      ),
    ]);
    final document = TramaDocument.parse({
      'sdui': 1,
      'state': {'id': 1},
      'on': {
        'init': [
          {'do': 'fetch', 'service': 'cards', 'path': '/a'},
          {
            'do': 'fetch',
            'service': 'bills',
            'path': '/b',
            'onError': [
              {'do': 'fetch', 'service': 'cards', 'path': '/c'},
            ],
          },
        ],
      },
      'root': {'type': 'box'},
    });

    test('requires.services lists each service with the spec version', () {
      final requires = requirementsOf(document, catalog);
      expect(requires.services, {'bills': 3, 'cards': 2});
      expect(requires.actions, {'fetch': 1});
      expect(requires.toJson()['services'], {'bills': 3, 'cards': 2});
    });

    test('select refuses the app without the service and accepts the old candidate', () {
      final requires = requirementsOf(document, catalog);
      final entry = ManifestEntry(
        id: 'ns/x',
        source: 'lib/x.dart',
        candidates: [
          ManifestCandidate(
            file: 'files/new.json',
            hash: 'new',
            bytes: 1,
            requires: requires,
          ),
          ManifestCandidate(
            file: 'files/old.json',
            hash: 'old',
            bytes: 1,
            requires: Requirements(sdui: 1, expr: 1),
          ),
        ],
      );
      final withoutBills = Capabilities.of(
        TramaCatalog.merge([
          legacyCatalog,
          TramaCatalog(services: const [_cards]),
        ]),
      );
      expect(requires.missingFrom(withoutBills), ['service bills v3']);
      expect(entry.select(withoutBills)!.hash, 'old');
      expect(entry.select(Capabilities.of(catalog))!.hash, 'new');
      final oldBills = Capabilities.of(
        TramaCatalog.merge([
          legacyCatalog,
          TramaCatalog(
            services: const [_cards, ServiceSpec('bills', version: 2)],
          ),
        ]),
      );
      expect(entry.select(oldBills)!.hash, 'old');
    });
  });

  group('FakeService', () {
    test('requestsTo, delay and observed cancellation', () {
      fakeAsync((async) {
        final service = FakeService()
          ..reply(
            'GET',
            '/x',
            const TramaResponse(200),
            delay: const Duration(seconds: 1),
          );
        final token = CancelToken();
        Object? failure;
        unawaited(
          service
              .send(
                TramaRequest(method: 'GET', path: '/x', cancellation: token),
              )
              .then<void>((_) {}, onError: (Object error) => failure = error),
        );
        async.elapse(const Duration(milliseconds: 10));
        token.cancel();
        async.flushMicrotasks();
        expect(failure, isA<ActionException>());
        expect((failure! as ActionException).type, 'cancelled');
        expect(service.cancelled, hasLength(1));
        expect(service.requestsTo('get', '/x'), hasLength(1));
      });
    });

    test('inFlight goes up and down with delay', () {
      fakeAsync((async) {
        final service = FakeService()
          ..replyJson('GET', '/a', 200, 'a', {}, const Duration(seconds: 1))
          ..replyJson('GET', '/b', 200, 'b', {}, const Duration(seconds: 3));
        final bodies = <Object?>[];
        void send(String path) => unawaited(
          service
              .send(TramaRequest(method: 'GET', path: path))
              .then((response) => bodies.add(response.body)),
        );
        expect(service.inFlight, 0);
        send('/a');
        send('/b');
        expect(service.inFlight, 2);
        async.elapse(const Duration(milliseconds: 999));
        expect(service.inFlight, 2);
        async.elapse(const Duration(milliseconds: 1));
        expect(service.inFlight, 1);
        expect(bodies, ['a']);
        async.elapse(const Duration(seconds: 2));
        expect(service.inFlight, 0);
        expect(bodies, ['a', 'b']);
      });
    });

    test(
      'inFlight goes down on failure, cancellation, fallback and async handler '
      'finish',
      () {
        fakeAsync((async) {
          final gate = Completer<TramaResponse>();
          final service = FakeService()
            ..fail('GET', '/error', Exception('offline'))
            ..reply(
              'GET',
              '/slow',
              const TramaResponse(200),
              delay: const Duration(seconds: 5),
            )
            ..answer('GET', '/gate', (_) => gate.future);
          final failures = <Object>[];
          Future<void> send(String path, [CancelSignal? token]) => service
              .send(
                TramaRequest(
                  method: 'GET',
                  path: path,
                  cancellation: token ?? CancelSignal.never,
                ),
              )
              .then<void>((_) {}, onError: failures.add);

          unawaited(send('/error'));
          expect(service.inFlight, 1);
          async.flushMicrotasks();
          expect(service.inFlight, 0);
          expect(failures.single, isA<Exception>());

          final token = CancelToken();
          unawaited(send('/slow', token));
          async.elapse(const Duration(seconds: 1));
          expect(service.inFlight, 1);
          token.cancel();
          async.flushMicrotasks();
          expect(service.inFlight, 0);
          expect(service.cancelled, hasLength(1));

          unawaited(send('/none'));
          async.flushMicrotasks();
          expect(service.inFlight, 0);

          unawaited(send('/gate'));
          async.flushMicrotasks();
          expect(service.inFlight, 1);
          gate.complete(const TramaResponse(204));
          async.flushMicrotasks();
          expect(service.inFlight, 0);
          expect(failures, hasLength(2));
        });
      },
    );

    test('inFlight on a screen: fetch with delay goes up and down', () {
      fakeAsync((async) {
        final service = FakeService()
          ..replyJson(
            'GET',
            '/invoices/7',
            200,
            {'total': 1},
            {},
            const Duration(milliseconds: 300),
          );
        final screen = _screen(service);
        unawaited(screen.run('load'));
        async.flushMicrotasks();
        expect(service.inFlight, 1);
        expect(screen.read('r'), isNull);
        async.elapse(const Duration(milliseconds: 300));
        expect(service.inFlight, 0);
        expect(screen.read('r.body.total'), 1);
      });
    });
  });
}
