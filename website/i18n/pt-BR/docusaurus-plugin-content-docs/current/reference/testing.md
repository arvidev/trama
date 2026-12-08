---
title: Testes
description: Teste se um módulo exporta, uma tela sem Flutter, uma tela em um widget test, um fragmento de uma página real, as capacidades do app e a tela de atualização.
---

# Testes

O trama não tem framework de testes próprio. As telas são testadas com
`package:test` (Dart puro, no pacote de telas) e `flutter_test` (no app),
com fakes no lugar do que sai do app: a rede, o navigator, a CDN, o disco.

## O que há para usar {#what-there-is-to-use}

| Peça | Biblioteca | Para |
|---|---|---|
| `planModule`, `TestModule` | `package:trama/export.dart`, `package:trama/testing.dart` | a exportação de um módulo (ou de uma tela) em memória |
| `TramaSession` | `package:trama/trama.dart` | uma tela rodando sem Flutter: `start`, `read`, `write`, `handle`, `dispatch`, `run` |
| `FakeService` | `package:trama/testing.dart` | respostas programadas por método e caminho (`replyJson`, `fail`, `answer`, `delay`); registra `requests` |
| `FakeNavigator` | `package:trama/testing.dart` | `results[target]` é o que um push devolve; registra `pushed` e `popped` |
| `RecordingObserver` | `package:trama/testing.dart` | toda escrita de estado, ação, requisição e erro, em ordem |
| `MapSource`, `MemoryStorage` | `package:trama/testing.dart` | a CDN e o disco em memória |
| `pumpTramaScreen`, `TramaTester` | `package:trama_flutter/testing.dart` | uma tela em um widget test: `read`, `write`, `tap`, `enterText`, `settle` |

## 1. O módulo exporta {#1-the-module-exports}

`trama create` escreve este teste. Ele planeja a exportação em memória e
falha em qualquer diagnóstico:

```dart
import 'package:test/test.dart';
import 'package:trama/export.dart' show planModule;

void main() {
  test('the module exports every screen without problems', () {
    final plan = planModule(ShopModule());
    expect(plan.diagnostics, isEmpty, reason: plan.diagnostics.join('\n'));
  });
}
```

`plan.manifest`, `plan.screens` e `plan.files` guardam o que a exportação
escreveria. Para planejar uma tela sozinha:
`planModule(TestModule('shop', [CounterScreen()]))`.

## 2. Uma tela sem Flutter {#2-a-screen-without-flutter}

Abra o documento em uma `TramaSession` cujo app é feito de fakes. Registre
o que a tela usa, rode `onInit` com `start`, dispare eventos e leia o
estado:

```dart
test('the button greets the name typed in the field', () async {
  final observer = RecordingObserver();
  final registry = (TramaRegistry<void>()
        ..handler(ShowToast.fromJson, const NoToast())
        ..observer(observer))
      .freeze();
  final session = TramaSession(
    document: TramaDocument.parse(HomeScreen().toJson()),
    actions: registry.actions,
    extensions: registry.extensions,
  );
  await session.start();

  session.write('name', 'Ada');
  TramaNode? button;
  session.document.root.visit((node) {
    if (node.id == 'greet') button = node;
  });
  await session.handle(button!.on['pressed']!, TramaSession.rootScope);

  final toast = observer.of<ActionStarted>().single;
  expect(toast.name, 'shop.toast');
  expect(toast.args, {'message': 'Hello, Ada!'});
});

/// Runs `shop.toast` without showing anything.
final class NoToast extends TramaActionHandler<ShowToast> {
  const NoToast();

  @override
  Object? handle(ShowToast action, ActionCall call) => null;
}
```

Para uma tela que chama um serviço, registre um `FakeService`:

```dart
final api = FakeService()
  ..replyJson('GET', '/products', 503, {'message': 'down'});
final registry = (TramaRegistry<void>()
      ..use(coreFunctions)
      ..use(sdkActions)
      ..service(shopApi, api))
    .freeze();
```

Depois `api.requestsTo('GET', '/products')` lista o que a tela pediu.

Uma tela com ações Material (`Do.showDialog`, os seletores) adiciona
`..use(materialPresentations)` de `package:trama/testing.dart`. Cada uma
chega ao `FakeNavigator` como uma apresentação do seu tipo, respondida
como um push:

