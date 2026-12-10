<!-- Generated from https://trama.arvidev.com/docs/app/theme/; edit the site. -->

# Theme

Screens name colors and text styles by token; the app says what each token is. Changing the theme changes every screen, with no new export.

Screens go in the folder of the screens; app code goes in `lib/` of the app (`app/lib/` with good practices).

`foo_themed_screen.dart`:

```dart
import 'package:trama/widgets.dart';

final class FooThemedScreen extends Screen {
  FooThemedScreen() : super('foo/themed');

  @override
  Widget build() => Column(
    children: [
      const Text(
        'Welcome',
        style: TextStyle.token(
          'headlineMedium',
          color: Color.token('brand.accent'),
        ),
      ),
      Container(width: 40, height: 40, color: const Color.token('primary')),
    ],
  );
}
```

- `Color.token('brand.accent')` is any name you choose.
- `TextStyle.token('headlineMedium', ...)` starts from a style of the `TextTheme` ( `displayLarge` to `labelSmall` ) and overrides the given fields. Another name fails the export.

## The app gives the tokens

```dart
TramaTheme(
  colors: {
    'brand.accent': Color(0xFF00897B),
    'primary': Color(0xFF1565C0),
  },
  textStyles: {
    'headlineMedium': TextStyle(fontSize: 40, fontWeight: FontWeight.w700),
  },
  child: TramaScreen('foo/themed'),
)
```

With `trama_components`, a token of `TramaTheme` wins over the role of the same name of the Material `ColorScheme` and `TextTheme`; a token it does not have comes from them. The builders of your components read the tokens with `TramaStyle.colorOf` and `TramaStyle.textStyleOf`.

## Next

[Shared and kept state](https://trama.arvidev.com/docs/app/shared-state/)

Source: https://trama.arvidev.com/docs/app/theme/
