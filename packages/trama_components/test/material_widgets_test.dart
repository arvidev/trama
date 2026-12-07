import 'dart:ui' show CheckedState;

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama/trama.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_components/material.dart';

Map<String, Object?> expr(String source) => {r'$': source};

Map<String, Object?> emit(String name, [Object? data]) => {
  'do': 'emit',
  'name': name,
  'data': data,
};

class Harness {
  Harness(
    Map<String, Object?> root, {
    Map<String, Object?> state = const {},
    void Function(TramaWidgets registry)? setup,
  }) {
    final registry = TramaWidgets()..use(materialComponents);
    setup?.call(registry);
    controller = TramaController(
      document: TramaDocument.parse({'sdui': 1, 'state': state, 'root': root}),
      registry: registry.freeze(),
      onError: errors.add,
      onEvent: events.add,
    );
  }

  final errors = <TramaError>[];
  final events = <TramaEvent>[];
  late final TramaController controller;

  List<String> get names => [for (final event in events) event.name];

  Future<void> pump(WidgetTester tester, {TextDirection? direction}) async {
    addTearDown(controller.dispose);
    final Widget body = TramaView(controller: controller);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: direction == null
              ? body
              : Directionality(textDirection: direction, child: body),
        ),
      ),
    );
  }
}

Future<Harness> render(
  WidgetTester tester,
  Map<String, Object?> root, {
  Map<String, Object?> state = const {},
  void Function(TramaWidgets registry)? setup,
  TextDirection? direction,
}) async {
  final h = Harness(root, state: state, setup: setup);
  await h.pump(tester, direction: direction);
  return h;
}

StateMiddleware digitsOnly() => StateMiddleware.of(
  (write, next) => next(
    write.value is String
        ? write.withValue(
            (write.value! as String).replaceAll(RegExp(r'\D'), ''),
          )
        : write,
  ),
);

