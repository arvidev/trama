// The components and actions of group (h): surfaces, dialogs, progress and
// the Material actions. The contract derived from each `fromJson` is the one
// the generated specs had (test/support/surfaces_specs.json, written from
// them before they were removed), and `encode` writes the JSON the generated
// classes wrote, in the same order.

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama/trama.dart'
    show
        ActionSpec,
        ComponentSpec,
        MaterialActionSpecs,
        Prop,
        basicCatalog,
        decodeAction,
        materialActionSpecs,
        nodeArgumentOf;
import 'package:trama/widgets.dart';

import 'support/inline_screen.dart';

final progress = state<double>('progress', 0.5);
final open = state<bool>('open', false);
final count = state<int>('count', 1);

Map<String, Object?> _root(Widget widget) =>
    InlineScreen(id: 'test/surfaces', build: () => widget).toJson()['root']!
        as Map<String, Object?>;

/// The steps of the event `pressed` of a button whose action is [action].
List<Object?> _steps(Action action) =>
    (_root(TextButton(onPressed: action, child: const Text('x')))['on']!
            as Map)['pressed']!
        as List<Object?>;

Map<String, Object?> _props(Map<String, Prop> props) => {
  for (final MapEntry(:key, :value) in props.entries) key: value.toJson(),
};

Map<String, Object?> _component(ComponentSpec s) => {
  'name': s.name,
  'props': _props(s.props),
  'variants': {
    for (final MapEntry(:key, :value) in s.variants.entries) key: _props(value),
  },
  'events': s.events.toList(),
  'answers': s.answers.toList(),
  'slots': s.slots.toList(),
  'listSlots': s.listSlots.toList(),
  'locals': {
    for (final MapEntry(:key, :value) in s.locals.entries) key: value.toList(),
  },
  'children': s.children.name,
  'childTypes': s.childTypes?.toList(),
  'parent': s.parent?.toList(),
  'ancestor': s.ancestor?.toList(),
  'methods': {
    for (final MapEntry(:key, :value) in s.methods.entries)
      key: _props(value.args),
  },
  'bind': s.bind?.toJson(),
  'sensitive': s.sensitive,
  'version': s.version,
};

Map<String, Object?> _action(ActionSpec s) => {
  'name': s.name,
  'args': _props(s.args),
  'locals': {
    for (final MapEntry(:key, :value) in s.locals.entries) key: value.toList(),
  },
  'version': s.version,
  'sensitive': s.sensitive,
  'timeout': s.timeout?.inMilliseconds,
};

/// [json] encoded, so the order of the keys counts.
String _ordered(Object? json) => jsonEncode(json);

