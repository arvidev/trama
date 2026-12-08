// Group (f), form fields and selection, as node classes: what they write,
// the contract derived from their fromJson and what fromJson reads back.

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama/export.dart' show describeCatalog;
import 'package:trama/trama.dart'
    show Severity, TramaCatalog, TramaDocument, basicCatalog, tramaValidate;
import 'package:trama/widgets.dart';
import 'package:trama_core/renderer.dart' as rt;

import 'support/form_widgets.dart';
import 'support/inline_screen.dart';

Map<String, Object?> _fixture(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync())
        as Map<String, Object?>;

/// The JSON a decoded value class holds, when it is a constant.
Object? _jsonOf(Object? value) => switch (rt.compiledPropOf(value)?.value) {
  rt.TramaConstant(:final value) => value,
  _ => null,
};

Map<String, Object?> _root(Widget Function() build) =>
    InlineScreen(id: 'test/forms', build: build).toJson()['root']!
        as Map<String, Object?>;

/// The decoders of the group by the type they read.
final _decoders = {
  for (final decode in formNodes) specOf(decode).name: decode,
};

/// The node of [type] in [json]: the root, or its first child (the radios
/// are written inside a `radioGroup`).
Map<String, Object?> _nodeOf(Map<String, Object?> json, String type) {
  if (json['type'] == type) return json;
  final children = json['children']! as List<Object?>;
  return children.first! as Map<String, Object?>;
}

T _decode<T extends TramaWidget>(String name, String type) {
  final json = _nodeOf(_root(formWidgets[name]!), type);
  return rt.decodeNode(
    _decoders[type]!,
    rt.DocumentCodec.node(json, 'root'),
  ) as T;
}

