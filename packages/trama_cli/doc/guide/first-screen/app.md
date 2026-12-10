<!-- Generated from https://trama.arvidev.com/docs/first-screen/app/; edit the site. -->

# Configure the app

The app needs three things: a `TramaFlutter` that knows what to draw and where the files are, a `TramaScope` above the app and a `TramaScreen` where the screen shows. This page is the same for both ways; with good practices it happens in `app/`.

`lib/main.dart`:

```dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

void main() {
  final trama = TramaFlutter(
    registry: (TramaWidgets()..use(materialComponents)).freeze(),
    remote: const AssetSource('assets/trama'),
  );
  runApp(TramaScope(trama: trama, child: const FooApp()));
}

class FooApp extends StatelessWidget {
  const FooApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
    home: Scaffold(body: SafeArea(child: TramaScreen('foo/home'))),
  );
}
```

| Code | What it does |
| --- | --- |
| `TramaWidgets()..use(materialComponents)` | What the app can draw. `materialComponents` registers a Material builder for each built-in component; `freeze()` closes the registry. |
| `AssetSource('assets/trama')` | Where the files come from: the folder of the export, inside the assets. |
| `TramaScope` | Puts trama above the app, so every route finds it. |
| `TramaScreen('foo/home')` | A widget that loads the screen by id and draws it. It goes wherever a widget fits. |

`TramaFlutter` is an immutable object built once. There is no global: widgets find it with `TramaScope.of(context)`.

## Next

[Run and change the screen](https://trama.arvidev.com/docs/first-screen/run/)

Source: https://trama.arvidev.com/docs/first-screen/app/
