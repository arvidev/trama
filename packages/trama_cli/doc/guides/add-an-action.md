---
title: Add an action
description: An action of your app in four steps, from the contract class to the screen that runs it.
---

# Add an action

**Goal:** screens can run `Share(text: ...)` and the app opens its share
sheet.

## 1. The class (contracts) {#1-the-class}

```dart
final class Share extends TramaAction {
  Share({required this.text});

  factory Share.fromJson(ArgsReader r) => Share(text: r.requireText('text'));

  final String text;

  @override
  String get name => 'shop.share';

  @override
  void encode(ArgsWriter w) => w.text('text', text);
}

final shopCatalog = TramaCatalog(actions: [actionSpecOf(Share.fromJson)]);
```

## 2. The handler (app) {#2-the-handler}

```dart
final class ShareHandler extends TramaActionHandler<Share> {
  const ShareHandler(this.share);

  final Future<bool> Function(String text) share; // your share plugin

  @override
  Future<Object?> handle(Share action, ActionCall call) async {
    if (call.isCancelled) return null;
    return share(action.text); // the value goes to `into:`
  }
}
```

The arguments arrive evaluated: `action.text` is the final text.
`call.buildContext` gives the context of the screen when you need one.

## 3. The registration (app) {#3-the-registration}

```dart
..handler(Share.fromJson, ShareHandler(shareText))
```

## 4. The use (screen) {#4-the-use}

```dart
final sent = local<bool?>('sent');

IconButton(
  icon: const Icon(Icons.share),
  onPressed: Share(text: 'Look at ${product['name']}')
      .into(sent)
      .onErrorDo(Do.nothing),
)
```

An action of the app is chained like any step: `then`, `onError`,
`whenComplete`, `into`. A handler that throws fails the step with
`e.type` `action`; throw an `ActionException` with your own `type` to
let screens tell errors apart (`e.isType('share_unavailable')`).

## Next {#next}

- `timeout` and `sensitive` on an action:
  [Actions](../reference/actions.md#timeouts-and-sensitive-data).
- The full picture: [Contracts](../reference/contracts.md).
