import 'dart:async';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

final class _Resolver implements DeferResolver {
  _Resolver(this.answer);

  final FutureOr<List<Object?>> Function(List<DeferRequest> requests) answer;
  final List<List<DeferRequest>> batches = [];

  @override
  Future<List<Object?>> resolve(List<DeferRequest> requests) async {
    batches.add(requests);
    return answer(requests);
  }
}

Map<String, Object?> _doc(String text, {String? id}) => {
  'sdui': 1,
  'id': ?id,
  'root': {'type': 'text', 'text': text},
};

TramaSession _session({
  DeferResolver? defer,
  Map<String, Object?> env = const {},
  List<TramaError>? errors,
}) => TramaSession(
  document: TramaDocument.parse(_doc('parent', id: 'example/home')),
  env: env,
  defer: defer,
  onError: errors?.add,
);

String? _text(TramaDocument document) =>
    (document.root.props['text']! as TramaConstant).value as String?;

void main() {
  group('DeferResolver', () {
    test(
      'requests of the same round go together and come back by position',
      () async {
        final resolver = _Resolver(
          (requests) => [
            for (final request in requests)
              _doc('${request.source}:${request.params['month']}'),
          ],
        );
        final session = _session(defer: resolver);
        final results = await Future.wait([
          session.loadDeferred(const DeferRequest('invoice', {'month': 1})),
          session.loadDeferred(const DeferRequest('invoice', {'month': 2})),
          session.loadDeferred(const DeferRequest('offers')),
        ]);
        expect(resolver.batches, hasLength(1));
        expect(resolver.batches.single.map((r) => r.source), [
          'invoice',
          'invoice',
          'offers',
        ]);
        expect(results.map(_text), ['invoice:1', 'invoice:2', 'offers:null']);
      },
    );

    test(
      'the same source with different params gets different documents',
      () async {
        final session = _session(
          defer: _Resolver(
            (requests) => [
              for (final request in requests)
                TramaDocument.parse(_doc('card ${request.params['last4']}')),
            ],
          ),
        );
        final a = session.loadDeferred(
          const DeferRequest('card', {'last4': '1234'}),
        );
        final b = session.loadDeferred(
          const DeferRequest('card', {'last4': '9876'}),
        );
        expect(_text(await a), 'card 1234');
        expect(_text(await b), 'card 9876');
      },
    );

    test(
      'null or an exception at one position fails only that request',
      () async {
        final session = _session(
          defer: _Resolver(
            (requests) => [_doc('ok'), null, StateError('no network')],
          ),
        );
        final ok = session.loadDeferred(const DeferRequest('a'));
        final missing = session.loadDeferred(const DeferRequest('b'));
        final failure = session.loadDeferred(const DeferRequest('c'));
        expect(_text(await ok), 'ok');
        await expectLater(
          missing,
          throwsA(
            isA<ActionException>().having(
              (e) => e.message,
              'message',
              contains('"b"'),
            ),
          ),
        );
        await expectLater(failure, throwsStateError);
      },
    );

    test('a wrong number of answers fails the whole batch', () async {
      final session = _session(
        defer: _Resolver((requests) => [_doc('only one')]),
      );
      final a = session.loadDeferred(const DeferRequest('a'));
      final b = session.loadDeferred(const DeferRequest('b'));
      await expectLater(a, throwsA(isA<ActionException>()));
      await expectLater(b, throwsA(isA<ActionException>()));
    });

    test('invalid JSON fails only that request', () async {
      final session = _session(
        defer: _Resolver((requests) => ['{"sdui": 1}', _doc('ok')]),
      );
      final broken = session.loadDeferred(const DeferRequest('a'));
      final ok = session.loadDeferred(const DeferRequest('b'));
      await expectLater(broken, throwsA(isA<TramaFormatException>()));
      expect(_text(await ok), 'ok');
    });

    test('without a resolver the request fails', () async {
      await expectLater(
        _session().loadDeferred(const DeferRequest('a')),
        throwsA(isA<ActionException>()),
      );
    });

    test(
      'TramaDeferLoader loads each request and isolates the failures',
      () async {
        final loader = TramaDeferLoader((request) async {
          if (request.source == 'bad') throw StateError('not found');
          return _doc('${request.source} ${request.params['n']}');
        });
        final results = await loader.resolve(const [
          DeferRequest('a', {'n': 1}),
          DeferRequest('bad'),
          DeferRequest('a', {'n': 2}),
        ]);
        expect(results[0], _doc('a 1'));
        expect(results[1], isA<StateError>());
        expect(results[2], _doc('a 2'));
      },
    );
  });

  group('child', () {
    test(
      'the child starts with the env of its parent and follows only the changed keys',
      () {
        final parent = _session(
          env: {
            'user': {'name': 'Ana'},
            'balance': 10,
          },
        );
        final child = parent.child(
          TramaDocument.parse({
            'sdui': 1,
            'root': {'type': 'box'},
          }),
          source: 'offers',
        );
        expect(child.read('env.user.name'), 'Ana');

        var balanceNotices = 0;
        child.subscribe([
          ['env', 'balance'],
        ], () => balanceNotices++);
        parent.setEnv('user', {'name': 'Bia'});
        expect(child.read('env.user.name'), 'Bia');
        expect(balanceNotices, 0);

        parent.setEnv('balance', 25);
        expect(child.read('env.balance'), 25);
        expect(balanceNotices, 1);
      },
    );

    test('a disposed child releases its subscription on the parent', () {
      final parent = _session(env: {'balance': 1});
      final child = parent.child(
        TramaDocument.parse({
          'sdui': 1,
          'root': {'type': 'box'},
        }),
      );
      expect(parent.subscriptionCount, 1);
      child.dispose();
      expect(parent.subscriptionCount, 0);
      parent.setEnv('balance', 2);
      expect(child.read('env.balance'), 1);
    });

    test('errors from the child carry its own id or the source', () {
      final errors = <TramaError>[];
      final parent = _session(errors: errors);
      final withoutId = parent.child(
        TramaDocument.parse(_doc('x')),
        source: 'offers/featured',
      );
      final withId = parent.child(
        TramaDocument.parse(_doc('x', id: 'offers/other')),
        source: 'offers/featured',
      );
      const error = TramaError(kind: ErrorKind.build, message: 'failed');
      withoutId.report(error);
      withId.report(error);
      parent.report(error);
      expect(errors.map((e) => e.documentId), [
        'offers/featured',
        'offers/other',
        'example/home',
      ]);
    });

    test('the child uses the same resolver and the same actions', () async {
      final resolver = _Resolver((requests) => [_doc('grandchild')]);
      final calls = <String>[];
      final parent = TramaSession(
        document: TramaDocument.parse(_doc('parent')),
        defer: resolver,
        actions: tramaActions({
          'app.x': ActionDefinition(
            const ActionSpec('app.x'),
            (call) => calls.add(call.name),
          ),
        }),
      );
      final child = parent.child(
        TramaDocument.parse({
          'sdui': 1,
          'actions': {
            'a': {'do': 'app.x'},
          },
          'root': {'type': 'box'},
        }),
      );
      await child.run('a');
      expect(calls, ['app.x']);
      expect(
        _text(await child.loadDeferred(const DeferRequest('n'))),
        'grandchild',
      );
    });
  });
}
