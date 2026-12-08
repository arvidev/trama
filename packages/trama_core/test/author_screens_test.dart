import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama_core/trama.dart';
import 'package:trama_core/widgets.dart' show Screen;

import 'fixtures/author/catalog.dart';
import 'fixtures/author/counter.dart' as counter;
import 'fixtures/author/harness.dart';
import 'fixtures/author/home.dart' as home;
import 'fixtures/author/offers.dart' as offers;
import 'fixtures/author/tasks.dart' as tasks;

final _update = Platform.environment['TRAMA_UPDATE_GOLDENS'] == '1';

void _golden(String name, Screen screen) {
  final file = File('test/fixtures/author/golden/$name.json');
  final text =
      '${const JsonEncoder.withIndent('  ').convert(screen.toJson())}\n';
  if (_update) {
    file.writeAsStringSync(text);
    return;
  }
  expect(
    file.existsSync(),
    isTrue,
    reason: 'golden missing; run with TRAMA_UPDATE_GOLDENS=1 to record it',
  );
  expect(
    text,
    file.readAsStringSync(),
    reason: 'generated JSON changed; check the diff and rerecord with TRAMA_UPDATE_GOLDENS=1',
  );
}

void main() {
  final screens = {
    'home': home.HomeScreen(),
    'counter': counter.CounterScreen(),
    'tasks': tasks.TasksScreen(),
    'offers': offers.OffersScreen(),
  };

  group('the four screens of the example', () {
    screens.forEach((name, screen) {
      test('$name: parse, validation, golden and determinism', () {
        final json = screen.toJson();
        expect(jsonEncode(screen.toJson()), jsonEncode(json));
        final document = TramaDocument.parse(
          jsonDecode(jsonEncode(json)) as Object,
        );
        expect(tramaValidate(document, catalog), isEmpty);
        _golden(name, screen);
      });
    });

    test('screen ids', () {
      expect(
        [for (final s in screens.values) s.id],
        [
          'example/home',
          'example/counter',
          'example/tasks',
          'offers/featured',
        ],
      );
    });
  });

  group('behavior in the TramaRuntime', () {
    test('counter adds, does not go negative and shows the notice', () async {
      final harness = Harness.of(counter.CounterScreen());
      expect(harness.text('label'), '0 clicks');
      expect(harness.text('value'), r'Value: R$ 0,00');
      expect(harness.prop(harness.byId('minus'), 'enabled'), isFalse);

      await harness.fire(harness.byId('minus'), 'tap');
      expect(harness.read('counter'), 0);

      await harness.fire(harness.byId('plus'), 'tap');
      expect(harness.text('label'), '1 click');
      expect(harness.text('value'), r'Value: R$ 1,50');
      expect(harness.has('notice'), isFalse);

      await harness.fire(harness.byId('plus'), 'tap');
      await harness.fire(harness.byId('plus'), 'tap');
      expect(harness.text('label'), '3 clicks');
      expect(harness.has('notice'), isTrue);

      await harness.fire(harness.byId('minus'), 'tap');
      expect(harness.read('counter'), 2);
      expect(harness.has('notice'), isFalse);
      expect(harness.errors, isEmpty);
    });

    test('tasks adds, does not add an empty one, checks and removes', () async {
      final harness = Harness.of(tasks.TasksScreen());
      expect(harness.text('summary'), '2 pending');

      await harness.fire(harness.byId('add'), 'tap');
      expect(harness.toasts, ['Enter a title']);
      expect((harness.read('tasks')! as List).length, 3);

      harness.write(harness.byId('draft'), '  Write tests ');
      await harness.fire(harness.byId('draft'), 'submit');
      final list = harness.read('tasks')! as List;
      expect(list.length, 4);
      expect(list.last, {
        'id': 4,
        'title': 'Write tests',
        'done': false,
      });
      expect(harness.read('draft'), '');
      expect(harness.read('nextId'), 5);
      expect(harness.text('summary'), '3 pending');

      final boxes = harness.all((node) => node.type == 'checkbox');
      expect(boxes, hasLength(4));
      harness.write(boxes[1], true);
      expect(harness.read('tasks[1].done'), isTrue);
      expect(harness.text('summary'), '2 pending');

      final bins = harness.all((node) => node.type == 'gestureDetector');
      await harness.fire(bins[2], 'tap');
      expect(
        [for (final t in harness.read('tasks')! as List) (t as Map)['id']],
        [1, 2, 4],
      );

      for (final box in harness.all((node) => node.type == 'checkbox')) {
        harness.write(box, true);
      }
      expect(harness.text('summary'), 'All done');
      for (var i = 0; i < 3; i++) {
        await harness.fire(
          harness.all((node) => node.type == 'gestureDetector').first,
          'tap',
        );
      }
      expect(harness.text('summary'), 'No tasks');
      expect(harness.errors, isEmpty);
    });

    test('offers toggles and recalculates the summary', () {
      final harness = Harness.of(offers.OffersScreen());
      expect(harness.text('summary'), '1 of 2 active');
      final boxes = harness.all((node) => node.type == 'container');
      expect(
        [
          for (final c in boxes)
            (harness.prop(c, 'decoration')! as Map)['color'] ??
                harness.prop(c, 'color'),
        ],
        ['#F5F5F5', '#E8F5E9'],
      );
      final switches = harness.all((node) => node.type == 'switch');
      harness.write(switches[0], true);
      expect(harness.read('offers[0].active'), isTrue);
      expect(harness.text('summary'), '2 of 2 active');
      harness.write(switches[1], false);
      harness.write(switches[0], false);
      expect(harness.text('summary'), '0 of 2 active');
      expect(harness.errors, isEmpty);
    });

    test('home greets from the env and navigates through the card', () async {
      final anonymous = Harness.of(home.HomeScreen());
      expect(anonymous.text('greeting'), 'Hello, visitor');
      final harness = Harness.of(
        home.HomeScreen(),
        env: {
          'user': {'name': 'Ana'},
        },
      );
      expect(harness.text('greeting'), 'Hello, Ana');
      final cards = harness.all((node) => node.type == 'example.card');
      expect(
        [for (final c in cards) harness.prop(c, 'title')],
        ['Counter', 'Tasks'],
      );
      await harness.fire(cards[1], 'tap');
      expect(harness.navigations, ['example/tasks']);
      expect(harness.prop(harness.byId('offers'), 'source'), 'offers/featured');
      expect(harness.errors, isEmpty);
    });
  });
}