```dart
navigator
  ..answer('dialog', (_) => true) // the user confirms
  ..answer('datePicker', (_) => '2026-12-24');
```

Para `debounce` e atrasos, rode o teste com um relógio falso usando
[`fake_async`](https://pub.dev/packages/fake_async).

## 3. Uma tela em um widget test {#3-a-screen-in-a-widget-test}

`pumpTramaScreen` mostra uma tela com os componentes que você passa e
serviços falsos, e devolve um `TramaTester`:

```dart
testWidgets('the cart shows the total', (tester) async {
  final api = FakeService()..replyJson('GET', '/cart', 200, {'total': 12});
  final screen = await pumpTramaScreen(
    tester,
    CartScreen(),
    components: materialComponents,
    services: {shopApi: api},
    setup: (registry) => registry.node(Rating.fromJson, const RatingBuilder()),
    app: (screen) => MaterialApp(home: Scaffold(body: screen)),
  );

  expect(screen.read('cart.total'), 12);
  await screen.tap('checkout');
  expect(screen.navigator!.pushed, ['shop/checkout']);
});
```

`screen.settle()` avança os frames até não haver frame agendado nem
requisição pendente de seus serviços falsos. `screen.enterText(id, text)`,
`screen.dispatch(event)`, `screen.loadMore(feed)` e `screen.errors`
cobrem o resto.

Para achar um item de uma lista, dê uma `Key` ao nó dentro do `ForEach` e
um `key:` ao `ForEach`. Cada item é um widget com a chave
`<id>/<item key>`:

```dart
await tester.tap(find.byKey(const ValueKey('product/p07')));
```

## 4. O app inteiro {#4-the-whole-app}

Monte a raiz de composição real e troque só o que sai do app. O
`buildTrama()` que o `trama create` escreve recebe o serviço como
parâmetro para isso:

```dart
testWidgets('the home screen greets the user', (tester) async {
  final api = FakeService()..replyJson('GET', '/products', 200, []);
  await tester.pumpWidget(App(trama: buildTrama(api: api)));
  await tester.pumpAndSettle();

  await tester.enterText(find.byKey(const ValueKey('name')), 'Ada');
  await tester.pumpAndSettle();
  expect(find.text('Hello, Ada!'), findsOneWidget);
});
```

Um fragmento de uma página real é alcançado com `TramaTester.of`, a partir
de qualquer widget dentro dele:

```dart
final items = TramaTester.of(tester, find.byKey(const ValueKey('add')));
await items.tap('add');
expect(items.read('cart.count'), 1);
expect(items.eventNames, ['cart.changed']);
```

## 5. As capacidades do app {#5-the-capabilities-of-the-app}

O que um build do app abre é `registry.capabilities`.
`trama capabilities` o escreve em `capabilities/<version>.json`. Um teste
seu pode fazer o mesmo:

```dart
test('writes the capabilities of the app', () {
  final capabilities = buildTrama().registry.capabilities;
  File('capabilities/app.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(capabilities.toJson()),
    );
});
```

Mantenha um arquivo por versão do app que você ainda serve e passe-os à
exportação (`--keep-for` e `--require-compatible`). Veja
[Estratégias de compatibilidade](./compatibility.md#compatibility-strategies).

## 6. Pedir uma atualização {#6-asking-for-an-update}

Quando nenhuma versão de uma tela abre neste app e não há cópia embutida,
o carregamento falha com um `TramaLoadError` do tipo `ErrorKind.version`.
O seu `missing` lista o que falta ao app. Teste a tela que o app mostra
nesse caso:

```dart
testWidgets('an app without shop.rating asks for an update', (tester) async {
  final errors = <TramaError>[];
  final trama = TramaFlutter(
    registry: (TramaWidgets()..use(materialComponents)).freeze(),
    remote: MapSource(files),
    onError: errors.add,
  );
  await tester.pumpWidget(
    TramaScope(
      trama: trama,
      child: MaterialApp(
        home: TramaScreen(
          'shop/product',
          errorBuilder: (context, error) => const Text('Update the app'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  final error = errors.single as TramaLoadError;
  expect(error.kind, ErrorKind.version);
  expect(error.missing, ['component shop.rating v1']);
  expect(find.text('Update the app'), findsOneWidget);
});
```
