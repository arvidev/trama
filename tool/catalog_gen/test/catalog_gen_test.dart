import 'dart:io';

import 'package:catalog_gen/catalog_gen.dart';
import 'package:test/test.dart';

void main() {
  final root = Directory.current.parent.parent.path;

  test('the generated catalog is up to date with the Flutter SDK', () async {
    final (outputs, inventory) = await generate(root);
    final stale = await write(root, outputs, check: true);
    expect(
      stale,
      isEmpty,
      reason: 'run `fvm dart run tool/catalog_gen/bin/catalog_gen.dart`',
    );
    expect(inventory, contains('- **`filledButton`** ← `FilledButton`'));
    final lines = {
      for (final line in inventory.split('\n'))
        if (line.startsWith('- **`'))
          line.substring(5, line.indexOf('`', 5)): line,
    };
    expect(lines['text'], contains('textScaleFactor (obsoleto no Flutter)'));
    expect(
      lines['layoutBuilder'],
      contains('filhos: um, modelo com os locais constraints'),
    );
    expect(
      lines['dismissible'],
      contains('respondem com return: confirmDismiss'),
    );
    expect(lines['positioned'], contains('pai: stack, indexedStack'));
    expect(
      lines['listView'],
      contains('controller (controlador: o `id` do nó e os métodos'),
    );
    expect(lines['animatedSwitcher'], contains('mostra o primeiro visível'));
    expect(lines['bottomNavigationBar'], contains('type (`type` é a chave'));
    expect(
      lines['bottomNavigationBarItem'],
      contains('slots: icon, activeIcon'),
    );
    expect(
      lines['scaffold'],
      contains('métodos: openDrawer, openEndDrawer, closeDrawer'),
    );
    expect(lines['tabBar'], contains('controller (controlador: o `bind`'));
    expect(
      lines['navigationDrawerDestination'],
      contains('pai: navigationDrawer'),
    );
    expect(lines['popupMenuButton'], contains('slots de lista: items'));
    expect(
      lines['dropdownButton'],
      contains('slots de lista: items, selectedItems'),
    );
    expect(lines['segmentedButton'], contains('slots de lista: segments'));
    expect(
      lines['textField'],
      contains('controller (controlador: o `bind` (o texto) faz o papel)'),
    );
    expect(lines['textField'], contains('inputFormatters'));
    expect(lines['dropdownMenu'], contains('menuStyle'));
    expect(lines['switch'], contains('thumbIcon'));
    expect(lines['radio'], contains('groupRegistry (automático'));
    expect(lines['calendarDatePicker'], contains('slots: day*, weekday*'));
    expect(
      lines['formField'],
      contains('filhos: um, modelo com os locais field'),
    );
    expect(lines['formField'], contains('validator (expressão com value)'));
    expect(lines['form'], contains('métodos: validate, save, reset'));
    expect(lines['textFormField'], contains('slots: error*'));
    expect(
      lines['dropdownMenuItem'],
      contains('pai: dropdownButton, dropdownButtonFormField'),
    );
    for (final line in lines.values) {
      expect(line, isNot(contains('\u2014')));
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('every entry names a Flutter class and a summary', () {
    final types = {for (final entry in entries) entry.type};
    expect(types, hasLength(entries.length));
    for (final entry in entries) {
      expect(entry.type[0], entry.type[0].toLowerCase());
      expect(entry.summary, isNotEmpty, reason: entry.flutter);
      expect(entry.example, startsWith('{"type": '), reason: entry.flutter);
    }
  });
}
