<!-- Generated from https://trama.arvidev.com/docs/app/actions/; edit the site. -->

# An action of your own

An action of your own is code of your app that the screens call by name: show a toast, open the camera, log an event.

Screens go in the folder of the screens; app code goes in `lib/` of the app (`app/lib/` with good practices).

## 1. The contract

`ShowFooToast` extends `TramaAction`: `name` is the name in the JSON, `fromJson` reads the arguments with an `ArgsReader`, `encode` writes them with an `ArgsWriter`. The catalog lists it with `actionSpecOf(ShowFooToast.fromJson)`.

`foo_contracts.dart`:

```dart
/// Shows a short message; the app does it.
final class ShowFooToast extends TramaAction {
  ShowFooToast({required this.message});

  factory ShowFooToast.fromJson(ArgsReader r) =>
      ShowFooToast(message: r.requireText('message'));

  final String message;

  @override
  String get name => 'foo.toast';

  @override
  void encode(ArgsWriter w) => w.text('message', message);
}
```

## 2. A screen uses it

Like any action, alone or chained: `count.set(const .literal(0)).then(ShowFooToast(message: 'All read'))`, in the screen of [A component of your own](https://trama.arvidev.com/docs/app/components/).

## 3. The app runs it

`show_foo_toast_handler.dart`:

```dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'contracts/foo_contracts.dart';

/// Runs ShowFooToast: a snack bar of the app.
final class ShowFooToastHandler extends TramaActionHandler<ShowFooToast> {
  const ShowFooToastHandler();

  @override
  Object? handle(ShowFooToast action, ActionCall call) {
    final context = call.buildContext;
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(action.message)));
    }
    return null;
  }
}
```

`call.buildContext` is the context of the node that fired the action. What `handle` returns goes to the `into` of the step, so an action can give a value back to the screen.

## 4. The app registers it

```dart
TramaWidgets()
  ..use(materialComponents)
  ..handler(ShowFooToast.fromJson, const ShowFooToastHandler())
```

## Next

[Services](https://trama.arvidev.com/docs/app/services/)

Source: https://trama.arvidev.com/docs/app/actions/
