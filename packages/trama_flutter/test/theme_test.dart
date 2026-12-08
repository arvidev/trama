import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama_flutter/trama_flutter.dart';

void main() {
  group('TramaStyle semantic tokens', () {
    test('color resolves hex and @token maps', () {
      const tokens = {
        'primary': Color(0xFF1565C0),
        'brand.accent': Color(0xFF00897B),
      };

      expect(TramaStyle.color('#FF0000'), const Color(0xFFFF0000));
      expect(TramaStyle.color('#80FF0000'), const Color(0x80FF0000));
      expect(
        TramaStyle.color('@primary', tokens: tokens),
        const Color(0xFF1565C0),
      );
      expect(
        TramaStyle.color('@brand.accent', tokens: tokens),
        const Color(0xFF00897B),
      );
      expect(TramaStyle.color('@unknown', tokens: tokens), isNull);
      expect(TramaStyle.color('@primary'), isNull);
      expect(TramaStyle.color(42), isNull);
    });
  });

  group('TramaStyle.textInputFormatters', () {
    test('skips the patterns that can backtrack without end', () {
      final formatters = TramaStyle.textInputFormatters([
        {'type': 'allow', 'pattern': r'^(a+)+$'},
        {'type': 'deny', 'pattern': r'(a|ab)*c'},
        {'type': 'allow', 'pattern': '[0-9.]'},
      ])!;
      expect(formatters, hasLength(1));
      final allow = formatters.single as FilteringTextInputFormatter;
      expect(allow.filterPattern, isA<RegExp>());
      expect((allow.filterPattern as RegExp).pattern, '[0-9.]');
      final watch = Stopwatch()..start();
      final value = allow.formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(text: '${'a' * 40}!'),
      );
      expect(value.text, isEmpty);
      expect(watch.elapsedMilliseconds, lessThan(1000));
    });
  });

  group('TramaStyle: block 2 values', () {
    test('matrix4, rect, relativeRect, physics, cache and scale', () {
      final identity = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1];
      expect(TramaStyle.matrix4(identity), Matrix4.identity());
      expect(TramaStyle.matrix4([1, 2]), isNull);
      expect(
        TramaStyle.rect([1, 2, 11, 22]),
        const Rect.fromLTRB(1, 2, 11, 22),
      );
      expect(
        TramaStyle.relativeRect([1, 2, 3, 4]),
        const RelativeRect.fromLTRB(1, 2, 3, 4),
      );
      expect(TramaStyle.rect('x'), isNull);
      expect(
        TramaStyle.scrollPhysics('neverScrollable'),
        isA<NeverScrollableScrollPhysics>(),
      );
      expect(
        TramaStyle.scrollPhysics('bouncing'),
        isA<BouncingScrollPhysics>(),
      );
      expect(TramaStyle.scrollPhysics('nope'), isNull);
      expect(
        TramaStyle.scrollCacheExtent(250),
        const ScrollCacheExtent.pixels(250),
      );
      expect(
        TramaStyle.scrollCacheExtent({'viewport': 1.5}),
        const ScrollCacheExtent.viewport(1.5),
      );
      expect(TramaStyle.textScaler(1.5), const TextScaler.linear(1.5));
      expect(TramaStyle.bytes('AAEC'), [0, 1, 2]);
      expect(TramaStyle.bytes('%%%'), isNull);
    });

    test('strutStyle, textHeightBehavior e gridDelegate', () {
      final strut = TramaStyle.strutStyle({
        'fontSize': 14,
        'height': 1.5,
        'fontWeight': 'bold',
        'forceStrutHeight': true,
      })!;
      expect(strut.fontSize, 14);
      expect(strut.height, 1.5);
      expect(strut.fontWeight, FontWeight.bold);
      expect(strut.forceStrutHeight, isTrue);
      expect(
        TramaStyle.textHeightBehavior({
          'applyHeightToFirstAscent': false,
          'leadingDistribution': 'even',
        }),
        const TextHeightBehavior(
          applyHeightToFirstAscent: false,
          leadingDistribution: TextLeadingDistribution.even,
        ),
      );
      final count = TramaStyle.gridDelegate({
        'crossAxisCount': 3,
        'mainAxisSpacing': 4,
      }) as SliverGridDelegateWithFixedCrossAxisCount;
      expect(count.crossAxisCount, 3);
      expect(count.mainAxisSpacing, 4);
      final extent = TramaStyle.gridDelegate({
        'maxCrossAxisExtent': 180,
        'childAspectRatio': 0.5,
      }) as SliverGridDelegateWithMaxCrossAxisExtent;
      expect(extent.maxCrossAxisExtent, 180);
      expect(extent.childAspectRatio, 0.5);
      expect(TramaStyle.gridDelegate({'mainAxisSpacing': 4}), isNull);
    });

    testWidgets('shadows reads colors from the theme', (tester) async {
      late List<Shadow>? shadows;
      await tester.pumpWidget(
        TramaTheme(
          colors: const {'shade': Color(0xFF112233)},
          child: Builder(
            builder: (context) {
              shadows = TramaValues(context).shadows([
                {
                  'color': '@shade',
                  'offset': [1, 2],
                  'blurRadius': 3,
                },
              ]);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(shadows, const [
        Shadow(color: Color(0xFF112233), offset: Offset(1, 2), blurRadius: 3),
      ]);
    });
  });

  group('TramaStyle: block 5 values', () {
    test('animationStyle', () {
      expect(
        TramaStyle.animationStyle('noAnimation'),
        AnimationStyle.noAnimation,
      );
      final style = TramaStyle.animationStyle({
        'duration': 300,
        'reverseDuration': 100,
        'curve': 'easeOut',
        'reverseCurve': 'easeIn',
      })!;
      expect(style.duration, const Duration(milliseconds: 300));
      expect(style.reverseDuration, const Duration(milliseconds: 100));
      expect(style.curve, Curves.easeOut);
      expect(style.reverseCurve, Curves.easeIn);
      expect(TramaStyle.animationStyle('slow'), isNull);
    });

    testWidgets(
      'iconTheme and systemUiOverlayStyle read colors from the theme',
      (
        tester,
      ) async {
        late IconThemeData? icons;
        late SystemUiOverlayStyle? light;
        late SystemUiOverlayStyle? custom;
        await tester.pumpWidget(
          TramaTheme(
            colors: const {'ink': Color(0xFF112233)},
            child: Builder(
              builder: (context) {
                final values = TramaValues(context);
                icons = values.iconTheme({
                  'color': '@ink',
                  'size': 20,
                  'opacity': 0.5,
                  'fill': 1,
                  'applyTextScaling': true,
                });
                light = values.systemUiOverlayStyle('light');
                custom = values.systemUiOverlayStyle({
                  'statusBarColor': '@ink',
                  'statusBarIconBrightness': 'light',
                  'systemNavigationBarContrastEnforced': false,
                });
                return const SizedBox();
              },
            ),
          ),
        );
        expect(icons!.color, const Color(0xFF112233));
        expect(icons!.size, 20);
        expect(icons!.opacity, 0.5);
        expect(icons!.fill, 1);
        expect(icons!.applyTextScaling, isTrue);
        expect(light, SystemUiOverlayStyle.light);
        expect(custom!.statusBarColor, const Color(0xFF112233));
        expect(custom!.statusBarIconBrightness, Brightness.light);
        expect(custom!.systemNavigationBarContrastEnforced, isFalse);
      },
    );
  });

  group('TramaTheme', () {
    testWidgets('colorOf and textStyleOf prefer TramaTheme over fallback', (
      tester,
    ) async {
      Color? primary;
      Color? secondary;
      Color? hex;
      TextStyle? headline;
      TextStyle? fallbackStyle;

      await tester.pumpWidget(
        TramaTheme(
          colors: const {'primary': Color(0xFF112233)},
          textStyles: const {
            'headlineMedium': TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
            ),
          },
          child: Builder(
            builder: (context) {
              primary = TramaStyle.colorOf(
                context,
                '@primary',
                fallback: const {
                  'primary': Color(0xFF999999),
                  'secondary': Color(0xFF445566),
                },
              );
              secondary = TramaStyle.colorOf(
                context,
                '@secondary',
                fallback: const {'secondary': Color(0xFF445566)},
              );
              hex = TramaStyle.colorOf(context, '#AABBCC');
              headline = TramaStyle.textStyleOf(
                context,
                'headlineMedium',
                fallback: const {'headlineMedium': TextStyle(fontSize: 12)},
              );
              fallbackStyle = TramaStyle.textStyleOf(
                context,
                '@bodyLarge',
                fallback: const {'bodyLarge': TextStyle(fontSize: 16)},
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(primary, const Color(0xFF112233));
      expect(secondary, const Color(0xFF445566));
      expect(hex, const Color(0xFFAABBCC));
      expect(headline?.fontSize, 30);
      expect(fallbackStyle?.fontSize, 16);
    });

    testWidgets(
      'of throws when no TramaTheme is above and maybeOf returns null',
      (
        tester,
      ) async {
        TramaTheme? found;
        Object? caught;

        await tester.pumpWidget(
          Builder(
            builder: (context) {
              found = TramaTheme.maybeOf(context);
              try {
                TramaTheme.of(context);
              } catch (error) {
                caught = error;
              }
              return const SizedBox.shrink();
            },
          ),
        );

        expect(found, isNull);
        expect(caught, isA<FlutterError>());
      },
    );

    testWidgets('rebuilds dependents only when tokens change', (tester) async {
      var builds = 0;
      const consumer = _ThemeConsumer();
      _ThemeConsumer.onBuild = () => builds++;
      addTearDown(() => _ThemeConsumer.onBuild = null);

      Widget buildApp(Color color) => TramaTheme(
        colors: {'primary': color},
        child: consumer,
      );

      await tester.pumpWidget(buildApp(const Color(0xFF111111)));
      expect(builds, 1);

      await tester.pumpWidget(buildApp(const Color(0xFF111111)));
      expect(builds, 1);

      await tester.pumpWidget(buildApp(const Color(0xFF222222)));
      expect(builds, 2);
    });
  });
}

class _ThemeConsumer extends StatelessWidget {
  const _ThemeConsumer();

  static VoidCallback? onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild?.call();
    final resolved = TramaTheme.of(context).color('@primary');
    return ColoredBox(color: resolved ?? const Color(0xFF000000));
  }
}
