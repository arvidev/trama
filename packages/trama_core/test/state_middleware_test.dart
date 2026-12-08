import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/screen.dart';

StateMiddleware _upper = StateMiddleware.of(
  (write, next) => next(
    write.value is String
        ? write.withValue((write.value! as String).toUpperCase())
        : write,
  ),
);

StateMiddleware _noNegative = StateMiddleware.of(
  (write, next) => write.value is num && (write.value! as num) < 0
      ? StateWrite.veto
      : next(write),
);

TestScreen _screen({List<StateMiddleware> middlewares = const []}) =>
    TestScreen(
      {
        'id': 'ns/form',
        'state': {
          'name': 'a',
          'n': 0,
          'items': [
            {'q': 1},
          ],
        },
        'actions': {
          'name': {
            'do': 'set',
            'path': 'name',
            'value': {r'$': 'event'},
          },
          'n': {
            'do': 'set',
            'path': 'n',
            'value': {r'$': 'event'},
          },
          'host': {
            'do': 'app.write',
            'path': {r'$': 'event.path'},
            'value': {r'$': 'event.value'},
          },
        },
      },
      setup: (r) {
        r.action(
          action('app.write', (call) {
            call.state.write(call.string('path')!, call['value']);
            return null;
          }),
        );
        for (final middleware in middlewares) {
          r.stateMiddleware(middleware);
        }
      },
    );

void main() {
  group('transformation', () {
    test('in set', () async {
      final view = _screen(middlewares: [_upper]);
      await view.run('name', {'event': 'mary'});
      expect(view.read('name'), 'MARY');
    });

    test('in bind (assign)', () {
      final view = _screen(middlewares: [_upper]);
      final stored = view.session.assign(
        TramaExpr.parse('name'),
        TramaSession.rootScope,
        'joão',
      );
      expect(view.read('name'), 'JOÃO');
      expect(stored, 'JOÃO');
    });

    test('in an action state.write and in an app write', () async {
      final view = _screen(middlewares: [_upper]);
      await view.run('host', {
        'event': {'path': 'name', 'value': 'anna'},
      });
      expect(view.read('name'), 'ANNA');
      view.session.write('name', 'beth');
      expect(view.read('name'), 'BETH');
    });

    test('sees path, old value and screen', () {
      final writes = <StateWrite>[];
      Object? during;
      final view = _screen(
        middlewares: [
          StateMiddleware.of((write, next) {
            writes.add(write);
            during = write.state.read('items[0].q');
            return next(write);
          }),
        ],
      );
      view.session.write('items[0].q', 2);
      final write = writes.single;
      expect(write.path, 'items[0].q');
      expect(write.segments, ['items', 0, 'q']);
      expect(write.key, 'items');
      expect(write.old, 1);
      expect(write.value, 2);
      expect(write.screen, 'ns/form');
      expect(during, 1);
      expect(view.read('items[0].q'), 2);
    });
  });

  group('veto', () {
    test('in set the write does not happen', () async {
      final view = _screen(middlewares: [_noNegative]);
      await view.run('n', {'event': 3});
      await view.run('n', {'event': -1});
      expect(view.read('n'), 3);
    });

    test('in bind the write does not happen and nobody is notified', () {
      final view = _screen(middlewares: [_noNegative]);
      var notified = 0;
      view.session.subscribe(const [
        ['state', 'n'],
      ], () => notified++);
      final target = TramaExpr.parse('n');
      expect(view.session.assign(target, TramaSession.rootScope, -5), 0);
      expect(view.read('n'), 0);
      expect(notified, 0);
      expect(view.session.assign(target, TramaSession.rootScope, 5), 5);
      expect(notified, 1);
    });

    test('in an action state.write', () async {
      final view = _screen(middlewares: [_noNegative]);
      await view.run('host', {
        'event': {'path': 'n', 'value': -2},
      });
      expect(view.read('n'), 0);
    });
  });

  test('order: the first registered is the outermost', () {
    final log = <String>[];
    StateMiddleware trace(String name) => StateMiddleware.of((write, next) {
      log.add('$name>${write.value}');
      final value = next(write);
      log.add('<$name$value');
      return value;
    });
    final view = _screen(middlewares: [trace('a'), _upper, trace('b')]);
    view.session.write('name', 'x');
    expect(log, ['a>x', 'b>X', '<bX', '<aX']);
  });

  test(
    'a middleware exception fails the write, which falls to onError',
    () async {
      final view = TestScreen(
        {
          'state': {'n': 0},
          'actions': {
            'a': {
              'do': 'set',
              'path': 'n',
              'value': 1,
              'onError': {
                'do': 'set',
                'path': 'failure',
                'value': {r'$': 'error.message'},
              },
            },
          },
        },
        setup: (r) => r.stateMiddleware(
          StateMiddleware.of(
            (write, next) =>
                write.key == 'n' ? throw StateError('blocked') : next(write),
          ),
        ),
      );
      await view.run('a');
      expect(view.read('n'), 0);
      expect(view.read('failure'), 'blocked');
    },
  );

  test('setEnv and replace do not go through the middleware', () {
    final writes = <String>[];
    final view = _screen(
      middlewares: [
        StateMiddleware.of((write, next) {
          writes.add(write.path);
          return next(write);
        }),
      ],
    );
    view.session.setEnv('theme', 'dark');
    expect(view.read('env.theme'), 'dark');
    view.session.replace(view.session.document);
    expect(writes, isEmpty);
  });

  test('a write of the whole state arrives with an empty path', () {
    final writes = <StateWrite>[];
    final view = _screen(
      middlewares: [
        StateMiddleware.of((write, next) {
          writes.add(write);
          return next(write);
        }),
      ],
    );
    view.session.write('state', {'name': 'z'});
    expect(writes.single.key, isNull);
    expect(writes.single.path, '');
    expect(view.read('name'), 'z');
  });

  test('with no middleware or observer, there is no state pipeline', () {
    final view = _screen();
    expect(view.snapshot.extensions.state, isNull);
    view.session.write('name', 'b');
    expect(view.read('name'), 'b');
  });
}
