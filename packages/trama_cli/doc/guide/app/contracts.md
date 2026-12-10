<!-- Generated from https://trama.arvidev.com/docs/app/contracts/; edit the site. -->

# Contracts

Until now the screens used only what trama brings. A contract is how a screen uses something of **your app**: a component drawn by your widget, an action run by your code, a service of your backend.

## Why contracts exist

The screens never import Flutter and the app never imports the screens. Something in between has to say, in pure Dart, what the app offers: the name of each thing, its props and their types. That is the contract. Both sides import it:

- the screens write the contract classes, and the export checks each use against them;
- the app pairs each contract with the Flutter code that draws or runs it;
- each exported screen lists the contracts it requires, so an app that lacks one does not open it.

## When you need them

| The screen needs | Contract | Page |
| --- | --- | --- |
| only built-in components and actions | none | [Built-in components and actions](https://trama.arvidev.com/docs/screens/built-in/) |
| a widget of the app | `TramaWidget` | [A component of your own](https://trama.arvidev.com/docs/app/components/) |
| code of the app to run | `TramaAction` | [An action of your own](https://trama.arvidev.com/docs/app/actions/) |
| data from a backend | `ServiceSpec` | [Services](https://trama.arvidev.com/docs/app/services/) |

## Where they live

**Quick:**

A folder of the app, next to the screens: `lib/contracts/`. The screens import it with a relative path; the app imports it too.

```bash
mkdir lib/contracts
```

> **The same rule as the screens:** `lib/contracts/` never imports Flutter: the export runs it on the Dart VM.

**Good practices:**

A pure Dart package of its own, `contracts/`, next to `app/` and `screens/`. Both depend on it; the app still does not depend on the screens.

`contracts/pubspec.yaml`:

```yaml
name: foo_contracts
publish_to: none

environment:
  sdk: ^3.14.0
```

```bash
cd contracts
dart pub add trama
cd ../screens
dart pub add 'foo_contracts:{"path":"../contracts"}'
cd ../app
flutter pub add 'foo_contracts:{"path":"../contracts"}'
cd ..
```

```text
foo/
  app/          base_app      depends on foo_contracts
  contracts/    contracts     pure Dart
  screens/      base_sdui     depends on foo_contracts
```

## The catalog

A `TramaCatalog` lists the contracts; the module returns it in `catalog`, and the export rejects a screen that uses something outside it. The built-in components are always in it. The next three pages fill this file:

`foo_contracts.dart`:

```dart
import 'package:trama/widgets.dart';

/// A badge with a count, drawn by the app.
final class FooBadge extends TramaWidget {
  const FooBadge({super.key, required this.count, this.label, this.onTap});

  factory FooBadge.fromJson(NodeReader r) => FooBadge(
    count: r.require<int>('count', PropType.integer),
    label: r.text('label'),
    onTap: r.event('tap'),
  );

  final Value<int> count; // a value: a state, an item field or .literal(3)
  final String? label; // a text: 'New' or '$count new'
  final Action? onTap; // an event: any action

  @override
  String get type => 'foo.badge';

  @override
  void encode(NodeWriter w) => w
    ..value('count', count)
    ..text('label', label)
    ..event('tap', onTap);
}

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

/// The API of the app, called by the screens by name.
const fooApi = ServiceSpec('foo.api');

/// What the screens may use besides what trama brings.
final fooCatalog = TramaCatalog(
  components: [specOf(FooBadge.fromJson)],
  actions: [actionSpecOf(ShowFooToast.fromJson)],
  services: const [fooApi],
);
```

`foo_module.dart`:

```dart
@override
TramaCatalog get catalog => fooCatalog;
```

## Next

[A component of your own](https://trama.arvidev.com/docs/app/components/)

Source: https://trama.arvidev.com/docs/app/contracts/
