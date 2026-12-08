import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/'
    'iZk9HQAAAABJRU5ErkJggg==';

const _star = IconData(0xe838, fontFamily: 'MaterialIcons');

/// The `TextSpan`s with a `TapGestureRecognizer`, by text.
Map<String, TapGestureRecognizer> _taps(InlineSpan root) {
  final taps = <String, TapGestureRecognizer>{};
  root.visitChildren((span) {
    if (span is TextSpan && span.recognizer is TapGestureRecognizer) {
      taps[span.text ?? ''] = span.recognizer! as TapGestureRecognizer;
    }
    return true;
  });
  return taps;
}

void main() {
  testWidgets('text: the new constructor props', (tester) async {
    await plain(tester, {
      'type': 'text',
      'data': 'hello',
      'strutStyle': {'fontSize': 14, 'height': 1.5, 'forceStrutHeight': true},
      'textDirection': 'rtl',
      'locale': 'pt-BR',
      'textScaler': 1.5,
      'semanticsIdentifier': 'greeting',
      'textWidthBasis': 'longestLine',
      'textHeightBehavior': {'applyHeightToFirstAscent': false},
      'hyphens': 'hidden',
      'selectionColor': '#3300FF00',
    });
    final text = one<Text>(tester);
    expect(text.strutStyle?.fontSize, 14);
    expect(text.strutStyle?.forceStrutHeight, isTrue);
    expect(text.textDirection, TextDirection.rtl);
    expect(text.locale, const Locale('pt', 'BR'));
    expect(text.textScaler, const TextScaler.linear(1.5));
    expect(text.semanticsIdentifier, 'greeting');
    expect(text.textWidthBasis, TextWidthBasis.longestLine);
    expect(
      text.textHeightBehavior,
      const TextHeightBehavior(applyHeightToFirstAscent: false),
    );
    expect(text.hyphens, Hyphens.hidden);
    expect(text.selectionColor, const Color(0x3300FF00));
  });

  testWidgets('text rich: styled spans, for and tap', (tester) async {
    final screen = await plain(
      tester,
      {
        'type': 'text',
        'variant': 'rich',
        'style': {'fontSize': 12},
        'maxLines': 2,
        'slots': {
          'textSpan': {
            'type': 'textSpan',
            'text': 'Read ',
            'children': [
              {
                'type': 'textSpan',
                'text': 'the terms',
                'style': {'decoration': 'underline'},
                'on': {
                  'tap': [set('taps', expr('taps + 1'))],
                },
              },
              {
                'type': 'textSpan',
                'for': 'items',
                'text': expr("' ' + item"),
                'semanticsLabel': expr("'item ' + item"),
              },
            ],
          },
        },
      },
      state: {
        'taps': 0,
        'items': ['a', 'b'],
      },
    );
    final text = one<Text>(tester);
    expect(text.maxLines, 2);
    expect(text.style?.fontSize, 12);
    final root = text.textSpan! as TextSpan;
    expect(
      root.toPlainText(includeSemanticsLabels: false),
      'Read the terms a b',
    );
    final terms = root.children![0] as TextSpan;
    expect(terms.style?.decoration, TextDecoration.underline);
    expect((root.children![2] as TextSpan).semanticsLabel, 'item b');
    _taps(root)['the terms']!.onTap!();
    await tester.pump();
    expect(screen.read('taps'), 1);
    screen.controller.write('items', ['c']);
    await tester.pump();
    expect(
      (one<Text>(tester).textSpan! as TextSpan).toPlainText(
        includeSemanticsLabels: false,
      ),
      'Read the terms c',
    );
    expect(screen.errors, isEmpty);
  });

  testWidgets('a lone textSpan becomes Text.rich', (tester) async {
    await plain(tester, {
      'type': 'textSpan',
      'text': 'a',
      'spellOut': true,
      'locale': 'en',
      'children': [
        {'type': 'textSpan', 'text': 'b'},
      ],
    });
    final span = one<Text>(tester).textSpan! as TextSpan;
    expect(span.toPlainText(includeSemanticsLabels: false), 'ab');
    expect(span.spellOut, isTrue);
    expect(span.locale, const Locale('en'));
  });

  testWidgets('icon: the new props', (tester) async {
    await plain(
      tester,
      {
        'type': 'icon',
        'icon': {'codePoint': 0xe838, 'fontFamily': 'MaterialIcons'},
        'fill': 1,
        'weight': 600,
        'grade': 25,
        'opticalSize': 48,
        'shadows': [
          {
            'color': '#FF0000',
            'offset': [1, 1],
            'blurRadius': 2,
          },
        ],
        'textDirection': 'rtl',
        'applyTextScaling': true,
        'blendMode': 'multiply',
        'fontWeight': 'bold',
      },
    );
    final icon = one<Icon>(tester);
    expect(icon.icon, _star);
    expect(icon.fill, 1);
    expect(icon.weight, 600);
    expect(icon.grade, 25);
    expect(icon.opticalSize, 48);
    expect(icon.shadows, const [
      Shadow(color: Color(0xFFFF0000), offset: Offset(1, 1), blurRadius: 2),
    ]);
    expect(icon.textDirection, TextDirection.rtl);
    expect(icon.applyTextScaling, isTrue);
    expect(icon.blendMode, BlendMode.multiply);
    expect(icon.fontWeight, FontWeight.bold);
  });

  testWidgets(
    'image: memory, file, network with headers and the common props',
    (
      tester,
    ) async {
      await plain(tester, {
        'type': 'column',
        'children': [
          {
            'type': 'image',
            'variant': 'memory',
            'bytes': _png,
            'scale': 2,
            'repeat': 'repeatX',
            'centerSlice': [0, 0, 1, 1],
            'filterQuality': 'none',
            'colorBlendMode': 'srcIn',
            'matchTextDirection': true,
            'gaplessPlayback': true,
            'isAntiAlias': true,
          },
          {'type': 'image', 'variant': 'file', 'file': '/tmp/a.png'},
          {
            'type': 'image',
            'variant': 'network',
            'src': 'https://cdn.example.com/a.png',
            'headers': {'Authorization': 'x'},
            'cacheWidth': 100,
            'slots': {
              'error': {'type': 'sizedBox'},
            },
          },
        ],
      });
      final images = all<Image>(tester);
      final memory = images[0];
      expect((memory.image as MemoryImage).scale, 2);
      expect((memory.image as MemoryImage).bytes, hasLength(greaterThan(8)));
      expect(memory.repeat, ImageRepeat.repeatX);
      expect(memory.centerSlice, const Rect.fromLTRB(0, 0, 1, 1));
      expect(memory.filterQuality, FilterQuality.none);
      expect(memory.colorBlendMode, BlendMode.srcIn);
      expect(memory.matchTextDirection, isTrue);
      expect(memory.gaplessPlayback, isTrue);
      expect(memory.isAntiAlias, isTrue);
      expect(images[1].image, isA<FileImage>());
      final network = images[2].image as ResizeImage;
      expect(network.width, 100);
      expect((network.imageProvider as NetworkImage).headers, {
        'Authorization': 'x',
      });
    },
  );

  testWidgets('image: the frame and loading templates wrap the image', (
    tester,
  ) async {
    await plain(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'image',
          'variant': 'memory',
          'bytes': _png,
          'slots': {
            'frame': {
              'type': 'column',
              'children': [
                {'type': 'text', 'if': 'frame == null', 'data': 'waiting'},
                {'type': 'builderChild'},
              ],
            },
          },
        },
        {
          'type': 'image',
          'variant': 'network',
          'src': 'https://cdn.example.com/a.png',
          'slots': {
            'loading': {
              'type': 'column',
              'children': [
                {
                  'type': 'text',
                  'if': 'loadingProgress == null',
                  'data': 'loaded',
                },
                {'type': 'builderChild'},
              ],
            },
            'error': {'type': 'sizedBox'},
          },
        },
      ],
    });
    final images = all<Image>(tester);
    expect(images[0].frameBuilder, isNotNull);
    expect(images[0].loadingBuilder, isNull);
    expect(images[1].loadingBuilder, isNotNull);
    expect(find.text('waiting'), findsOneWidget);
    expect(find.byType(RawImage), findsNWidgets(2));
  });
}
