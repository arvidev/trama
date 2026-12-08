import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:trama/export.dart' show sha256;
import 'package:trama/trama.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_core/renderer.dart'
    show ComponentDefinition, RegistryDefinitions;
import 'package:trama_flutter/src/component.dart' show TramaContext;

void plainWidgets(TramaWidgets registry) => registry
  ..use(coreWidgets)
  ..reserve(basicCatalog)
  ..node(t.Text.fromJson, const _TextBuilder())
  ..node(t.Column.fromJson, const _ColumnBuilder())
  ..component(ComponentDefinition(basicCatalog.components['container']!, _box))
  ..component(ComponentDefinition(basicCatalog.components['listView']!, _list))
  ..node(t.FilledButton.fromJson, const _ButtonBuilder())
  ..component(
    ComponentDefinition(basicCatalog.components['textField']!, _input),
  )
  ..component(
    ComponentDefinition(basicCatalog.components['checkbox']!, _checkbox),
  )
  ..component(
    ComponentDefinition(
      basicCatalog.components['circularProgressIndicator']!,
      _progress,
    ),
  );

Widget plainApp({Widget? home, RouteFactory? onGenerateRoute}) => WidgetsApp(
  color: const Color(0xFF000000),
  home: home,
  onGenerateRoute: onGenerateRoute,
  pageRouteBuilder: <T>(settings, builder) => plainRoute<T>(builder, settings),
);

PageRoute<T> plainRoute<T>(WidgetBuilder builder, [RouteSettings? settings]) =>
    PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, animation, secondary) => builder(context),
    );

class PlainButton extends StatelessWidget {
  const PlainButton({super.key, this.label, this.child, this.onTap});

  final String? label;
  final Widget? child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: child ?? Text(label ?? ''),
    ),
  );
}

class PlainCheckbox extends StatelessWidget {
  const PlainCheckbox({super.key, required this.value, this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onChanged == null ? null : () => onChanged!(!value),
    child: SizedBox.square(dimension: 24, child: Text(value ? '[x]' : '[ ]')),
  );
}

class PlainProgress extends StatelessWidget {
  const PlainProgress({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.square(dimension: 8);
}

final class _TextBuilder extends TramaBuilder<t.Text> {
  const _TextBuilder();

  @override
  Widget build(BuildContext context, t.Text node, TramaBuildScope s) =>
      Text(s.text(node.data) ?? '');
}

final class _ColumnBuilder extends TramaBuilder<t.Column> {
  const _ColumnBuilder();

  @override
  Widget build(BuildContext context, t.Column node, TramaBuildScope s) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: s.children(node.children),
      );
}

Widget _box(TramaContext c) => Container(
  width: c.number('width'),
  height: c.number('height'),
  child: c.child,
);

Widget _list(TramaContext c) {
  final items = c.lazyChildren;
  return ListView.builder(
    itemCount: items.length,
    itemBuilder: (context, index) => items[index],
    findChildIndexCallback: items.indexOf,
  );
}

final class _ButtonBuilder extends TramaBuilder<t.FilledButton> {
  const _ButtonBuilder();

  @override
  Widget build(BuildContext context, t.FilledButton node, TramaBuildScope s) =>
      PlainButton(
        onTap: (s.watch(node.enabled) ?? true)
            ? s.handler(node.onPressed)
            : null,
        child: s.child(node.child),
      );
}

Widget _checkbox(TramaContext c) {
  final binding = c.binding;
  final change = c.handlerWith('changed');
  return PlainCheckbox(
    value: tramaTruthy(binding == null ? c.value('value') : binding.value),
    onChanged: (value) {
      binding?.set(value);
      change?.call(value);
    },
  );
}

Widget _progress(TramaContext c) => const PlainProgress();

Widget _input(TramaContext c) {
  final binding = c.binding;
  final change = c.handlerWith('changed');
  return _PlainInput(
    value: tramaString(binding?.value),
    onChanged: (text) {
      binding?.set(text);
      change?.call(text);
    },
  );
}

class _PlainInput extends StatefulWidget {
  const _PlainInput({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<_PlainInput> createState() => _PlainInputState();
}

class _PlainInputState extends State<_PlainInput> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );
  final FocusNode _focus = FocusNode();

  @override
  void didUpdateWidget(_PlainInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 24,
    child: EditableText(
      controller: _controller,
      focusNode: _focus,
      style: const TextStyle(fontSize: 14),
      cursorColor: const Color(0xFF000000),
      backgroundCursorColor: const Color(0xFF808080),
      onChanged: widget.onChanged,
    ),
  );
}

List<int> _bytes(Object? json) => utf8.encode(jsonEncode(json));

/// The files of a namespace with [docs] by name, as an export writes them:
/// a manifest and one file per screen, for a `MapSource`.
Map<String, List<int>> publishScreens(
  String namespace,
  Map<String, Object?> docs,
) {
  final files = <String, List<int>>{};
  final screens = <Object?>[];
  for (final MapEntry(:key, :value) in docs.entries) {
    final bytes = _bytes(value);
    final file = 'files/$key.json';
    files['$namespace/$file'] = bytes;
    screens.add({
      'candidates': [
        {
          'bytes': bytes.length,
          'file': file,
          'hash': sha256(bytes),
          'requires': {
            'actions': <String, Object?>{},
            'components': <String, Object?>{},
            'expr': 1,
            'functions': <String, Object?>{},
            'sdui': 1,
          },
        },
      ],
      'id': '$namespace/$key',
      'source': 'lib/$key.dart',
    });
  }
  files['$namespace/manifest.json'] = _bytes({
    'manifest': 1,
    'namespace': namespace,
    'package': '${namespace}_screens',
    'screens': screens,
  });
  return files;
}
