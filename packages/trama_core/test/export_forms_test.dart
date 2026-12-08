import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama/export.dart';
import 'package:trama/widgets.dart';
import 'package:trama_core/trama.dart' show TramaDocument;

import 'package:trama_core/testing.dart' show TestModule;

import 'support/inline_screen.dart';

Map<String, Object?> _document(List<Map<String, Object?>> fields) => {
  'sdui': 1,
  'id': 'shop/signup',
  'state': {
    'email': '',
    'password': '',
    'age': 0,
    'terms': false,
    'size': null,
    'address': {'city': ''},
    'nick': '',
    'tags': <Object?>[],
  },
  'root': {
    'type': 'form',
    'id': 'signup',
    'children': [
      {'type': 'column', 'children': fields},
    ],
  },
};

Map<String, Object?> _field(String type, String bind, String validator) => {
  'type': type,
  'bind': bind,
  'validator': {r'$': validator},
};

Map<String, Object?> _schemaOf(List<Map<String, Object?>> fields) =>
    formSchemas(
      TramaDocument.parse(_document(fields)),
      basicCatalog,
    ).single.schema;

Map<String, Object?> _property(Map<String, Object?> schema, String name) =>
    (schema['properties']! as Map<String, Object?>)[name]!
        as Map<String, Object?>;

List<Object?> _rules(Map<String, Object?> property) =>
    property['x-trama-rules']! as List<Object?>;

