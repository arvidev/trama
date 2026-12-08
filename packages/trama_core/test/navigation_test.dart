import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';

import 'support/legacy_catalog.dart';

import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';
import 'package:trama_core/widgets.dart' show ArgsWriter;

import 'support/screen.dart';

enum _Choice { yes }

Map<String, Object?> _expr(String source) => {r'$': source};

Map<String, Object?> _doc(
  Map<String, Object?> step, {
  Map<String, Object?> extra = const {},
}) => {
  'id': 'ns/origin',
  'state': {'n': 3, 'r': null, 'failure': null, 'finals': 0},
  'actions': {
    'a': [
      {
        ...step,
        'as': 'res',
        'onError': [
          {'do': 'set', 'path': 'failure', 'value': _expr('error')},
        ],
        'finally': [
          {'do': 'set', 'path': 'finals', 'value': _expr('finals + 1')},
        ],
      },
      {'do': 'set', 'path': 'r', 'value': _expr('res')},
      {'do': 'return', 'value': _expr('res')},
    ],
  },
  ...extra,
};

TestScreen _screen(
  Map<String, Object?> json, {
  void Function(TramaRegistry<void> registry)? setup,
}) => TestScreen(
  json,
  setup: (r) {
    r.use(sdkActions);
    setup?.call(r);
  },
);

Future<Object?> _run(TestScreen view, FakeNavigator navigator) =>
    view.session.run('a', context: navigator.context);