void main() {
  group('encode', () {
    final expected = _fixture('forms_encode.json');

    test('every case has a fixture written by the generated classes', () {
      expect(formWidgets.keys.toSet(), expected.keys.toSet());
    });

    for (final MapEntry(:key, :value) in formWidgets.entries) {
      test('$key writes the JSON the generated class wrote', () {
        expect(_root(value), expected[key]);
      });
    }

    test('what each case writes passes the validation', () {
      for (final MapEntry(:key, :value) in formWidgets.entries) {
        final screen = InlineScreen(id: 'test/forms', build: value).toJson();
        final issues = [
          for (final issue in tramaValidate(
            TramaDocument.parse(screen),
            basicCatalog,
          ))
            if (issue.severity == Severity.error) issue,
        ];
        expect(issues, isEmpty, reason: '$key: $issues');
      }
    });

    test('a dropdown without selectedItemBuilder writes no selectedItems', () {
      final json = _root(
        () => const DropdownButton(
          items: [DropdownMenuItem(value: .literal(1), child: Text('one'))],
        ),
      );
      final slots = json['slots']! as Map<String, Object?>;
      expect(slots.keys, ['items']);
    });

    test('errorBuilder and InputDecoration(error: ...) are refused', () {
      expect(
        () => _root(
          () => DropdownButtonFormField(
            decoration: const InputDecoration(error: Text('e')),
            errorBuilder: (context, errorText) => Text('$errorText'),
          ),
        ),
        throwsA(isA<AuthorException>()),
      );
    });
  });

  group('derived spec', () {
    test('every node of the group is in the basic catalog', () {
      for (final decode in formNodes) {
        final spec = specOf(decode);
        expect(basicCatalog.components[spec.name], same(spec));
      }
    });

    test('the specs are those the generator wrote', () {
      final expected = _fixture('forms_describe.json');
      final described =
          describeCatalog(
                TramaCatalog(
                  components: [
                    for (final name in expected.keys)
                      basicCatalog.components[name]!,
                  ],
                ),
              )['components']!
              as Map<String, Object?>;
      for (final name in expected.keys) {
        expect(described[name], expected[name], reason: name);
      }
    });

    test('variants, methods and the rules of parents', () {
      final radio = specOf(Radio.fromJson);
      expect(
        radio.variants['adaptive']!.keys,
        contains('useCupertinoCheckmarkStyle'),
      );
      expect(radio.props.keys, isNot(contains('useCupertinoCheckmarkStyle')));
      expect(radio.ancestor, {'radioGroup'});
      expect(
        specOf(Slider.fromJson).variants['adaptive']!.keys,
        isNot(contains('padding')),
      );
      expect(specOf(DropdownMenuItem.fromJson).parent, {
        'dropdownButton',
        'dropdownButtonFormField',
      });
      expect(specOf(DropdownMenuFormField.fromJson).methods.keys, [
        'requestFocus',
        'unfocus',
        'open',
        'close',
        'validate',
        'save',
        'reset',
        'clearError',
      ]);
      expect(specOf(FormField.fromJson).locals, {
        'children': {'field'},
        'validator': {'value'},
      });
    });
  });

  group('decode', () {
    test('values, variants, events and bind', () {
      final box = _decode<Checkbox>('Checkbox.adaptive', 'checkbox');
      expect(box.variant, 'adaptive');
      expect(box.tristate, isTrue);
      expect(box.visualDensity, VisualDensity.standard);
      expect(() => box.enabled!.value, throwsStateError);
      expect((box.onChanged! as rt.NodeEvent).name, 'changed');
      expect(rt.compiledBindOf(box.bind)!.source, 'done');
      expect(box.value, isNull);
    });

    test('enums, value classes and slots', () {
      final tile = _decode<CheckboxListTile>(
        'CheckboxListTile',
        'checkboxListTile',
      );
      expect(tile.variant, isNull);
      expect(
        tile.materialTapTargetSize,
        MaterialTapTargetSize.padded,
      );
      expect(tile.titleAlignment, ListTileTitleAlignment.center);
      expect(rt.compiledPropOf(tile.tileColor), isNotNull);
      expect((tile.title! as rt.NodeRef).slot, 'title');
      expect((tile.secondary! as rt.NodeRef).slot, 'secondary');
    });

    test('templates and lambdas keep their locals', () {
      final field = _decode<FormField>('FormField', 'formField');
      expect(rt.templateOf(field.builder)!.locals, ['field']);
      expect(rt.lambdaPropOf(field.validator)!.locals, ['value']);
      final picker = _decode<CalendarDatePicker>(
        'CalendarDatePicker',
        'calendarDatePicker',
      );
      expect(rt.templateOf(picker.dayBuilder)!.slot, 'day');
      expect(rt.templateOf(picker.weekdayBuilder)!.locals, ['details']);
      expect(rt.lambdaPropOf(picker.selectableDayPredicate)!.locals, ['day']);
      final menu = _decode<DropdownMenu>('DropdownMenu', 'dropdownMenu');
      expect(rt.lambdaPropOf(menu.filterCallback)!.locals, [
        'entries',
        'filter',
      ]);
      expect(menu.dropdownMenuEntries, hasLength(2));
    });

    test('list slots and the selected items of a dropdown', () {
      final button = _decode<DropdownButton>(
        'DropdownButton',
        'dropdownButton',
      );
      expect(button.items, hasLength(2));
      expect(button.selectedItemBuilder, isNotNull);
      final selected = button.selectedItemBuilder;
      expect(
        selected,
        isA<List<Widget> Function(BuildContext?)>(),
        reason: 'the device calls it without a context',
      );
    });

    test('the decoration of a form field and its error template', () {
      final field = _decode<DropdownButtonFormField>(
        'DropdownButtonFormField',
        'dropdownButtonFormField',
      );
      expect(field.decoration!.label, isA<rt.NodeRef>());
      expect(rt.templateOf(field.errorBuilder)!.locals, ['errorText']);
      final text = _decode<TextField>('TextField', 'textField');
      expect(text.decoration!.prefixIcon, isA<rt.NodeRef>());
      expect(text.smartQuotesType, SmartQuotesType.enabled);
      expect(text.keyboardType, isNotNull);
    });

    test('texts and configuration come back with their types', () {
      final field = _decode<TextField>('TextField', 'textField');
      expect(field.autofillHints, ['email']);
      expect(field.hintLocales, ['pt-BR']);
      expect(field.scrollPhysics, 'bouncing');
      expect(field.inputFormatters, isA<List<TextInputFormatter>>());
      expect(field.autofocus, isTrue);
      final form = _decode<FormField>('FormField', 'formField');
      expect(form.initialValue, false);
      expect(rt.compiledPropOf(form.forceErrorText), isNull);
      expect(form.forceErrorText, 'Server says no');
      final picker = _decode<CalendarDatePicker>(
        'CalendarDatePicker',
        'calendarDatePicker',
      );
      expect(picker.firstDate, '2026-01-01');
      expect(picker.currentDate, '2026-03-04');
      final menu = _decode<DropdownMenu>('DropdownMenu', 'dropdownMenu');
      expect(menu.alignmentOffset, [4, 8]);
      expect(_jsonOf(menu.menuStyle), {'elevation': 4});
      final box = _decode<Checkbox>('Checkbox', 'checkbox');
      expect(rt.compiledPropOf(box.semanticLabel), isNotNull);
      expect(_jsonOf(box.shape), {'type': 'circle'});
    });

    test('a prop by state comes back as written: a value or a map', () {
      final radio = _decode<Radio>('Radio.adaptive', 'radio');
      expect(_jsonOf(radio.innerRadius), 5);
      final toggle = _decode<Switch>('Switch', 'switch');
      expect(_jsonOf(toggle.trackOutlineWidth), {'default': 1, 'selected': 2});
      final icon = rt.decodeNode(
        Switch.fromJson,
        rt.DocumentCodec.node({
          'type': 'switch',
          'thumbIcon': {'codePoint': 58727, 'fontFamily': 'MaterialIcons'},
        }, 'root'),
      );
      expect(_jsonOf(icon.thumbIcon), {
        'codePoint': 58727,
        'fontFamily': 'MaterialIcons',
      });
    });

    test('a decoded node cannot be written back', () {
      final form = _decode<Form>('Form', 'form');
      expect(form.toJson, throwsA(isA<AuthorException>()));
    });
  });
}