TextEditingValue fieldValue(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.value;

T one<T extends Widget>(WidgetTester tester) => tester.widget<T>(
  find.descendant(of: find.byType(TramaView), matching: find.byType(T)),
);

void main() {
  group('registro', () {
    test('materialComponents registra exatamente o basicCatalog', () {
      final catalog = (TramaWidgets()..use(materialComponents)).catalog;
      expect(
        catalog.components.keys,
        unorderedEquals(basicCatalog.components.keys),
      );
      for (final spec in basicCatalog.components.values) {
        expect(catalog.components[spec.name], same(spec), reason: spec.name);
      }
      expect(
        catalog.functions.keys,
        unorderedEquals(basicCatalog.functions.keys),
      );
      expect(catalog.actions.keys, unorderedEquals(basicCatalog.actions.keys));
      for (final spec in basicCatalog.actions.values) {
        expect(catalog.actions[spec.name], same(spec), reason: spec.name);
      }
    });

    test('capabilities iguais às do basicCatalog', () {
      final capabilities =
          (TramaWidgets()..use(materialComponents)).capabilities;
      expect(capabilities.toJson(), Capabilities.of(basicCatalog).toJson());
      expect(capabilities.toJson()['actions'], {
        for (final spec in [...sdkActionSpecs, ...materialActionSpecs])
          spec.name: 1,
      });
      expect(
        (capabilities.toJson()['components']! as Map).keys,
        unorderedEquals(basicCatalog.components.keys),
      );
      expect(capabilities.toJson()['services'], isEmpty);
    });

    test('materialComponents duas vezes colide, e com coreWidgets também', () {
      final registry = TramaWidgets()..use(materialComponents);
      expect(() => registry.use(materialComponents), throwsStateError);
      expect(() => registry.use(coreWidgets), throwsStateError);
    });

    test('design system troca um builder com o mesmo spec', () {
      Widget outro(TramaContext c) => const Placeholder();
      final registry = TramaWidgets()
        ..use(materialComponents)
        ..component(
          ComponentDefinition(filledButtonSpec, outro),
          override: true,
        );
      final snapshot = registry.freeze();
      expect(snapshot.components['filledButton']!.build, same(outro));
      expect(
        snapshot.catalog.components['filledButton'],
        same(filledButtonSpec),
      );
      expect(
        () => registry.component(
          ComponentDefinition(
            // The registry must refuse a name of the basic catalog.
            // ignore: trama_lint/app_name_needs_namespace
            const ComponentSpec('filledButton', events: {'tap'}),
            outro,
          ),
          override: true,
        ),
        throwsArgumentError,
      );
    });
  });

  testWidgets('text: data, style do tema e campos, alinhamento e linhas', (
    tester,
  ) async {
    final h = await render(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'text',
            'data': expr("'n = ' + n"),
            'style': {
              'theme': 'titleLarge',
              'fontWeight': 'w700',
              'fontStyle': 'italic',
              'color': '#FF0000',
              'decoration': 'underline',
            },
            'textAlign': 'center',
            'maxLines': 2,
            'overflow': 'ellipsis',
            'softWrap': false,
            'semanticsLabel': 'número',
          },
          {'type': 'text', 'data': 'só nome', 'style': 'bodySmall'},
        ],
      },
      state: {'n': 3},
    );
    final text = tester.widget<Text>(find.text('n = 3'));
    final context = tester.element(find.text('n = 3'));
    expect(
      text.style!.fontSize,
      Theme.of(context).textTheme.titleLarge!.fontSize,
    );
    expect(text.style!.fontWeight, FontWeight.w700);
    expect(text.style!.fontStyle, FontStyle.italic);
    expect(text.style!.color, const Color(0xFFFF0000));
    expect(text.style!.decoration, TextDecoration.underline);
    expect(text.textAlign, TextAlign.center);
    expect(text.maxLines, 2);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(text.softWrap, isFalse);
    expect(text.semanticsLabel, 'número');
    expect(
      tester.widget<Text>(find.text('só nome')).style!.fontSize,
      Theme.of(context).textTheme.bodySmall!.fontSize,
    );
    h.controller.write('n', 4);
    await tester.pump();
    expect(find.text('n = 4'), findsOneWidget);
  });

  testWidgets('column e row: os nomes e valores do Flutter', (tester) async {
    await render(tester, {
      'type': 'column',
      'mainAxisAlignment': 'spaceBetween',
      'crossAxisAlignment': 'stretch',
      'mainAxisSize': 'min',
      'verticalDirection': 'up',
      'spacing': 8,
      'children': [
        {
          'type': 'row',
          'mainAxisAlignment': 'spaceEvenly',
          'spacing': 4,
          'children': [
            {'type': 'text', 'data': 'a'},
          ],
        },
      ],
    });
    final column = one<Column>(tester);
    expect(column.mainAxisAlignment, MainAxisAlignment.spaceBetween);
    expect(column.crossAxisAlignment, CrossAxisAlignment.stretch);
    expect(column.mainAxisSize, MainAxisSize.min);
    expect(column.verticalDirection, VerticalDirection.up);
    expect(column.spacing, 8);
    final row = one<Row>(tester);
    expect(row.mainAxisAlignment, MainAxisAlignment.spaceEvenly);
    expect(row.spacing, 4);
  });

  testWidgets('stack, center, expanded, padding e sizedBox', (tester) async {
    await render(tester, {
      'type': 'stack',
      'alignment': 'bottomEnd',
      'fit': 'expand',
      'clipBehavior': 'none',
      'children': [
        {
          'type': 'row',
          'children': [
            {
              'type': 'expanded',
              'flex': 3,
              'children': [
                {
                  'type': 'padding',
                  'padding': [4, 2],
                  'children': [
                    {'type': 'text', 'data': 'x'},
                  ],
                },
              ],
            },
            {
              'type': 'center',
              'widthFactor': 2,
              'heightFactor': 1,
              'children': [
                {'type': 'sizedBox', 'width': 12, 'height': 3},
              ],
            },
            {'type': 'sizedBox', 'variant': 'square', 'dimension': 7},
            {
              'type': 'sizedBox',
              'variant': 'fromSize',
              'size': [5, 6],
            },
          ],
        },
      ],
    });
    final stack = one<Stack>(tester);
    expect(stack.alignment, AlignmentDirectional.bottomEnd);
    expect(stack.fit, StackFit.expand);
    expect(stack.clipBehavior, Clip.none);
    expect(one<Expanded>(tester).flex, 3);
    final padding = tester.widget<Padding>(
      find.ancestor(of: find.text('x'), matching: find.byType(Padding)).first,
    );
    expect(
      padding.padding,
      const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    );
    final center = one<Center>(tester);
    expect(center.widthFactor, 2);
    expect(center.heightFactor, 1);
    final boxes = tester
        .widgetList<SizedBox>(
          find.descendant(
            of: find.byType(TramaView),
            matching: find.byType(SizedBox),
          ),
        )
        .map((box) => [box.width, box.height]);
    expect(
      boxes,
      containsAll([
        [12, 3],
        [7, 7],
        [5, 6],
      ]),
    );
  });

  testWidgets('container: decoração, tamanho, espaços e recorte', (
    tester,
  ) async {
    await render(tester, {
      'type': 'container',
      'width': 120,
      'height': 60,
      'padding': 8,
      'margin': [1, 2, 3, 4],
      'alignment': 'center',
      'constraints': {'minWidth': 10},
      'clipBehavior': 'antiAlias',
      'decoration': {
        'color': '@primary',
        'borderRadius': {'topLeft': 4, 'bottomRight': 8},
        'border': {'color': '#000000', 'width': 2},
        'boxShadow': [
          {
            'color': '#33000000',
            'blurRadius': 4,
            'offset': [0, 2],
          },
        ],
        'gradient': {
          'type': 'linear',
          'colors': ['#FF0000', '#0000FF'],
          'begin': 'topCenter',
          'end': 'bottomCenter',
        },
      },
      'children': [
        {'type': 'text', 'data': 'c'},
      ],
    });
    final container = one<Container>(tester);
    final decoration = container.decoration! as BoxDecoration;
    final context = tester.element(find.text('c'));
    expect(decoration.color, Theme.of(context).colorScheme.primary);
    expect(
      decoration.borderRadius,
      const BorderRadius.only(
        topLeft: Radius.circular(4),
        bottomRight: Radius.circular(8),
      ),
    );
    expect((decoration.border! as Border).top.width, 2);
    expect(decoration.boxShadow!.single.blurRadius, 4);
    expect(decoration.boxShadow!.single.offset, const Offset(0, 2));
    expect((decoration.gradient! as LinearGradient).colors, const [
      Color(0xFFFF0000),
      Color(0xFF0000FF),
    ]);
    expect(container.padding, const EdgeInsets.all(8));
    expect(container.margin, const EdgeInsets.fromLTRB(1, 2, 3, 4));
    expect(container.alignment, Alignment.center);
    expect(container.clipBehavior, Clip.antiAlias);
    expect(container.constraints!.minWidth, 120);
    expect(container.constraints!.maxHeight, 60);
  });

  testWidgets('singleChildScrollView e listView: props e métodos', (
    tester,
  ) async {
    final h = await render(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'filledButton',
          'on': {
            'pressed': [
              {'do': 'jumpTo', 'target': 'lista', 'value': 200},
            ],
          },
          'children': [
            {'type': 'text', 'data': 'pular'},
          ],
        },
        {
          'type': 'sizedBox',
          'height': 100,
          'children': [
            {
              'type': 'listView',
              'id': 'lista',
              'padding': 4,
              'itemExtent': 40,
              'slots': {
                'separator': {
                  'type': 'text',
                  'data': expr("'sep ' + index"),
                },
              },
              'children': [
                {
                  'type': 'text',
                  'for': 'range(30)',
                  'data': expr("'item ' + item"),
                },
              ],
            },
          ],
        },
        {
          'type': 'sizedBox',
          'height': 50,
          'children': [
            {
              'type': 'singleChildScrollView',
              'id': 'pagina',
              'scrollDirection': 'horizontal',
              'reverse': true,
              'padding': 2,
              'children': [
                {'type': 'text', 'data': 'conteúdo'},
              ],
            },
          ],
        },
      ],
    });
    final scroll = one<SingleChildScrollView>(tester);
    expect(scroll.scrollDirection, Axis.horizontal);
    expect(scroll.reverse, isTrue);
    expect(scroll.padding, const EdgeInsets.all(2));
    expect(find.text('sep 0'), findsOneWidget);
    expect(find.text('item 0'), findsOneWidget);
    final list = one<ListView>(tester);
    expect(list.padding, const EdgeInsets.all(4));
    await tester.tap(find.text('pular'));
    await tester.pumpAndSettle();
    expect(list.controller!.offset, 200);
    expect(find.text('item 0'), findsNothing);
    expect(h.errors, isEmpty);
  });

  testWidgets('botões: variantes, filhos, slots, eventos e enabled', (
    tester,
  ) async {
    final h = await render(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'filledButton',
            'on': {'pressed': emit('filled'), 'longPress': emit('longo')},
            'children': [
              {'type': 'text', 'data': 'cheio'},
            ],
          },
          {
            'type': 'filledButton',
            'variant': 'tonal',
            'on': {'pressed': emit('tonal')},
            'children': [
              {'type': 'text', 'data': 'tonal'},
            ],
          },
          {
            'type': 'filledButton',
            'variant': 'icon',
            'iconAlignment': 'end',
            'on': {'pressed': emit('icone')},
            'slots': {
              'icon': {'type': 'icon', 'icon': 'add'},
              'label': {'type': 'text', 'data': 'com ícone'},
            },
          },
          {
            'type': 'outlinedButton',
            'enabled': expr('ativo'),
            'style': {
              'backgroundColor': {'default': '#00FF00', 'disabled': '#9E9E9E'},
              'padding': [16, 8],
              'shape': {'type': 'stadium'},
            },
            'on': {'pressed': emit('contorno')},
            'children': [
              {'type': 'text', 'data': 'contorno'},
            ],
          },
          {
            'type': 'textButton',
            'variant': 'icon',
            'on': {'pressed': emit('texto')},
            'slots': {
              'icon': {'type': 'icon', 'icon': 'close'},
              'label': {'type': 'text', 'data': 'texto'},
            },
          },
        ],
      },
      state: {'ativo': false},
    );
    await tester.tap(find.text('cheio'));
    await tester.longPress(find.text('cheio'));
    await tester.tap(find.text('tonal'));
    await tester.tap(find.text('com ícone'));
    await tester.tap(find.text('contorno'));
    await tester.tap(find.text('texto'));
    await tester.pump();
    expect(h.names, ['filled', 'longo', 'tonal', 'icone', 'texto']);
    final outlined = one<OutlinedButton>(tester);
    expect(outlined.onPressed, isNull);
    expect(
      outlined.style!.backgroundColor!.resolve({WidgetState.disabled}),
      const Color(0xFF9E9E9E),
    );
    expect(
      outlined.style!.backgroundColor!.resolve({}),
      const Color(0xFF00FF00),
    );
    expect(
      outlined.style!.padding!.resolve({}),
      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    );
    expect(outlined.style!.shape!.resolve({}), isA<StadiumBorder>());
    h.controller.write('ativo', true);
    await tester.pump();
    await tester.tap(find.text('contorno'));
    await tester.pump();
    expect(h.names.last, 'contorno');
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(h.errors, isEmpty);
  });

  testWidgets('gestureDetector: toque, toque duplo e toque longo', (
    tester,
  ) async {
    final h = await render(tester, {
      'type': 'gestureDetector',
      'behavior': 'opaque',
      'on': {
        'tap': emit('toque'),
        'longPress': emit('longo'),
      },
      'children': [
        {'type': 'text', 'data': 'alvo'},
      ],
    });
    expect(one<GestureDetector>(tester).behavior, HitTestBehavior.opaque);
    await tester.tap(find.text('alvo'));
    await tester.longPress(find.text('alvo'));
    await tester.pump();
    expect(h.names, ['toque', 'longo']);
  });

  testWidgets('textField: bind, decoração, slots, eventos e métodos', (
    tester,
  ) async {
    final h = await render(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'textField',
            'id': 'campo',
            'bind': 'email',
            'keyboardType': 'emailAddress',
            'textInputAction': 'done',
            'maxLength': 30,
            'decoration': {
              'labelText': 'E-mail',
              'hintText': 'nome@x',
              'errorText': expr("contains(email, '@') ? null : 'inválido'"),
              'filled': true,
              'border': {'type': 'outline', 'borderRadius': 8},
            },
            'slots': {
              'prefixIcon': {'type': 'icon', 'icon': 'mail'},
            },
            'on': {
              'changed': emit('mudou', expr('event')),
              'submitted': emit('enviou', expr('event')),
            },
          },
          {
            'type': 'textButton',
            'on': {
              'pressed': [
                {'do': 'requestFocus', 'target': 'campo'},
              ],
            },
            'children': [
              {'type': 'text', 'data': 'focar'},
            ],
          },
        ],
      },
      state: {'email': ''},
    );
    final field = one<TextField>(tester);
    expect(field.keyboardType, TextInputType.emailAddress);
    expect(field.textInputAction, TextInputAction.done);
    expect(field.maxLength, 30);
    expect(field.decoration!.labelText, 'E-mail');
    expect(field.decoration!.hintText, 'nome@x');
    expect(field.decoration!.errorText, 'inválido');
    expect(field.decoration!.filled, isTrue);
    expect(field.decoration!.border, isA<OutlineInputBorder>());
    expect(find.byIcon(Icons.mail), findsOneWidget);
    await tester.tap(find.text('focar'));
    await tester.pump();
    expect(one<TextField>(tester).focusNode!.hasFocus, isTrue);
    await tester.enterText(find.byType(TextField), 'a@b');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(h.controller.read('email'), 'a@b');
    expect(one<TextField>(tester).decoration!.errorText, isNull);
    expect(h.names, ['mudou', 'enviou']);
    expect(h.events.first.data, 'a@b');
    expect(h.errors, isEmpty);
  });

  testWidgets('textField: obscureText, enabled, readOnly e linhas', (
    tester,
  ) async {
    await render(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'textField',
            'bind': 'a',
            'obscureText': true,
            'maxLines': 3,
          },
          {
            'type': 'textField',
            'bind': 'b',
            'enabled': false,
            'readOnly': true,
          },
          {'type': 'textField', 'bind': 'c', 'maxLines': 4, 'minLines': 2},
        ],
      },
      state: {'a': 'x', 'b': 'fixo', 'c': ''},
    );
    final fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();
    expect(fields[0].obscureText, isTrue);
    expect(fields[0].maxLines, 1);
    expect(fields[1].enabled, isFalse);
    expect(fields[1].readOnly, isTrue);
    expect(fields[1].controller!.text, 'fixo');
    expect(fields[2].maxLines, 4);
    expect(fields[2].minLines, 2);
  });

  testWidgets('checkbox e switch: bind, changed, cores e enabled', (
    tester,
  ) async {
    final h = await render(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'checkbox',
            'bind': 'aceito',
            'activeColor': '#00FF00',
            'semanticLabel': 'Aceito',
            'on': {'changed': emit('marcou', expr('event'))},
          },
          {
            'type': 'switch',
            'bind': 'avisos',
            'activeThumbColor': '#0000FF',
            'on': {'changed': emit('ligou', expr('event'))},
          },
          {'type': 'checkbox', 'value': true, 'enabled': false},
          {'type': 'checkbox', 'tristate': true, 'value': null},
        ],
      },
      state: {'aceito': false, 'avisos': false},
    );
    await tester.tap(find.byType(Checkbox).first);
    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(h.controller.read('aceito'), isTrue);
    expect(h.controller.read('avisos'), isTrue);
    expect(h.names, ['marcou', 'ligou']);
    final boxes = tester.widgetList<Checkbox>(find.byType(Checkbox)).toList();
    expect(boxes[0].activeColor, const Color(0xFF00FF00));
    expect(boxes[0].semanticLabel, 'Aceito');
    expect(boxes[1].value, isTrue);
    expect(boxes[1].onChanged, isNull);
    expect(boxes[2].value, isNull);
    expect(boxes[2].tristate, isTrue);
    expect(one<Switch>(tester).activeThumbColor, const Color(0xFF0000FF));
  });

  group('image', () {
    testWidgets('asset com tamanho, fit e template de erro', (tester) async {
      final h = await render(tester, {
        'type': 'image',
        'variant': 'asset',
        'name': 'nao/existe.png',
        'width': 50,
        'height': 40,
        'fit': 'cover',
        'semanticLabel': 'logo',
        'slots': {
          'error': {'type': 'text', 'data': expr("'falhou'")},
        },
      });
      await tester.pumpAndSettle();
      final image = one<Image>(tester);
      expect(image.image, isA<AssetImage>());
      expect(image.width, 50);
      expect(image.height, 40);
      expect(image.fit, BoxFit.cover);
      expect(image.semanticLabel, 'logo');
      expect(find.text('falhou'), findsOneWidget);
      expect(h.errors, isEmpty);
    });

    testWidgets('rede usa NetworkImage; image escolhe pelo texto', (
      tester,
    ) async {
      await render(tester, {
        'type': 'column',
        'children': [
          {
            'type': 'image',
            'variant': 'network',
            'src': 'https://cdn.example.com/a.png',
            'scale': 2,
            'alignment': 'topLeft',
            'slots': {
              'error': {'type': 'sizedBox', 'height': 1},
            },
          },
          {
            'type': 'image',
            'image': 'images/b.png',
            'slots': {
              'error': {'type': 'sizedBox', 'height': 1},
            },
          },
        ],
      });
      final images = tester.widgetList<Image>(find.byType(Image)).toList();
      final network = images[0].image as NetworkImage;
      expect(network.url, 'https://cdn.example.com/a.png');
      expect(network.scale, 2);
      expect(images[0].alignment, Alignment.topLeft);
      expect(images[1].image, isA<AssetImage>());
    });
  });

  testWidgets('divider e progress', (tester) async {
    await render(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'divider',
          'height': 9,
          'thickness': 3,
          'indent': 2,
          'endIndent': 1,
          'color': '#00FF00',
        },
        {
          'type': 'circularProgressIndicator',
          'value': 0.5,
          'strokeWidth': 6,
          'semanticsLabel': 'Carregando',
        },
        {
          'type': 'linearProgressIndicator',
          'value': 0.25,
          'minHeight': 8,
          'semanticsValue': '25%',
        },
      ],
    });
    final divider = one<Divider>(tester);
    expect(divider.height, 9);
    expect(divider.thickness, 3);
    expect(divider.indent, 2);
    expect(divider.endIndent, 1);
    expect(divider.color, const Color(0xFF00FF00));
    final circular = one<CircularProgressIndicator>(tester);
    expect(circular.value, 0.5);
    expect(circular.strokeWidth, 6);
    expect(circular.semanticsLabel, 'Carregando');
    final linear = one<LinearProgressIndicator>(tester);
    expect(linear.value, 0.25);
    expect(linear.minHeight, 8);
    expect(linear.semanticsValue, '25%');
  });

  testWidgets('container sem decoração não decora', (tester) async {
    await render(tester, {'type': 'container', 'width': 10, 'height': 10});
    final box = one<Container>(tester);
    expect(box.decoration, isNull);
    expect(box.clipBehavior, Clip.none);
  });

  testWidgets('listView é preguiçosa, com separator e shrinkWrap', (
    tester,
  ) async {
    await render(tester, {
      'type': 'listView',
      'shrinkWrap': true,
      'padding': 5,
      'children': [
        {
          'type': 'container',
          'for': 'range(300)',
          'height': 40,
          'children': [
            {'type': 'text', 'data': expr("'linha ' + item")},
          ],
        },
      ],
      'slots': {
        'separator': {'type': 'sizedBox', 'height': 10},
      },
    });
    final list = one<ListView>(tester);
    expect(list.shrinkWrap, isTrue);
    expect(list.padding, const EdgeInsets.all(5));
    expect(list.scrollDirection, Axis.vertical);
    expect(find.text('linha 0'), findsOneWidget);
    expect(find.text('linha 299'), findsNothing);
    final first = tester.getRect(find.text('linha 0'));
    final second = tester.getRect(find.text('linha 1'));
    expect(second.top - first.top, 50);
  });

  testWidgets('filledButton sem handler fica desabilitado', (tester) async {
    await render(tester, {
      'type': 'filledButton',
      'children': [
        {'type': 'text', 'data': 'nada'},
      ],
    });
    expect(one<FilledButton>(tester).onPressed, isNull);
  });

  testWidgets('bind de checkbox em repetição e template escreve na origem', (
    tester,
  ) async {
    final controller = TramaController(
      document: TramaDocument.parse({
        'sdui': 1,
        'state': {
          'tarefas': [
            {'id': 1, 'feita': false},
            {'id': 2, 'feita': false},
          ],
        },
        'templates': {
          'linha': {'type': 'checkbox', 'bind': 'tarefa.feita'},
        },
        'root': {
          'type': 'column',
          'children': [
            {
              'for': {'each': 'tarefas', 'as': 't', 'key': 't.id'},
              'use': 'linha',
              'with': {'tarefa': expr('t')},
            },
          ],
        },
      }),
      registry: (TramaWidgets()..use(materialComponents)).freeze(),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TramaView(controller: controller)),
      ),
    );
    await tester.tap(find.byType(Checkbox).last);
    await tester.pump();
    expect(controller.read('tarefas[1].feita'), true);
    expect(controller.read('tarefas[0].feita'), false);
    expect(tester.widget<Checkbox>(find.byType(Checkbox).last).value, true);
  });

  testWidgets('textField: errorText aparece abaixo do campo', (tester) async {
    final h = await render(
      tester,
      {
        'type': 'textField',
        'bind': 'nome',
        'decoration': {
          'labelText': 'Nome',
          'helperText': 'como no documento',
          'errorText': expr("len(nome) < 3 ? 'curto' : null"),
        },
      },
      state: {'nome': 'a'},
    );
    expect(find.text('curto'), findsOneWidget);
    expect(find.text('como no documento'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Ana');
    await tester.pumpAndSettle();
    expect(find.text('curto'), findsNothing);
    expect(find.text('como no documento'), findsOneWidget);
    expect(h.errors, isEmpty);
  });

  testWidgets('singleChildScrollView: animateTo e unfocus pelos métodos', (
    tester,
  ) async {
    final h = await render(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'textField',
            'id': 'campo',
            'bind': 'texto',
            'autofocus': true,
          },
          {
            'type': 'textButton',
            'on': {
              'pressed': [
                {
                  'do': 'animateTo',
                  'target': 'pagina',
                  'offset': 120,
                  'duration': 100,
                  'curve': 'easeOut',
                },
                {'do': 'unfocus', 'target': 'campo'},
              ],
            },
            'children': [
              {'type': 'text', 'data': 'descer'},
            ],
          },
          {
            'type': 'sizedBox',
            'height': 100,
            'children': [
              {
                'type': 'singleChildScrollView',
                'id': 'pagina',
                'children': [
                  {'type': 'sizedBox', 'height': 1000},
                ],
              },
            ],
          },
        ],
      },
      state: {'texto': ''},
    );
    await tester.pump();
    expect(one<TextField>(tester).focusNode!.hasFocus, isTrue);
    await tester.tap(find.text('descer'));
    await tester.pumpAndSettle();
    expect(one<SingleChildScrollView>(tester).controller!.offset, 120);
    expect(one<TextField>(tester).focusNode!.hasFocus, isFalse);
    expect(h.errors, isEmpty);
  });

  group('revisão: bind reconciliado (B2)', () {
    testWidgets('middleware que normaliza: o campo mostra o valor gravado', (
      tester,
    ) async {
      final h = await render(
        tester,
        {
          'type': 'column',
          'children': [
            {
              'type': 'textField',
              'bind': 'code',
              'on': {'changed': emit('mudou', expr('event'))},
            },
            {'type': 'text', 'data': expr(r"'estado=${code}'")},
          ],
        },
        state: {'code': ''},
        setup: (r) => r.stateMiddleware(digitsOnly()),
      );
      await tester.enterText(find.byType(TextField), '12');
      await tester.pump();
      await tester.enterText(find.byType(TextField), '12a');
      await tester.pump();
      expect(fieldValue(tester).text, '12');
      expect(h.controller.read('code'), '12');
      expect(find.text('estado=12'), findsOneWidget);
      expect(h.events.map((e) => e.data), ['12', '12']);
      expect(h.errors, isEmpty);
    });

    testWidgets('veto: o campo volta ao valor do estado', (tester) async {
      final h = await render(
        tester,
        {'type': 'textField', 'bind': 'pin'},
        state: {'pin': '12'},
        setup: (r) => r.stateMiddleware(
          StateMiddleware.of(
            (write, next) =>
                write.value is String && (write.value! as String).length > 3
                ? StateWrite.veto
                : next(write),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), '123');
      await tester.pump();
      await tester.enterText(find.byType(TextField), '1234');
      await tester.pump();
      expect(fieldValue(tester).text, '123');
      expect(h.controller.read('pin'), '123');
    });

    testWidgets('máscara no meio do texto mantém o cursor no lugar', (
      tester,
    ) async {
      await render(
        tester,
        {'type': 'textField', 'bind': 'code'},
        state: {'code': '12'},
        setup: (r) => r.stateMiddleware(digitsOnly()),
      );
      await tester.showKeyboard(find.byType(TextField));
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '1x2',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      await tester.pump();
      final value = fieldValue(tester);
      expect(value.text, '12');
      expect(value.selection, const TextSelection.collapsed(offset: 1));
    });

    testWidgets('valor que muda por fora preserva a seleção', (tester) async {
      final h = await render(
        tester,
        {'type': 'textField', 'bind': 'nome'},
        state: {'nome': 'abcd'},
      );
      await tester.showKeyboard(find.byType(TextField));
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'abcd',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      await tester.pump();
      h.controller.write('nome', 'Xabcd');
      await tester.pump();
      final value = fieldValue(tester);
      expect(value.text, 'Xabcd');
      expect(value.selection, const TextSelection.collapsed(offset: 3));
    });
  });

  testWidgets('revisão: list mantém o estado do item quando entra outro acima '
      '(I4)', (tester) async {
    final h = await render(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'filledButton',
            'on': {
              'pressed': [
                {
                  'do': 'set',
                  'path': 'items',
                  'value': expr("[{'id': 'z', 't': ''}] + items"),
                },
              ],
            },
            'children': [
              {'type': 'text', 'data': 'prepend'},
            ],
          },
          {
            'type': 'expanded',
            'children': [
              {
                'type': 'listView',
                'children': [
                  {
                    'type': 'textField',
                    'id': 'row',
                    'for': {'each': 'items', 'key': 'item.id'},
                    'bind': 'item.t',
                    'decoration': {'labelText': expr('item.id')},
                  },
                ],
              },
            ],
          },
        ],
      },
      state: {
        'items': [
          {'id': 'a', 't': ''},
          {'id': 'b', 't': ''},
        ],
      },
    );
    Finder editable() => find.descendant(
      of: find.widgetWithText(TextField, 'b'),
      matching: find.byType(EditableText),
    );
    await tester.showKeyboard(find.widgetWithText(TextField, 'b'));
    await tester.enterText(find.widgetWithText(TextField, 'b'), 'oi');
    await tester.pump();
    final before = tester.state<EditableTextState>(editable());
    expect(before.widget.focusNode.hasFocus, isTrue);

    await tester.tap(find.text('prepend'));
    await tester.pump();
    await tester.pump();
    final after = tester.state<EditableTextState>(editable());
    expect(after, same(before));
    expect(after.widget.focusNode.hasFocus, isTrue);
    expect(h.controller.read('items[2].t'), 'oi');
    await tester.enterText(find.widgetWithText(TextField, 'b'), 'oi!');
    await tester.pump();
    expect(h.controller.read('items[2].t'), 'oi!');
    expect(h.errors, isEmpty);
  });

  group('revisão: acessibilidade (I5)', () {
    testWidgets('semantics nomeia e marca um gestureDetector como botão', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final h = await render(tester, {
        'type': 'semantics',
        'label': 'Favoritar',
        'button': true,
        'children': [
          {
            'type': 'gestureDetector',
            'on': {'tap': emit('toque')},
            'children': [
              {'type': 'icon', 'icon': 'star'},
            ],
          },
        ],
      });
      final data = tester
          .getSemantics(find.bySemanticsLabel('Favoritar'))
          .getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      await tester.tap(find.byType(Icon));
      await tester.pump();
      expect(h.names, ['toque']);
      semantics.dispose();
    });

    testWidgets('semantics: cabeçalho e exclusão', (tester) async {
      final semantics = tester.ensureSemantics();
      await render(tester, {
        'type': 'column',
        'children': [
          {
            'type': 'semantics',
            'header': true,
            'children': [
              {'type': 'text', 'data': 'Pedidos'},
            ],
          },
          {
            'type': 'semantics',
            'excludeSemantics': true,
            'children': [
              {'type': 'text', 'data': 'invisível'},
            ],
          },
        ],
      });
      final header = tester
          .getSemantics(find.text('Pedidos'))
          .getSemanticsData();
      expect(header.flagsCollection.isHeader, isTrue);
      expect(find.bySemanticsLabel('invisível'), findsNothing);
      semantics.dispose();
    });

    testWidgets('checkbox, switch, image e progress com rótulos', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await render(
        tester,
        {
          'type': 'column',
          'children': [
            {
              'type': 'checkbox',
              'bind': 'aceito',
              'semanticLabel': 'Aceito os termos',
            },
            {
              'type': 'semantics',
              'label': 'Receber avisos',
              'children': [
                {'type': 'switch', 'bind': 'avisos'},
              ],
            },
            {
              'type': 'image',
              'variant': 'asset',
              'name': 'nao/existe.png',
              'width': 10,
              'height': 10,
              'semanticLabel': 'Foto do produto',
              'slots': {
                'error': {'type': 'sizedBox', 'height': 10},
              },
            },
            {
              'type': 'image',
              'variant': 'asset',
              'name': 'nao/existe.png',
              'width': 10,
              'height': 10,
              'excludeFromSemantics': true,
              'slots': {
                'error': {'type': 'sizedBox', 'height': 10},
              },
            },
            {'type': 'linearProgressIndicator', 'semanticsLabel': 'Carregando'},
          ],
        },
        state: {'aceito': false, 'avisos': true},
      );
      final checkbox = tester
          .getSemantics(find.byType(Checkbox))
          .getSemanticsData();
      expect(checkbox.label, 'Aceito os termos');
      expect(checkbox.flagsCollection.isChecked, CheckedState.isFalse);
      expect(find.bySemanticsLabel(RegExp('Receber avisos')), findsWidgets);
      final images = tester.widgetList<Image>(find.byType(Image)).toList();
      expect(images[0].semanticLabel, 'Foto do produto');
      expect(images[0].excludeFromSemantics, isFalse);
      expect(images[1].excludeFromSemantics, isTrue);
      expect(one<LinearProgressIndicator>(tester).semanticsLabel, 'Carregando');
      semantics.dispose();
    });
  });

  testWidgets('revisão: align start/end segue a direção do texto (I6)', (
    tester,
  ) async {
    await render(tester, {
      'type': 'stack',
      'alignment': 'bottomEnd',
      'children': [
        {
          'type': 'container',
          'alignment': 'centerStart',
          'width': 100,
          'height': 20,
          'children': [
            {'type': 'text', 'data': 'x'},
          ],
        },
      ],
    }, direction: TextDirection.rtl);
    final stack = one<Stack>(tester);
    expect(stack.alignment.resolve(TextDirection.rtl), Alignment.bottomLeft);
    expect(
      tester.getTopLeft(find.text('x')).dx,
      greaterThan(tester.getTopLeft(find.byType(Container)).dx + 50),
    );
  });

  group('revisão: init e erros fora do build (B1, I2)', () {
    const toast = ActionSpec('t.toast');

    Future<(List<TramaError>, List<TramaEvent>)> open(
      WidgetTester tester,
      Map<String, Object?> document,
    ) async {
      final messenger = GlobalKey<ScaffoldMessengerState>();
      final errors = <TramaError>[];
      final events = <TramaEvent>[];
      final trama = TramaFlutter(
        registry:
            (TramaWidgets()
                  ..use(materialComponents)
                  ..action(
                    ActionDefinition(toast, (call) {
                      final context = call.buildContext!;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'toast ${Theme.of(context).brightness.name}',
                          ),
                        ),
                      );
                      return null;
                    }),
                  ))
                .freeze(),
        onError: (error) {
          errors.add(error);
          messenger.currentState!.showSnackBar(
            SnackBar(content: Text('erro ${error.kind.name}')),
          );
        },
        onEvent: (event) {
          events.add(event);
          messenger.currentState!.showSnackBar(
            SnackBar(content: Text('evento ${event.name}')),
          );
        },
      );
      await tester.pumpWidget(
        TramaScope(
          trama: trama,
          child: MaterialApp(
            scaffoldMessengerKey: messenger,
            home: Scaffold(
              body: TramaScreen.document(TramaDocument.parse(document)),
            ),
          ),
        ),
      );
      await tester.pump();
      return (errors, events);
    }

    testWidgets('ação com ScaffoldMessenger e Theme no init, sem gancho', (
      tester,
    ) async {
      final (errors, _) = await open(tester, {
        'sdui': 1,
        'root': {'type': 'text', 'data': 'home'},
        'on': {
          'init': [
            {'do': 't.toast'},
          ],
        },
      });
      expect(tester.takeException(), isNull);
      expect(errors, isEmpty);
      expect(find.text('toast light'), findsOneWidget);
    });

    testWidgets('emit no init mostra SnackBar no onEvent', (tester) async {
      final (errors, events) = await open(tester, {
        'sdui': 1,
        'root': {'type': 'text', 'data': 'home'},
        'on': {
          'init': [
            {'do': 'emit', 'name': 'aberta'},
          ],
        },
      });
      expect(tester.takeException(), isNull);
      expect(errors, isEmpty);
      expect(events.single.name, 'aberta');
      expect(find.text('evento aberta'), findsOneWidget);
    });

    testWidgets('onError mostra SnackBar para erro achado no build', (
      tester,
    ) async {
      final (errors, _) = await open(tester, {
        'sdui': 1,
        'state': {'n': 1},
        'root': {'type': 'text', 'data': expr('n.foo.bar()')},
      });
      expect(tester.takeException(), isNull);
      expect(errors.single.kind, ErrorKind.expression);
      expect(find.text('erro expression'), findsOneWidget);
    });
  });
}