void main() {
  final fixture = jsonDecode(
    File('test/support/surfaces_specs.json').readAsStringSync(),
  ) as Map<String, Object?>;

  group('derived contracts', () {
    final components = fixture['components']! as Map<String, Object?>;
    for (final MapEntry(:key, :value) in components.entries) {
      test(
        '$key has the props, variants, events and slots of the old spec',
        () {
          final spec = basicCatalog.components[key]!;
          expect(_ordered(_component(spec)), _ordered(value));
        },
      );
    }

    final actions = fixture['actions']! as Map<String, Object?>;
    for (final MapEntry(:key, :value) in actions.entries) {
      test('$key has the arguments and locals of the old spec', () {
        final spec = basicCatalog.actions[key]!;
        expect(_ordered(_action(spec)), _ordered(value));
      });
    }

    test('the specs come from the decoders, the same instance everywhere', () {
      expect(
        basicCatalog.components['card'],
        same(specOf(Card.fromJson)),
      );
      expect(
        basicCatalog.components['snackBar'],
        same(specOf(SnackBar.fromJson)),
      );
      expect(
        MaterialActionSpecs.showDialog,
        same(actionSpecOf(ShowDialog.fromJson)),
      );
      expect(
        basicCatalog.actions['showTimePicker'],
        same(MaterialActionSpecs.showTimePicker),
      );
      expect(materialActionSpecs.map((spec) => spec.name), [
        'showDialog',
        'showAdaptiveDialog',
        'showModalBottomSheet',
        'showSnackBar',
        'hideCurrentSnackBar',
        'removeCurrentSnackBar',
        'clearSnackBars',
        'showDatePicker',
        'showDateRangePicker',
        'showTimePicker',
      ]);
    });
  });

  group('encode writes the JSON of the generated classes', () {
    test('Card with a variant, values and a child', () {
      expect(
        _ordered(
          _root(
            const Card.outlined(
              color: Color(0xFFFFF3E0),
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: .circular(8)),
              margin: .all(12),
              clipBehavior: Clip.antiAlias,
              semanticContainer: false,
              child: Text('A'),
            ),
          ),
        ),
        _ordered({
          'type': 'card',
          'variant': 'outlined',
          'color': '#FFF3E0',
          'elevation': 3,
          'shape': {'type': 'roundedRectangle', 'borderRadius': 8},
          'margin': 12,
          'clipBehavior': 'antiAlias',
          'semanticContainer': false,
          'children': [
            {'type': 'text', 'data': 'A'},
          ],
        }),
      );
      expect(_root(const Card.filled())['variant'], 'filled');
      expect(_root(const Card()).containsKey('variant'), isFalse);
    });

    test('Divider and VerticalDivider', () {
      expect(
        _ordered(
          _root(
            const Divider(
              height: 9,
              thickness: 2,
              indent: 4,
              endIndent: 6,
              color: Color(0xFFFF0000),
              radius: const .circular(2),
            ),
          ),
        ),
        _ordered({
          'type': 'divider',
          'height': 9,
          'thickness': 2,
          'indent': 4,
          'endIndent': 6,
          'color': '#FF0000',
          'radius': 2,
        }),
      );
      expect(
        _ordered(_root(const VerticalDivider(width: 1, thickness: 3))),
        _ordered({'type': 'verticalDivider', 'width': 1, 'thickness': 3}),
      );
    });

    test('ExpansionTile with bind, an event, slots and children', () {
      expect(
        _ordered(
          _root(
            ExpansionTile(
              key: const Key('faq'),
              bind: open,
              leading: const Text('L'),
              title: const Text('How to pay?'),
              tilePadding: const .all(8),
              expandedCrossAxisAlignment: .start,
              controlAffinity: ListTileControlAffinity.leading,
              visualDensity: .compact,
              expansionAnimationStyle: const AnimationStyle(
                duration: Duration.zero,
                reverseDuration: Duration.zero,
              ),
              onExpansionChanged: Do.set(count, count + const .literal(1)),
              children: const [Text('With a card.')],
            ),
          ),
        ),
        _ordered({
          'type': 'expansionTile',
          'id': 'faq',
          'bind': 'open',
          'tilePadding': 8,
          'expandedCrossAxisAlignment': 'start',
          'controlAffinity': 'leading',
          'visualDensity': 'compact',
          'expansionAnimationStyle': {'duration': 0, 'reverseDuration': 0},
          'on': {
            'expansionChanged': [
              {
                'do': 'set',
                'path': 'count',
                'value': {r'$': 'count + 1'},
              },
            ],
          },
          'slots': {
            'leading': {'type': 'text', 'data': 'L'},
            'title': {'type': 'text', 'data': 'How to pay?'},
          },
          'children': [
            {'type': 'text', 'data': 'With a card.'},
          ],
        }),
      );
    });

    test('ListTile with events, slots and enums', () {
      expect(
        _ordered(
          _root(
            ListTile(
              title: Text('Order $count'),
              trailing: const Text('>'),
              dense: true,
              style: const .literal(ListTileStyle.drawer),
              selected: open,
              titleAlignment: ListTileTitleAlignment.top,
              onTap: Do.set(open, const .literal(true)),
              onLongPress: Do.set(open, const .literal(false)),
            ),
          ),
        ),
        _ordered({
          'type': 'listTile',
          'dense': true,
          'style': 'drawer',
          'selected': {r'$': 'open'},
          'titleAlignment': 'top',
          'on': {
            'tap': [
              {'do': 'set', 'path': 'open', 'value': true},
            ],
            'longPress': [
              {'do': 'set', 'path': 'open', 'value': false},
            ],
          },
          'slots': {
            'title': {
              'type': 'text',
              'data': {r'$': r"'Order ${count}'"},
            },
            'trailing': {'type': 'text', 'data': '>'},
          },
        }),
      );
    });

    test('Dialog, Dialog.fullscreen, SimpleDialog and SimpleDialogOption', () {
      expect(
        _ordered(
          _root(
            const Dialog(
              backgroundColor: Color(0xFF000000),
              elevation: 4,
              insetAnimationDuration: Duration(milliseconds: 250),
              insetAnimationCurve: Curves.easeIn,
              semanticsRole: SemanticsRole.alertDialog,
              child: Text('D'),
            ),
          ),
        ),
        _ordered({
          'type': 'dialog',
          'backgroundColor': '#000000',
          'elevation': 4,
          'insetAnimationDuration': 250,
          'insetAnimationCurve': 'easeIn',
          'semanticsRole': 'alertDialog',
          'children': [
            {'type': 'text', 'data': 'D'},
          ],
        }),
      );
      expect(
        _ordered(_root(const Dialog.fullscreen(child: Text('F')))),
        _ordered({
          'type': 'dialog',
          'variant': 'fullscreen',
          'children': [
            {'type': 'text', 'data': 'F'},
          ],
        }),
      );
      expect(
        _ordered(
          _root(
            SimpleDialog(
              title: const Text('Size'),
              semanticLabel: 'size',
              children: [
                SimpleDialogOption(
                  onPressed: Do.pop(const .literal('M')),
                  padding: const .all(4),
                  child: const Text('M'),
                ),
              ],
            ),
          ),
        ),
        _ordered({
          'type': 'simpleDialog',
          'semanticLabel': 'size',
          'slots': {
            'title': {'type': 'text', 'data': 'Size'},
          },
          'children': [
            {
              'type': 'simpleDialogOption',
              'padding': 4,
              'on': {
                'pressed': [
                  {'do': 'pop', 'result': 'M'},
                ],
              },
              'children': [
                {'type': 'text', 'data': 'M'},
              ],
            },
          ],
        }),
      );
    });

    test('SnackBar with its SnackBarAction', () {
      expect(
        _ordered(
          _root(
            SnackBar(
              content: const Text('Saved'),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
              showCloseIcon: true,
              onVisible: Do.set(open, const .literal(true)),
              action: SnackBarAction(
                label: 'Undo $count',
                textColor: const Color(0xFFFFFFFF),
                onPressed: Do.set(count, const .literal(0)),
              ),
            ),
          ),
        ),
        _ordered({
          'type': 'snackBar',
          'behavior': 'floating',
          'showCloseIcon': true,
          'duration': 2000,
          'on': {
            'visible': [
              {'do': 'set', 'path': 'open', 'value': true},
            ],
          },
          'slots': {
            'content': {'type': 'text', 'data': 'Saved'},
            'action': {
              'type': 'snackBarAction',
              'textColor': '#FFFFFF',
              'label': {r'$': r"'Undo ${count}'"},
              'on': {
                'pressed': [
                  {'do': 'set', 'path': 'count', 'value': 0},
                ],
              },
            },
          },
        }),
      );
    });

    test('the progress indicators, with the variant adaptive', () {
      expect(
        _ordered(
          _root(
            CircularProgressIndicator(
              value: progress,
              color: const Color(0xFF00FF00),
              strokeWidth: 3,
              strokeCap: StrokeCap.round,
              semanticsLabel: 'Loading',
            ),
          ),
        ),
        _ordered({
          'type': 'circularProgressIndicator',
          'value': {r'$': 'progress'},
          'color': '#00FF00',
          'strokeWidth': 3,
          'semanticsLabel': 'Loading',
          'strokeCap': 'round',
        }),
      );
      expect(
        _ordered(
          _root(
            const CircularProgressIndicator.adaptive(
              strokeCap: StrokeCap.butt,
              strokeAlign: 1,
            ),
          ),
        ),
        _ordered({
          'type': 'circularProgressIndicator',
          'variant': 'adaptive',
          'strokeAlign': 1,
          'strokeCap': 'butt',
        }),
      );
      expect(
        _ordered(
          _root(
            LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              borderRadius: const .circular(3),
              trackGap: 2,
            ),
          ),
        ),
        _ordered({
          'type': 'linearProgressIndicator',
          'value': {r'$': 'progress'},
          'minHeight': 6,
          'borderRadius': 3,
          'trackGap': 2,
        }),
      );
    });
  });

  group('the Material actions as classes', () {
    test('Do.showDialog writes the step of ShowDialog, into: last', () {
      final ok = local<bool?>('ok');
      expect(
        _ordered(
          _steps(
            Do.showDialog(
              child: const AlertDialog(title: Text('Delete?')),
              barrierDismissible: false,
              barrierColor: const Color(0x80000000),
              into: ok,
            ),
          ),
        ),
        _ordered([
          {
            'do': 'showDialog',
            'child': {
              'type': 'alertDialog',
              'slots': {
                'title': {'type': 'text', 'data': 'Delete?'},
              },
            },
            'barrierDismissible': false,
            'barrierColor': '#80000000',
            'as': 'ok',
          },
        ]),
      );
      expect(
        _ordered(
          _steps(
            ShowDialog(child: const Text('a'), useSafeArea: false).into(ok),
          ),
        ),
        _ordered([
          {
            'do': 'showDialog',
            'child': {'type': 'text', 'data': 'a'},
            'useSafeArea': false,
            'as': 'ok',
          },
        ]),
      );
    });

    test('a Screen as the content: its id, with its parameters checked', () {
      final id = param<String>('id');
      final detail = InlineScreen(
        id: 'shop/detail',
        params: [id],
        build: () => const Text('x'),
      );
      expect(
        _ordered(
          _steps(
            Do.showModalBottomSheet(
              screen: detail,
              params: {'id': count},
              isScrollControlled: true,
            ),
          ),
        ),
        _ordered([
          {
            'do': 'showModalBottomSheet',
            'screen': 'shop/detail',
            'params': {
              'id': {r'$': 'count'},
            },
            'isScrollControlled': true,
          },
        ]),
      );
      expect(
        () => _steps(
          Do.showModalBottomSheet(
            screen: detail,
            params: {'other': const .literal(1)},
          ),
        ),
        throwsA(
          isA<AuthorException>().having(
            (e) => e.message,
            'message',
            contains('does not declare the parameter "other"'),
          ),
        ),
      );
      expect(
        () => _steps(
          Do.showAdaptiveDialog(screenId: const .literal('not an id')),
        ),
        throwsA(isA<AuthorException>()),
      );
      expect(
        () => _steps(
          Do.showDialog(
            child: const Text('a'),
            routeName: const .literal('/profile'),
          ),
        ),
        throwsA(isA<AuthorException>()),
      );
    });

    test('ShowSnackBar: a SnackBar, or the shortcut content and action', () {
      final why = local<String?>('why');
      expect(
        _ordered(_steps(ShowSnackBar(content: 'Saved', action: 'Undo'))),
        _ordered([
          {'do': 'showSnackBar', 'content': 'Saved', 'action': 'Undo'},
        ]),
      );
      expect(
        _ordered(
          _steps(
            Do.showSnackBar(
              const SnackBar(content: Text('Done')),
              snackBarAnimationStyle: const AnimationStyle(
                duration: Duration.zero,
                reverseDuration: Duration.zero,
              ),
              into: why,
            ),
          ),
        ),
        _ordered([
          {
            'do': 'showSnackBar',
            'child': {
              'type': 'snackBar',
              'slots': {
                'content': {'type': 'text', 'data': 'Done'},
              },
            },
            'snackBarAnimationStyle': {'duration': 0, 'reverseDuration': 0},
            'as': 'why',
          },
        ]),
      );
      expect(
        () => _steps(ShowSnackBar()),
        throwsA(isA<AuthorException>()),
      );
      expect(
        () => _steps(
          ShowSnackBar(
            child: const SnackBar(content: Text('a')),
            action: 'Undo',
          ),
        ),
        throwsA(isA<AuthorException>()),
      );
    });

    test('the messenger actions have no arguments', () {
      expect(
        _ordered(
          _steps(
            Do.all([
              Do.hideCurrentSnackBar(),
              RemoveCurrentSnackBar(),
              ClearSnackBars(),
            ]),
          ),
        ),
        _ordered([
          {'do': 'hideCurrentSnackBar'},
          {'do': 'removeCurrentSnackBar'},
          {'do': 'clearSnackBars'},
        ]),
      );
    });

    test('the pickers: lambdas over the locals, literals checked', () {
      final day = local<String?>('day');
      expect(
        _ordered(
          _steps(
            Do.showDateRangePicker(
              firstDate: const .literal('2026-01-01'),
              lastDate: const .literal('2026-12-31'),
              selectableDayPredicate: (day, start, end) => day.neq(start),
              into: day,
            ),
          ),
        ),
        _ordered([
          {
            'do': 'showDateRangePicker',
            'firstDate': '2026-01-01',
            'lastDate': '2026-12-31',
            'selectableDayPredicate': {r'$': 'day != selectedStartDay'},
            'as': 'day',
          },
        ]),
      );
      expect(
        () => _steps(ShowTimePicker(initialTime: const .literal('8h'))),
        throwsA(
          isA<AuthorException>().having(
            (e) => e.message,
            'message',
            contains('argument "initialTime" of action "showTimePicker"'),
          ),
        ),
      );
      expect(
        () => _steps(
          ShowDatePicker(
            firstDate: const .literal('2026-01-01'),
            lastDate: const .literal('2026-12-31'),
            initialEntryMode: 'sideways',
          ),
        ),
        throwsA(isA<AuthorException>()),
      );
    });

    test('fromJson reads the evaluated arguments of a step, typed', () {
      final picker = decodeAction(ShowDatePicker.fromJson, {
        'firstDate': '2026-01-01',
        'lastDate': '2026-12-31',
        'helpText': 'When?',
        'barrierDismissible': false,
      });
      expect(picker.name, 'showDatePicker');
      expect(picker.firstDate.value, '2026-01-01');
      expect(picker.lastDate.value, '2026-12-31');
      expect(picker.helpText, 'When?');
      expect(picker.barrierDismissible, isFalse);
      expect(picker.initialDate, isNull);
      expect(picker.selectableDayPredicate, isNull);

      final snack = decodeAction(ShowSnackBar.fromJson, {
        'content': 'Saved',
        'action': 'Undo',
      });
      expect(snack.content, 'Saved');
      expect(snack.action, 'Undo');
      expect(nodeArgumentOf(snack.child), isNull);

      final time = decodeAction(ShowTimePicker.fromJson, {
        'initialTime': '08:30',
        'orientation': 'landscape',
      });
      expect(time.initialTime.value, '08:30');
      expect(time.orientation, 'landscape');
    });
  });
}
