// Group (b), text, image and icons, as node classes: the icon by code
// point, what Icon, Image and SelectableText write and the contract derived
// from their fromJson (with Switch and SwitchListTile, whose thumbIcon is an
// icon by state).

import 'package:test/test.dart';
import 'package:trama/trama.dart'
    show
        BooleanType,
        ChildPolicy,
        Severity,
        StatesType,
        TramaDocument,
        basicCatalog,
        tramaValidate;
import 'package:trama/widgets.dart';
import 'package:trama_core/renderer.dart' as rt;

import 'support/inline_screen.dart';

final _count = state('count', 0);
final _photo = state('photo', 'https://cdn.example.com/p.png');

Map<String, Object?> _screen(Widget Function() build) =>
    InlineScreen(id: 'test/text', build: build).toJson();

Map<String, Object?> _root(Widget Function() build) =>
    _screen(build)['root']! as Map<String, Object?>;

List<String> _errors(Widget Function() build) => [
  for (final issue in tramaValidate(
    TramaDocument.parse(_screen(build)),
    basicCatalog,
  ))
    if (issue.severity == Severity.error) issue.toString(),
];

void main() {
  group('icons', () {
    test('an icon of the DSL writes the fields of IconData', () {
      expect(const Icon(Icons.search).toJson(), {
        'type': 'icon',
        'icon': {'codePoint': 0xe567, 'fontFamily': 'MaterialIcons'},
      });
      expect(
        const Icon(
          IconData(
            0xe001,
            fontFamily: 'BrandIcons',
            fontPackage: 'brand',
            matchTextDirection: true,
          ),
        ).toJson()['icon'],
        {
          'codePoint': 0xe001,
          'fontFamily': 'BrandIcons',
          'fontPackage': 'brand',
          'matchTextDirection': true,
        },
      );
      expect(
        const Icon(Icons.arrow_back).toJson()['icon'],
        containsPair('matchTextDirection', true),
      );
    });

    test('IconData.of writes the expression', () {
      final icon = state<Object?>('icon', {
        'codePoint': 0xe567,
        'fontFamily': 'MaterialIcons',
      });
      expect(_root(() => Icon(IconData.of(icon.cast())))['icon'], {
        r'$': 'icon',
      });
    });

    test('a name is no icon: the export refuses it', () {
      final issues = tramaValidate(
        TramaDocument.parse({
          'sdui': 1,
          'root': {'type': 'icon', 'icon': 'search'},
        }),
        basicCatalog,
      );
      expect(issues.map((issue) => issue.code), ['prop-type']);
    });
  });

  group('encode', () {
    test('Icon writes its props in the order of Flutter', () {
      expect(
        _root(
          () => const Icon(
            Icons.add,
            size: 24,
            color: const Color.token('primary'),
            semanticLabel: 'Add',
            textDirection: TextDirection.rtl,
            blendMode: BlendMode.multiply,
            fontWeight: FontWeight.bold,
          ),
        ),
        {
          'type': 'icon',
          'icon': {'codePoint': 0xe047, 'fontFamily': 'MaterialIcons'},
          'size': 24,
          'color': '@primary',
          'semanticLabel': 'Add',
          'textDirection': 'rtl',
          'blendMode': 'multiply',
          'fontWeight': 'bold',
        },
      );
    });

    test('Image.network: builders with the child they wrap', () {
      final json = _root(
        () => Image.network(
          _photo.asText,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) => Visibility(
            visible: progress.isNull,
            child: child,
            replacement: const Text('Loading'),
          ),
          frameBuilder: (context, child, frame, sync) => Opacity(
            opacity: when(frame.isNull, const .literal(0), const .literal(1)),
            child: child,
          ),
          errorBuilder: (context, error, stackTrace) => Text('Failed: $error'),
        ),
      );
      expect(json['variant'], 'network');
      expect(json['src'], {r'$': 'photo'});
      expect(json['fit'], 'cover');
      final slots = json['slots']! as Map<String, Object?>;
      expect(slots.keys, ['frame', 'loading', 'error']);
      expect((slots['frame']! as Map)['children'], [
        {'type': 'builderChild'},
      ]);
      expect(slots['error'], {
        'type': 'text',
        'data': {r'$': r"'Failed: ${error}'"},
      });
    });

    test('Image.asset and Image.memory write their variant props', () {
      expect(
        const Image.asset('assets/logo.png', package: 'brand').toJson(),
        {
          'type': 'image',
          'variant': 'asset',
          'name': 'assets/logo.png',
          'package': 'brand',
        },
      );
      expect(const Image.memory('AAAA', cacheWidth: 64).toJson(), {
        'type': 'image',
        'variant': 'memory',
        'cacheWidth': 64,
        'bytes': 'AAAA',
      });
      expect(const Image(image: 'assets/a.png').toJson(), {
        'type': 'image',
        'image': 'assets/a.png',
      });
    });

    test('SelectableText and SelectableText.rich', () {
      expect(
        _root(
          () => SelectableText(
            'PIX $_count',
            maxLines: 2,
            onTap: Do.set(_count, _count + const .literal(1)),
          ),
        ),
        {
          'type': 'selectableText',
          'data': {r'$': r"'PIX ${count}'"},
          'maxLines': 2,
          'on': {
            'tap': [
              {
                'do': 'set',
                'path': 'count',
                'value': {r'$': 'count + 1'},
              },
            ],
          },
        },
      );
      expect(
        const SelectableText.rich(TextSpan(text: 'a')).toJson(),
        {
          'type': 'selectableText',
          'variant': 'rich',
          'slots': {
            'textSpan': {'type': 'textSpan', 'text': 'a'},
          },
        },
      );
    });

    test('the thumbIcon of a switch is an icon by state', () {
      final on = state('on', false);
      expect(
        _root(
          () => Switch.adaptive(
            bind: on,
            thumbIcon: const ByState({
              .selected: Icons.check,
            }, orElse: Icons.close),
            applyCupertinoTheme: true,
          ),
        ),
        {
          'type': 'switch',
          'variant': 'adaptive',
          'bind': 'on',
          'thumbIcon': {
            'selected': {'codePoint': 0xe156, 'fontFamily': 'MaterialIcons'},
            'default': {'codePoint': 0xe16a, 'fontFamily': 'MaterialIcons'},
          },
          'applyCupertinoTheme': true,
        },
      );
    });

    test('what each node writes passes the validation', () {
      final on = state('on', false);
      expect(
        _errors(
          () => Column(
            children: [
              const Icon(Icons.home, size: 20),
              Image.network(_photo.asText, width: 40),
              const SelectableText('copy me'),
              Switch(bind: on, thumbIcon: const .all(Icons.check)),
              SwitchListTile(
                bind: on,
                title: const Text('Wi-Fi'),
                thumbIcon: const ByState({.selected: Icons.wifi}),
              ),
            ],
          ),
        ),
        isEmpty,
      );
    });
  });

  group('derived spec', () {
    test('icon: the icon by code point and the props of Flutter', () {
      final spec = specOf(Icon.fromJson);
      expect(spec.name, 'icon');
      expect(spec.props.keys, [
        'icon',
        'size',
        'fill',
        'weight',
        'grade',
        'opticalSize',
        'color',
        'shadows',
        'semanticLabel',
        'textDirection',
        'applyTextScaling',
        'blendMode',
        'fontWeight',
      ]);
      expect(spec.props['icon']!.type, PropType.icon);
      expect(spec.children, ChildPolicy.none);
      expect(spec.events, isEmpty);
    });

    test('image: a variant per constructor, with its required prop', () {
      final spec = specOf(Image.fromJson);
      expect(spec.props['image']!.required, isTrue);
      expect(spec.props['image']!.type, PropType.image);
      expect(spec.props.containsKey('src'), isFalse);
      expect(spec.variants.keys, ['network', 'file', 'asset', 'memory']);
      expect(spec.variants['network']!['src']!.required, isTrue);
      expect(spec.variants['network']!.containsKey('image'), isFalse);
      expect(spec.variants['file']!['file']!.required, isTrue);
      expect(spec.variants['asset']!['name']!.required, isTrue);
      expect(spec.variants['asset']!.containsKey('package'), isTrue);
      expect(spec.variants['memory']!['bytes']!.type, PropType.bytes);
      expect(spec.slots, {'frame', 'loading', 'error'});
      expect(spec.locals, {
        'frame': {'frame', 'wasSynchronouslyLoaded'},
        'loading': {'loadingProgress'},
        'error': {'error', 'stackTrace'},
      });
    });

    test('selectableText: data, the rich variant, events and focus', () {
      final spec = specOf(SelectableText.fromJson);
      expect(spec.props['data']!.required, isTrue);
      expect(spec.variants.keys, ['rich']);
      expect(spec.variants['rich']!.containsKey('data'), isFalse);
      expect(spec.events, {'tap', 'selectionChanged'});
      expect(spec.slots, {'textSpan'});
      expect(spec.methods.keys, ['requestFocus', 'unfocus']);
    });

    test('switch and switchListTile: bind, adaptive and the thumb icon', () {
      for (final decode in [Switch.fromJson, SwitchListTile.fromJson]) {
        final spec = specOf(decode);
        expect(spec.bind, isA<BooleanType>(), reason: spec.name);
        expect(spec.props['thumbIcon']!.type, isA<StatesType>());
        expect(
          (spec.props['thumbIcon']!.type as StatesType).value,
          PropType.icon,
        );
        expect(spec.props.containsKey('applyCupertinoTheme'), isFalse);
        expect(
          spec.variants['adaptive']!.keys,
          contains('applyCupertinoTheme'),
        );
        expect(spec.events, {
          'changed',
          'activeThumbImageError',
          'inactiveThumbImageError',
          'focusChange',
        });
        expect(spec.methods.keys, ['requestFocus', 'unfocus']);
      }
      expect(specOf(SwitchListTile.fromJson).slots, {
        'title',
        'subtitle',
        'secondary',
      });
    });

    test('every node of the group is in the basic catalog', () {
      for (final decode in textNodes) {
        final spec = specOf(decode);
        expect(basicCatalog.components[spec.name], same(spec));
      }
    });
  });

  group('decode round trip', () {
    /// [widget] written by the screen generation and read back by its
    /// `fromJson`, as the app decodes it.
    N roundTrip<N extends TramaWidget>(
      NodeDecoder<N> decode,
      Widget Function() widget,
    ) => rt.decodeNode(decode, rt.DocumentCodec.node(_root(widget), 'root'));

    /// The source of the expression behind the decoded text [text].
    String? source(String? text) => switch (rt.compiledPropOf(text)?.value) {
      rt.TramaExprValue(:final expr) => expr.source,
      _ => null,
    };

    test('Text: the text and the configuration come back typed', () {
      final text = roundTrip(
        Text.fromJson,
        () => const Text(
          'Hi',
          maxLines: 2,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          textDirection: TextDirection.rtl,
          textScaler: 1.5,
          locale: 'pt-BR',
          semanticsLabel: 'Greeting',
          strutStyle: StrutStyle(height: 1.2),
          textAlign: TextAlign.center,
        ),
      );
      expect(text.data, 'Hi');
      expect(text.maxLines, 2);
      expect(text.softWrap, isFalse);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(text.textDirection, TextDirection.rtl);
      expect(text.textScaler, 1.5);
      expect(text.locale, 'pt-BR');
      expect(text.semanticsLabel, 'Greeting');
      expect(
        switch (rt.compiledPropOf(text.strutStyle)?.value) {
          rt.TramaConstant(:final value) => value,
          _ => null,
        },
        {'height': 1.2},
      );
      expect(rt.compiledPropOf(text.textAlign), isNotNull);
    });

    test('Text: an interpolation and asText come back as expressions', () {
      final interpolated = roundTrip(
        Text.fromJson,
        () => Text('Total $_count'),
      );
      expect(source(interpolated.data), r"'Total ${count}'");
      final whole = roundTrip(Text.fromJson, () => Text(_count.asText));
      expect(source(whole.data), 'count');
    });

    test('Text.rich and TextSpan: the variant and the spans', () {
      final rich = roundTrip(
        Text.fromJson,
        () => Text.rich(
          TextSpan(
            text: 'Hi ',
            children: [TextSpan(text: _photo.asText, spellOut: true)],
          ),
        ),
      );
      expect(rich.data, isNull);
      expect(rich.textSpan, isA<rt.NodeRef>());
      final span = rt.decodeNode(
        TextSpan.fromJson,
        (rich.textSpan! as rt.NodeRef).node,
      );
      expect(span.text, 'Hi ');
      final child = rt.decodeNode(
        TextSpan.fromJson,
        (span.children.single as rt.NodeRef).node,
      );
      expect(source(child.text), 'photo');
      expect(child.spellOut, isTrue);
    });

    test('Icon: the icon, the numbers and the enums', () {
      final icon = roundTrip(
        Icon.fromJson,
        () => const Icon(
          Icons.add,
          size: 24,
          fill: 1,
          semanticLabel: 'Add',
          applyTextScaling: true,
          blendMode: BlendMode.multiply,
          shadows: [Shadow(blurRadius: 2)],
        ),
      );
      expect(icon.icon, isNotNull);
      expect(icon.size, 24);
      expect(icon.fill, 1);
      expect(icon.semanticLabel, 'Add');
      expect(icon.applyTextScaling, isTrue);
      expect(icon.blendMode, BlendMode.multiply);
      expect(
        [
          for (final shadow in icon.shadows!)
            switch (rt.compiledPropOf(shadow)?.value) {
              rt.TramaConstant(:final value) => value,
              _ => null,
            },
        ],
        [
          {'blurRadius': 2},
        ],
      );
    });

    test('Image: each variant and its typed props', () {
      final network = roundTrip(
        Image.fromJson,
        () => Image.network(
          _photo.asText,
          width: 40,
          cacheWidth: 80,
          headers: const {'Accept': 'image/png'},
          centerSlice: const [1, 2, 3, 4],
          repeat: ImageRepeat.repeatX,
          gaplessPlayback: true,
        ),
      );
      expect(network.variant, 'network');
      expect(source(network.src), 'photo');
      expect(network.width, 40);
      expect(network.cacheWidth, 80);
      expect(network.headers, {'Accept': 'image/png'});
      expect(network.centerSlice, [1, 2, 3, 4]);
      expect(network.repeat, ImageRepeat.repeatX);
      expect(network.gaplessPlayback, isTrue);
      final asset = roundTrip(
        Image.fromJson,
        () => const Image.asset('assets/logo.png', package: 'brand'),
      );
      expect(asset.variant, 'asset');
      expect(asset.name, 'assets/logo.png');
      expect(asset.package, 'brand');
      final memory = roundTrip(
        Image.fromJson,
        () => const Image.memory('AAAA', scale: 2),
      );
      expect(memory.bytes, 'AAAA');
      expect(memory.scale, 2);
      final file = roundTrip(
        Image.fromJson,
        () => const Image.file('/tmp/a.png'),
      );
      expect(file.file, '/tmp/a.png');
      final plain = roundTrip(
        Image.fromJson,
        () => const Image(image: 'assets/a.png'),
      );
      expect(plain.image, 'assets/a.png');
    });

    test('SelectableText: the text, the configuration and the events', () {
      final text = roundTrip(
        SelectableText.fromJson,
        () => SelectableText(
          'PIX $_count',
          minLines: 1,
          maxLines: 3,
          cursorWidth: 3,
          showCursor: true,
          scrollPhysics: 'bouncing',
          dragStartBehavior: DragStartBehavior.down,
          onTap: Do.set(_count, const .literal(0)),
        ),
      );
      expect(source(text.data), r"'PIX ${count}'");
      expect(text.minLines, 1);
      expect(text.maxLines, 3);
      expect(text.cursorWidth, 3);
      expect(text.showCursor, isTrue);
      expect(text.scrollPhysics, 'bouncing');
      expect(text.dragStartBehavior, DragStartBehavior.down);
      expect(text.onTap, isA<rt.NodeEvent>());
    });

    test('configuration does not take an expression', () {
      expect(
        () => _root(() => Text('x', locale: 'pt-$_count')),
        throwsA(isA<AuthorException>()),
      );
    });
  });

  test('fromJson reads the icon and the values back', () {
    final json = const Icon(Icons.search, size: 20).toJson();
    final node = rt.decodeNode(
      Icon.fromJson,
      rt.DocumentCodec.node(json, 'root'),
    );
    expect(node.icon, isNotNull);
    expect(node.size, 20);
  });
}
