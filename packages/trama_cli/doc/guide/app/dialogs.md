<!-- Generated from https://trama.arvidev.com/docs/app/dialogs/; edit the site. -->

# Dialogs and sheets

A dialog or a sheet can show a node of the screen, a whole trama screen or a page of the app. The value it pops comes back to who opened it.

Screens go in the folder of the screens; app code goes in `lib/` of the app (`app/lib/` with good practices).

## From a screen

A picker as a screen of its own:

`foo_picker_screen.dart`:

```dart
import 'package:trama/widgets.dart';

final class FooPickerScreen extends Screen {
  FooPickerScreen() : super('foo/picker');

  @override
  Widget build() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      ListTile(title: const Text('Small'), onTap: Do.pop(const .literal('S'))),
      ListTile(title: const Text('Large'), onTap: Do.pop(const .literal('L'))),
    ],
  );
}
```

Another screen opens it in a bottom sheet and keeps the choice:

`foo_sheet_screen.dart`:

```dart
import 'package:trama/widgets.dart';

import 'foo_picker_screen.dart';

final class FooSheetScreen extends Screen {
  FooSheetScreen() : super('foo/sheet');

  late final size = state<String?>('size', null);
  late final choice = local<String?>('choice');

  @override
  Widget build() => Column(
    children: [
      Text('Size: ${size.orElse(const .literal('none'))}'),
      FilledButton(
        onPressed: Do.showModalBottomSheet(
          screen: FooPickerScreen(),
          into: choice,
        ).then(Do.when(choice.isNotNull, then: size.set(choice))),
        child: const Text('Choose a size'),
      ),
    ],
  );
}
```

| Content | State |
| --- | --- |
| `child:` or `builder:` | a node of this screen: it reads and writes the state of this screen |
| `screen:` + `params:` | another screen, with its own state |
| `routeName:` + `arguments:` | a page of the app |

The Material ones (`Do.showDialog`, `Do.showModalBottomSheet`, the snack bars and the pickers) need `materialComponents`; `Do.showGeneralDialog` works with any builders. The list is in [Built-in components and actions](https://trama.arvidev.com/docs/screens/built-in/).

## From the app

```dart
final size = await presentTramaScreen(context, 'modalBottomSheet', 'foo/picker');
```

The type is the name of a presenter: `generalDialog`, `dialog`, `modalBottomSheet`, or one of your design system registered with `registry.presenter(name, ...)`.

## Next

[Contracts](https://trama.arvidev.com/docs/app/contracts/)

Source: https://trama.arvidev.com/docs/app/dialogs/