void main() {
  group('formSchemas', () {
    test('one schema per form, named by its key', () {
      final forms = formSchemas(
        TramaDocument.parse(
          _document([_field('textFormField', 'email', 'null')]),
        ),
        basicCatalog,
      );
      expect(forms, hasLength(1));
      final form = forms.single;
      expect(form.screen, 'shop/signup');
      expect(form.form, 'signup');
      expect(form.location, 'root');
      expect(form.schema[r'$schema'], startsWith('https://json-schema.org/'));
      expect(form.schema['type'], 'object');
      expect(form.schema['x-trama-form'], 'signup');
      expect(form.format(), endsWith('}\n'));
      expect(jsonDecode(form.format()), form.schema);
    });

    test('emptiness, contains and maxLength become keywords', () {
      final schema = _schemaOf([
        {
          ..._field(
            'textFormField',
            'email',
            "trim(value) == '' ? 'Enter the e-mail' : "
                "contains(value, '@') ? null : 'Invalid e-mail'",
          ),
          'maxLength': 80,
        },
      ]);
      final email = _property(schema, 'email');
      expect(email['type'], 'string');
      expect(email['maxLength'], 80);
      expect(email['pattern'], r'\S');
      expect(email['allOf'], [
        {'pattern': '@'},
      ]);
      expect(schema['required'], ['email']);
      expect(_rules(email), [
        {
          'message': 'Enter the e-mail',
          'invalidWhen': "trim(value) == ''",
          'translated': true,
        },
        {
          'message': 'Invalid e-mail',
          'invalidWhen': "!(contains(value, '@'))",
          'translated': true,
        },
      ]);
      expect(email['x-trama-validator'], contains('Enter the e-mail'));
      expect(email['x-trama-field'], {
        'type': 'textFormField',
        'location': 'root.children[0].children[0]',
      });
    });

    test('a rule that reads other state stays for the backend', () {
      final schema = _schemaOf([
        _field(
          'textFormField',
          'password',
          "len(value) < 8 ? 'At least 8' : value == email ? 'Not the "
              "e-mail' : null",
        ),
      ]);
      final password = _property(schema, 'password');
      expect(password['minLength'], 8);
      expect(_rules(password), [
        {
          'message': 'At least 8',
          'invalidWhen': 'len(value) < 8',
          'translated': true,
        },
        {
          'message': 'Not the e-mail',
          'invalidWhen': 'value == email',
          'translated': false,
        },
      ]);
      expect(schema['required'], ['password']);
    });

    test('lengths, numbers, booleans, null and lists', () {
      final schema = _schemaOf([
        _field(
          'textFormField',
          'nick',
          "value.length > 20 ? 'Too long' : null",
        ),
        _field(
          'formField',
          'age',
          "value < 18 || value > 120 ? 'Between 18 and 120' : null",
        ),
        _field('formField', 'terms', "value == true ? null : 'Accept'"),
        _field('formField', 'size', "value == null ? 'Choose' : null"),
        _field('formField', 'tags', "isEmpty(value) ? 'Pick one' : null"),
      ]);
      expect(_property(schema, 'nick'), containsPair('maxLength', 20));
      expect(_property(schema, 'age')['type'], 'integer');
      expect(_property(schema, 'age')['allOf'], [
        {'minimum': 18},
        {'maximum': 120},
      ]);
      expect(_property(schema, 'terms'), containsPair('const', true));
      expect(_property(schema, 'size')['not'], {'type': 'null'});
      expect(_property(schema, 'size').containsKey('type'), isFalse);
      expect(_property(schema, 'tags'), containsPair('type', 'array'));
      expect(_property(schema, 'tags'), containsPair('minItems', 1));
      expect(schema['required'], ['terms', 'size', 'tags']);
    });

    test('dotted binds nest, items become enum, if is never required', () {
      final schema = _schemaOf([
        _field(
          'textFormField',
          'address.city',
          "isEmpty(value) ? 'City' : null",
        ),
        {
          ..._field(
            'dropdownButtonFormField',
            'size',
            "value == null ? 'Choose' : null",
          ),
          'slots': {
            'items': [
              {
                'type': 'dropdownMenuItem',
                'value': 'S',
                'children': [
                  {'type': 'text', 'data': 'Small'},
                ],
              },
              {
                'type': 'dropdownMenuItem',
                'value': 'L',
                'children': [
                  {'type': 'text', 'data': 'Large'},
                ],
              },
            ],
          },
        },
        {
          ..._field('textFormField', 'nick', "isEmpty(value) ? 'Nick' : null"),
          'if': 'terms',
        },
        // Not a form field: a plain text field has no validator.
        {'type': 'textField', 'bind': 'email'},
      ]);
      final address = _property(schema, 'address');
      expect(address['type'], 'object');
      expect(address['required'], ['city']);
      expect(_property(address, 'city'), containsPair('minLength', 1));
      final size = _property(schema, 'size');
      expect(size['enum'], ['S', 'L']);
      expect(size.containsKey('type'), isFalse);
      final nick = _property(schema, 'nick');
      expect(nick['x-trama-if'], 'terms');
      expect(schema['required'], ['size']);
      expect(
        (schema['properties']! as Map).keys,
        unorderedEquals(['address', 'size', 'nick']),
      );
    });

    test('forms without a key are numbered; fields of a for are left out', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'id': 'shop/two',
        'state': {
          'a': '',
          'items': <Object?>[],
        },
        'root': {
          'type': 'column',
          'children': [
            {
              'type': 'form',
              'children': [_field('textFormField', 'a', 'null')],
            },
            {
              'type': 'form',
              'children': [
                {
                  'type': 'column',
                  'children': [
                    {
                      ..._field('textFormField', 'item.name', 'null'),
                      'for': 'items',
                    },
                  ],
                },
              ],
            },
          ],
        },
      });
      final forms = formSchemas(document, basicCatalog);
      expect(forms.map((form) => form.form), ['form1', 'form2']);
      expect(forms.last.schema['properties'], isEmpty);
    });

    test('the validators the DSL writes are translated', () {
      final email = state('email', '');
      final screen = InlineScreen(
        id: 'shop/dsl',
        build: () => Form(
          key: const Key('signup'),
          child: TextFormField(
            bind: email,
            validator: (value) => when(
              value.cast<String?>().trim().isEmpty,
              const .literal('Enter the e-mail'),
              when(
                value.cast<String?>().contains(const .literal('@')),
                const .literal(null),
                const .literal('Invalid'),
              ),
            ),
          ),
        ),
      );
      final schema = formSchemas(
        TramaDocument.parse(screen.toJson()),
        basicCatalog,
      ).single.schema;
      final property = _property(schema, 'email');
      expect(property['pattern'], r'\S');
      expect(
        _rules(property).every((rule) => (rule! as Map)['translated'] == true),
        isTrue,
      );
      expect(schema['required'], ['email']);
    });
  });

  group('runExport', () {
    late Directory temp;
    setUp(() => temp = Directory.systemTemp.createTempSync('trama_forms_'));
    tearDown(() => temp.deleteSync(recursive: true));

    final name = state('name', '');
    List<Screen> entries() => [
      InlineScreen(
        id: 'shop/signup',
        build: () => Form(
          key: const Key('signup'),
          child: TextFormField(
            bind: name,
            validator: (value) => when(
              value.cast<String?>().isEmpty,
              const .literal('Required'),
              const .literal(null),
            ),
          ),
        ),
      ),
      InlineScreen(id: 'shop/home', build: () => const Text('Home')),
    ];

    Future<(int, String, String)> run(List<String> args) async {
      final out = StringBuffer();
      final err = StringBuffer();
      final code = await runExport(
        ['--out', '${temp.path}/out', ...args],
        [TestModule('shop', entries())],
        package: 'shop_screens',
        output: out,
        diagnostics: err,
      );
      return (code, '$out', '$err');
    }

    test('--form-schemas writes one file per form', () async {
      final (code, out, err) = await run([
        '--form-schemas',
        '${temp.path}/forms',
      ]);
      expect(code, 0, reason: err);
      expect(out, contains('wrote 1 form schema'));
      final file = File('${temp.path}/forms/shop/signup/signup.schema.json');
      final schema = jsonDecode(file.readAsStringSync()) as Map;
      expect(schema['x-trama-screen'], 'shop/signup');
      expect(schema['required'], ['name']);
      expect(Directory('${temp.path}/forms/shop/home').existsSync(), isFalse);
    });

    test('parseExportOptions reads --form-schemas', () {
      expect(
        parseExportOptions(['--form-schemas', 'forms']).formSchemas,
        'forms',
      );
      expect(
        () => parseExportOptions(['--form-schemas']),
        throwsA(isA<ExportUsageException>()),
      );
    });
  });
}