void main() {
  group('push', () {
    test('a screen with params returns the pop value in as', () async {
      final navigator = FakeNavigator({
        'ns/detail': {'ok': true},
      });
      final view = _screen(
        _doc({
          'do': 'push',
          'screen': 'ns/detail',
          'params': {'id': _expr('n'), 'fixed': 'x'},
        }),
      );
      expect(await _run(view, navigator), {'ok': true});
      expect(view.read('r.ok'), true);
      final request = navigator.requests.single as Push;
      final target = request.target as ScreenTarget;
      expect(target.id.value, 'ns/detail');
      expect(target.params, {'id': 3, 'fixed': 'x'});
      expect(request.context, same(navigator.context));
      expect(view.read('finals'), 1);
    });

    test('a route with arguments', () async {
      final navigator = FakeNavigator({'/profile': 2});
      final view = _screen(
        _doc({
          'do': 'push',
          'route': '/profile',
          'arguments': {'tab': _expr('n')},
        }),
      );
      expect(await _run(view, navigator), 2);
      final target = (navigator.requests.single as Push).target as RouteTarget;
      expect(target.name, '/profile');
      expect(target.arguments, {'tab': 3});
      expect(navigator.pushed, ['/profile']);
    });

    test('the result is normalized to JSON before as', () async {
      final when = DateTime.utc(2026, 1, 2);
      final navigator = FakeNavigator({
        '/choice': {'e': _Choice.yes, 'when': when},
      });
      final view = _screen(_doc({'do': 'push', 'route': '/choice'}));
      await _run(view, navigator);
      expect(view.read('r'), {'e': 'yes', 'when': when.toIso8601String()});
    });

    test('a result that is not JSON becomes an action error', () async {
      final navigator = FakeNavigator({'/x': Object()});
      final view = _screen(_doc({'do': 'push', 'route': '/x'}));
      await _run(view, navigator);
      expect(view.read('failure.type'), 'action');
    });

    test('waits for the user with no deadline', () {
      fakeAsync((async) {
        final back = Completer<Object?>();
        final navigator = FakeNavigator()
          ..answer('ns/detail', (_) => back.future);
        final view = _screen(_doc({'do': 'push', 'screen': 'ns/detail'}));
        unawaited(_run(view, navigator));
        async.elapse(const Duration(hours: 2));
        expect(view.read('finals'), 0);
        expect(view.read('failure'), isNull);
        back.complete('done');
        async.flushMicrotasks();
        expect(view.read('r'), 'done');
        expect(view.read('finals'), 1);
      });
    });

    test('dispose while waiting drops the result and runs the finally', () {
      fakeAsync((async) {
        final back = Completer<Object?>();
        final navigator = FakeNavigator()
          ..answer('ns/detail', (_) => back.future);
        final view = _screen(_doc({'do': 'push', 'screen': 'ns/detail'}));
        unawaited(_run(view, navigator));
        async.flushMicrotasks();
        view.session.dispose();
        back.complete('late');
        async.flushMicrotasks();
        expect(view.read('r'), isNull);
        expect(view.read('finals'), 1);
        expect(view.errors, isEmpty);
      });
    });

    test('without a navigator, a clear error', () async {
      final view = _screen(_doc({'do': 'push', 'screen': 'ns/detail'}));
      await view.run('a');
      expect(view.read('failure.type'), 'action');
      expect(view.read('failure.message'), contains('no navigator'));
    });

    for (final (name, step, message) in [
      ('no target', <String, Object?>{'do': 'push'}, 'only one'),
      (
        'screen and route',
        <String, Object?>{'do': 'push', 'screen': 'ns/a', 'route': '/b'},
        'only one',
      ),
      (
        'invalid id',
        <String, Object?>{'do': 'push', 'screen': 'nonamespace'},
        'not a screen id',
      ),
      (
        'arguments with screen',
        <String, Object?>{'do': 'push', 'screen': 'ns/a', 'arguments': 1},
        '"arguments" goes with "route"',
      ),
      (
        'params with route',
        <String, Object?>{
          'do': 'push',
          'route': '/a',
          'params': {'x': 1},
        },
        '"params" goes with "screen"',
      ),
      (
        'empty until',
        <String, Object?>{
          'do': 'pushAndRemoveUntil',
          'route': '/a',
          'until': '',
        },
        '"until"',
      ),
    ]) {
      test('at run time: $name', () async {
        final navigator = FakeNavigator();
        final view = _screen(_doc(step));
        await _run(view, navigator);
        expect(view.read('failure.message'), contains(message));
        expect(navigator.requests, isEmpty);
      });
    }
  });

  group('other Navigator methods', () {
    test('pushReplacement carries the result of the replaced route', () async {
      final navigator = FakeNavigator({'ns/b': 'b'});
      final view = _screen(
        _doc({'do': 'pushReplacement', 'screen': 'ns/b', 'result': 7}),
      );
      expect(await _run(view, navigator), 'b');
      final request = navigator.requests.single as PushReplacement;
      expect(request.result, 7);
      expect(request.target.name, 'ns/b');
    });

    test('pushAndRemoveUntil reads until as first or a name', () async {
      final navigator = FakeNavigator();
      final view = _screen({
        ..._doc({'do': 'pop'}),
        'actions': {
          'a': [
            {'do': 'pushAndRemoveUntil', 'route': '/x', 'until': 'first'},
            {'do': 'pushAndRemoveUntil', 'screen': 'ns/y', 'until': 'ns/home'},
          ],
        },
      });
      await _run(view, navigator);
      final [first, named] = navigator.requests.cast<PushAndRemoveUntil>();
      expect(first.until, const RouteMatch.first());
      expect(first.until.isFirst, isTrue);
      expect(named.until, const RouteMatch.named('ns/home'));
      expect(navigator.pushed, ['/x', 'ns/y']);
    });

    test('popAndPush', () async {
      final navigator = FakeNavigator({'/receipt': 'ok'});
      final view = _screen(
        _doc({'do': 'popAndPush', 'route': '/receipt', 'result': true}),
      );
      expect(await _run(view, navigator), 'ok');
      expect((navigator.requests.single as PopAndPush).result, isTrue);
    });

    test('pop delivers the result and returns null', () async {
      final navigator = FakeNavigator();
      final view = _screen(
        _doc({
          'do': 'pop',
          'result': {'id': _expr('n')},
        }),
      );
      expect(await _run(view, navigator), isNull);
      expect(navigator.popped, [
        {'id': 3},
      ]);
      expect(navigator.requests.single.context, same(navigator.context));
    });

    test('pop without a result closes with null', () async {
      final navigator = FakeNavigator();
      final view = _screen(_doc({'do': 'pop'}));
      await _run(view, navigator);
      expect(navigator.popped, [null]);
    });

    test('maybePop returns whether it closed', () async {
      final navigator = FakeNavigator();
      final view = _screen(_doc({'do': 'maybePop', 'result': 1}));
      expect(await _run(view, navigator), isTrue);
      navigator.canPopValue = false;
      expect(await _run(view, navigator), isFalse);
      expect((navigator.requests.last as MaybePop).result, 1);
    });

    test('popUntil and canPop', () async {
      final navigator = FakeNavigator();
      final view = _screen({
        ..._doc({'do': 'pop'}),
        'actions': {
          'a': [
            {'do': 'popUntil', 'until': '/home'},
            {'do': 'canPop', 'as': 'can'},
            {'do': 'return', 'value': _expr('can')},
          ],
        },
      });
      expect(await _run(view, navigator), isTrue);
      expect(
        (navigator.requests.single as PopUntil).until,
        const RouteMatch.named('/home'),
      );
      navigator.canPopValue = false;
      expect(await _run(view, navigator), isFalse);
    });

    test('canPop without a navigator is an error', () async {
      final view = _screen(_doc({'do': 'canPop'}));
      await view.run('a');
      expect(view.read('failure.message'), contains('no navigator'));
    });

    test('the base navigator implements the rest with push and pop', () async {
      final base = _MinimalNavigator();
      await base.pushReplacement(const RouteTarget('/a'), result: 1);
      await base.popAndPush(const RouteTarget('/b'), result: 2);
      expect(await base.maybePop(3), isTrue);
      expect(base.calls, ['pop 1', 'push /a', 'pop 2', 'push /b', 'pop 3']);
      expect(
        () => base.popUntil(const RouteMatch.first()),
        throwsA(isA<ActionException>()),
      );
      expect(
        base.present(const Presentation('x', RouteTarget('/c'))),
        throwsA(isA<ActionException>()),
      );
    });

    test('RouteMatch', () {
      expect(RouteMatch.parse('first').isFirst, isTrue);
      expect(RouteMatch.parse('/a').name, '/a');
      expect(const RouteMatch.first().matches('/x', first: true), isTrue);
      expect(const RouteMatch.first().matches('/x', first: false), isFalse);
      expect(const RouteMatch.named('/x').matches('/x', first: false), isTrue);
      expect(const RouteMatch.named('/x').matches('/y', first: true), isFalse);
      expect('${const RouteMatch.first()}', 'first');
    });
  });

  group('showGeneralDialog', () {
    test('child becomes a NodeTarget with the caller scope', () async {
      final navigator = FakeNavigator({'generalDialog': 'yes'});
      final view = _screen(
        _doc({
          'do': 'showGeneralDialog',
          'child': {
            'type': 'text',
            'props': {'text': _expr('n')},
          },
          'barrierDismissible': true,
          'barrierLabel': 'Close',
        }),
        setup: (r) => r.use(coreFunctions),
      );
      expect(await _run(view, navigator), 'yes');
      final presentation = (navigator.requests.single as Present).presentation;
      expect(presentation.type, 'generalDialog');
      expect(presentation.options, {
        'barrierDismissible': true,
        'barrierLabel': 'Close',
      });
      final content = presentation.content as NodeTarget;
      expect(content.node.node.type, 'text');
      expect(navigator.pushed, ['generalDialog']);
    });

    test('screen and route also work as content', () async {
      final navigator = FakeNavigator();
      final view = _screen({
        ..._doc({'do': 'pop'}),
        'actions': {
          'a': [
            {
              'do': 'showGeneralDialog',
              'screen': 'ns/x',
              'params': {'a': 1},
            },
            {'do': 'showGeneralDialog', 'route': '/y', 'arguments': 2},
          ],
        },
      });
      await _run(view, navigator);
      final [screen, route] = [
        for (final request in navigator.requests.cast<Present>())
          request.presentation.content,
      ];
      expect((screen as ScreenTarget).params, {'a': 1});
      expect((route as RouteTarget).arguments, 2);
    });

    test('child together with screen is an error', () async {
      final navigator = FakeNavigator();
      final view = _screen(
        _doc({
          'do': 'showGeneralDialog',
          'child': {'type': 'box'},
          'screen': 'ns/x',
        }),
      );
      await _run(view, navigator);
      expect(view.read('failure.message'), contains('"child" (a node)'));
      expect(navigator.requests, isEmpty);
    });

    test('cancelling the sequence cancels the presentation', () {
      fakeAsync((async) {
        final back = Completer<Object?>();
        final navigator = FakeNavigator()
          ..answer('generalDialog', (_) => back.future);
        final view = _screen(
          _doc({'do': 'showGeneralDialog', 'route': '/x'}),
        );
        unawaited(_run(view, navigator));
        async.flushMicrotasks();
        final presentation =
            (navigator.requests.single as Present).presentation;
        expect(presentation.cancellation.isCancelled, isFalse);
        view.session.dispose();
        async.flushMicrotasks();
        expect(presentation.cancellation.isCancelled, isTrue);
      });
    });

    test('PresentHandler shows the show* of a design system', () async {
      final navigator = FakeNavigator({'sheet': 1});
      final view = _screen(
        _doc({
          'do': 'app.showSheet',
          'route': '/x',
          'isScrollControlled': true,
        }),
        setup: (r) =>
            r.handler(_ShowSheet.fromJson, const PresentHandler('sheet')),
      );
      expect(await _run(view, navigator), 1);
      expect((navigator.requests.single as Present).presentation.options, {
        'isScrollControlled': true,
      });
    });
  });

  group('NavigationMiddleware', () {
    test('a guard blocks: onError gets the guard type and the navigator '
        'sees nothing', () async {
      final navigator = FakeNavigator();
      final view = _screen(
        _doc({'do': 'push', 'route': '/admin'}),
        setup: (r) => r.navigationMiddleware(
          NavigationMiddleware.of((request, next) {
            if (request case Push(target: RouteTarget(name: '/admin'))) {
              throw ActionException('no permission', type: 'guard');
            }
            return next(request);
          }),
        ),
      );
      await _run(view, navigator);
      expect(view.read('failure.type'), 'guard');
      expect(navigator.requests, isEmpty);
    });

    test('rewrites the route and the screen', () async {
      final navigator = FakeNavigator({'/new': 'n', 'ns/v2': 'v2'});
      final view = _screen(
        {
          ..._doc({'do': 'push', 'route': '/old'}),
          'actions': {
            'a': [
              {'do': 'push', 'route': '/old', 'as': 'x'},
              {'do': 'push', 'screen': 'ns/v1', 'as': 'y'},
              {'do': 'return', 'value': _expr('[x, y]')},
            ],
          },
        },
        setup: (r) => r.navigationMiddleware(
          NavigationMiddleware.of(
            (request, next) => next(switch (request) {
              Push(target: RouteTarget(name: '/old')) => request.copyWith(
                target: const RouteTarget('/new'),
              ),
              Push(target: ScreenTarget(:final id)) when id.value == 'ns/v1' =>
                request.copyWith(target: ScreenTarget(ScreenId.parse('ns/v2'))),
              _ => request,
            }),
          ),
        ),
      );
      expect(await _run(view, navigator), ['n', 'v2']);
      expect(navigator.pushed, ['/new', 'ns/v2']);
    });

    test(
      'pop and Present also go through the pipeline, and the observer sees them',
      () async {
        final seen = <String>[];
        final observer = RecordingObserver();
        final navigator = FakeNavigator();
        final view = _screen(
          {
            ..._doc({'do': 'pop'}),
            'actions': {
              'a': [
                {'do': 'pop', 'result': 1},
                {'do': 'showGeneralDialog', 'route': '/x'},
              ],
            },
          },
          setup: (r) => r
            ..observer(observer)
            ..navigationMiddleware(
              NavigationMiddleware.of((request, next) {
                seen.add(request.action);
                return next(request);
              }),
            ),
        );
        await _run(view, navigator);
        expect(seen, ['pop', 'present generalDialog']);
        expect(observer.of<Navigated>().first.request, isA<Pop>());
        expect(observer.of<Navigated>().last.request, isA<Present>());
      },
    );

    test('the pipeline is built once per navigator', () {
      final snapshot = (TramaRegistry<void>()..use(sdkActions)).freeze();
      final navigator = FakeNavigator();
      expect(
        snapshot.navigation(navigator),
        same(snapshot.navigation(navigator)),
      );
      expect(
        snapshot.navigation(navigator),
        isNot(same(snapshot.navigation(FakeNavigator()))),
      );
    });
  });

  group('presenters in the registry', () {
    test('registers, rejects a repeat and accepts an override', () {
      final registry = TramaRegistry<void>()..presenter('sheet', 1);
      expect(() => registry.presenter('sheet', 2), throwsStateError);
      registry.presenter('sheet', 3, override: true);
      expect(registry.freeze().presenters, {'sheet': 3});
      expect(() => registry.presenter('', 1), throwsArgumentError);
    });
  });

  group('validation', () {
    List<(String, String)> issues(
      Map<String, Object?> step, {
      Map<String, Map<String, Prop>> screens = const {},
    }) => [
      for (final issue in tramaValidate(
        TramaDocument.parse({
          'sdui': 1,
          'state': {'n': 1, 'target': '/a'},
          'root': {
            'type': 'button',
            'on': {
              'tap': [step],
            },
          },
        }),
        legacyCatalog,
        screens: screens,
      ))
        (issue.code, issue.path),
    ];

    test('valid navigations', () {
      expect(issues({'do': 'push', 'screen': 'ns/a'}), isEmpty);
      expect(issues({'do': 'push', 'route': _expr('target')}), isEmpty);
      expect(issues({'do': 'pop', 'result': _expr('n')}), isEmpty);
      expect(issues({'do': 'popUntil', 'until': 'first'}), isEmpty);
      expect(
        issues({
          'do': 'showGeneralDialog',
          'child': {'type': 'box'},
          'barrierColor': '#80000000',
        }),
        isEmpty,
      );
    });

    test('screen, route and child are exclusive', () {
      expect(issues({'do': 'push'}), [('navigation-target', 'root.on.tap[0]')]);
      expect(issues({'do': 'push', 'screen': 'ns/a', 'route': '/a'}), [
        ('navigation-target', 'root.on.tap[0]'),
      ]);
      expect(
        issues({
          'do': 'push',
          'route': '/a',
          'params': {'x': 1},
        }),
        [('navigation-target', 'root.on.tap[0].params')],
      );
      expect(issues({'do': 'push', 'screen': 'ns/a', 'arguments': 1}), [
        ('navigation-target', 'root.on.tap[0].arguments'),
      ]);
      expect(
        issues({
          'do': 'showGeneralDialog',
          'child': {'type': 'box'},
          'route': '/a',
        }),
        [('navigation-target', 'root.on.tap[0]')],
      );
    });

    test('child exists only in dialogs', () {
      expect(
        issues({
          'do': 'push',
          'child': {'type': 'box'},
        }),
        containsAll([
          ('navigation-target', 'root.on.tap[0]'),
          ('unknown-arg', 'root.on.tap[0].child'),
        ]),
      );
    });

    test('screen must be a valid id', () {
      expect(issues({'do': 'push', 'screen': 'Home'}), [
        ('invalid-screen', 'root.on.tap[0].screen'),
      ]);
    });

    test('until is required and not empty', () {
      expect(issues({'do': 'popUntil'}), [('missing-arg', 'root.on.tap[0]')]);
      expect(issues({'do': 'popUntil', 'until': ''}), [
        ('route-match', 'root.on.tap[0].until'),
      ]);
    });

    test('params are checked against the target screen when it is known', () {
      final screens = {
        'ns/detail': {
          'id': const Prop(PropType.integer, required: true),
          'tab': const Prop(PropType.string),
        },
      };
      expect(
        issues({
          'do': 'push',
          'screen': 'ns/detail',
          'params': {'id': _expr('n')},
        }, screens: screens),
        isEmpty,
      );
      expect(
        issues({
          'do': 'showGeneralDialog',
          'screen': 'ns/detail',
          'params': {'tab': 2, 'extra': true},
        }, screens: screens),
        unorderedEquals([
          ('screen-param-type', 'root.on.tap[0].params.tab'),
          ('screen-unknown-param', 'root.on.tap[0].params.extra'),
          ('screen-missing-param', 'root.on.tap[0].params'),
        ]),
      );
      expect(
        issues({'do': 'push', 'screen': 'ns/other'}, screens: screens),
        isEmpty,
      );
    });

    test('Manifest.screenParams feeds the check', () {
      final manifest = Manifest(
        namespace: 'ns',
        package: 'p',
        screens: [
          ManifestEntry(
            id: 'ns/detail',
            source: 'lib/detail.dart',
            candidates: const [],
            params: {'id': const Prop(PropType.integer, required: true)},
          ),
        ],
      );
      expect(
        issues({
          'do': 'pushReplacement',
          'screen': 'ns/detail',
        }, screens: manifest.screenParams),
        [('screen-missing-param', 'root.on.tap[0].params')],
      );
    });

    test(
      'requires counts the components, actions and functions of the child',
      () {
        final document = TramaDocument.parse({
          'sdui': 1,
          'root': {
            'type': 'button',
            'on': {
              'tap': [
                {
                  'do': 'showGeneralDialog',
                  'child': {
                    'type': 'text',
                    'props': {'text': _expr('upper("a")')},
                    'on': {
                      'tap': [
                        {'do': 'pop', 'result': true},
                      ],
                    },
                  },
                },
              ],
            },
          },
        });
        final requires = requirementsOf(document, legacyCatalog);
        expect(requires.components.keys, containsAll(['button', 'text']));
        expect(
          requires.actions.keys,
          containsAll(['showGeneralDialog', 'pop']),
        );
        expect(requires.functions.keys, contains('upper'));
      },
    );
  });

  group('exit guard', () {
    TestScreen guarded(Map<String, Object?> extra) => _screen({
      'state': {'dirty': false, 'asks': 0},
      ...extra,
    });

    test(
      'without canPop or popRequest, the screen does not guard the exit',
      () async {
        final view = guarded({});
        expect(view.session.document.guardsPop, isFalse);
        expect(view.session.canPop(), isNull);
        expect(await view.session.requestPop(), isFalse);
      },
    );

    test('canPop as a constant and as a reactive expression', () {
      expect(guarded({'canPop': false}).session.canPop(), isFalse);
      expect(guarded({'canPop': true}).session.canPop(), isTrue);
      final view = guarded({'canPop': _expr('!dirty')});
      final tracker = Tracker();
      expect(view.session.canPop(tracker: tracker), isTrue);
      tracker.close();
      var changed = 0;
      view.session.subscribe(tracker.deps, () => changed++);
      view.session.write('dirty', true);
      expect(changed, 1);
      expect(view.session.canPop(), isFalse);
    });

    test('popRequest only: canPop is false', () {
      final view = guarded({
        'on': {
          'popRequest': [
            {'do': 'return', 'value': true},
          ],
        },
      });
      expect(view.session.canPop(), isFalse);
    });

    test(
      'popRequest with return true closes; false or nothing keeps it open',
      () async {
        Future<bool> ask(List<Object?> steps) => guarded({
          'on': {'popRequest': steps},
        }).session.requestPop();
        expect(
          await ask([
            {'do': 'return', 'value': true},
          ]),
          isTrue,
        );
        expect(
          await ask([
            {'do': 'return', 'value': false},
          ]),
          isFalse,
        );
        expect(
          await ask([
            {'do': 'set', 'path': 'asks', 'value': 1},
          ]),
          isFalse,
        );
        expect(
          await ask([
            {
              'do': 'if',
              'when': 'asks > 0',
              'then': [
                {'do': 'return', 'value': true},
              ],
            },
          ]),
          isFalse,
        );
      },
    );

    test('popRequest can ask the user through push', () async {
      final navigator = FakeNavigator({'ns/confirm': true});
      final view = guarded({
        'on': {
          'popRequest': [
            {'do': 'push', 'screen': 'ns/confirm', 'as': 'ok'},
            {'do': 'return', 'value': _expr('ok')},
          ],
        },
      });
      expect(await view.session.requestPop(context: navigator.context), isTrue);
      navigator.results['ns/confirm'] = false;
      expect(
        await view.session.requestPop(context: navigator.context),
        isFalse,
      );
    });

    test('a request in progress makes the second one false', () async {
      final back = Completer<Object?>();
      final navigator = FakeNavigator()
        ..answer('ns/confirm', (_) => back.future);
      final view = guarded({
        'on': {
          'popRequest': [
            {'do': 'push', 'screen': 'ns/confirm', 'as': 'ok'},
            {'do': 'return', 'value': _expr('ok')},
          ],
        },
      });
      final first = view.session.requestPop(context: navigator.context);
      expect(
        await view.session.requestPop(context: navigator.context),
        isFalse,
      );
      back.complete(true);
      expect(await first, isTrue);
      expect(navigator.pushed, ['ns/confirm']);
    });

    test('popRequest is not valid in dispatch', () {
      final view = guarded({
        'on': {
          'popRequest': [
            {'do': 'return', 'value': true},
          ],
        },
      });
      expect(() => view.session.dispatch('popRequest'), throwsArgumentError);
    });

    test('codec and validation of the new keys', () {
      expect(
        () => TramaDocument.parse({
          'sdui': 1,
          'canPop': 'yes',
          'root': {'type': 'box'},
        }),
        throwsA(
          isA<TramaFormatException>().having((e) => e.path, 'path', 'canPop'),
        ),
      );
      final document = TramaDocument.parse({
        'sdui': 1,
        'state': {'dirty': false},
        'canPop': _expr('!dirty && !other'),
        'on': {
          'popRequest': [
            {'do': 'return', 'value': true},
          ],
        },
        'root': {'type': 'box'},
      });
      expect(document.guardsPop, isTrue);
      expect(
        [
          for (final issue in tramaValidate(document, legacyCatalog))
            (issue.code, issue.path),
        ],
        [('unknown-identifier', 'canPop')],
      );
    });
  });
}

final class _MinimalNavigator extends TramaNavigator {
  final List<String> calls = [];

  @override
  Future<Object?> push(
    NavigationTarget target, {
    ActionContext context = ActionContext.none,
  }) async {
    calls.add('push ${target.name}');
    return null;
  }

  @override
  void pop([Object? result, ActionContext context = ActionContext.none]) =>
      calls.add('pop $result');
}

/// The `show*` action of a design system: the content of the sheet and an
/// option of its own.
final class _ShowSheet extends TramaAction {
  _ShowSheet({this.routeName, this.isScrollControlled});

  factory _ShowSheet.fromJson(ArgsReader r) => _ShowSheet(
    routeName: r.config.string('route'),
    isScrollControlled: r.config.boolean('isScrollControlled'),
  );

  final String? routeName;
  final bool? isScrollControlled;

  @override
  String get name => 'app.showSheet';

  @override
  void encode(ArgsWriter w) => w
    ..config('route', routeName)
    ..config('isScrollControlled', isScrollControlled);
}
