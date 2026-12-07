---
title: Testes
description: Receitas para testar telas trama sem Flutter, telas no app, páginas híbridas, as capabilities do app e a tela de atualização.
---

# Testes

O trama não tem framework de teste próprio. Telas se testam com
[`package:test`](https://pub.dev/packages/test) (Dart puro, no pacote das
telas) e `flutter_test` (no app), com os fakes de
`package:trama/testing.dart` no lugar do que sai do app: a rede, o
navegador, a CDN, o disco.

Cada receita abaixo é um teste que roda no CI deste repositório, sobre o
[app de exemplo](https://github.com/arvidev/trama/tree/main/packages/trama_flutter/example); cada seção aponta para ele. Copie o que
precisar para o seu projeto: os ajudantes são poucas linhas de código seu,
não API.

## O que há para usar {#what-there-is-to-use}

| Peça | Biblioteca | Para quê |
|---|---|---|
| `FakeService` | `package:trama/testing.dart` | Respostas programadas por método e caminho (`replyJson`, `fail`, `answer`), com `delay`; grava `requests` e `cancelled`; `inFlight` conta as requisições ainda sendo respondidas |
| `FakeNavigator` | `package:trama/testing.dart` | `results[alvo]` é o que um `push` daquela tela ou rota devolve; grava `requests`, `pushed` e `popped` |
| `RecordingObserver` | `package:trama/testing.dart` | Cada escrita de estado, ação, requisição e erro, em ordem (`of<StateChanged>()`) |
| `MapSource`, `MemoryStorage` | `package:trama/testing.dart` | A CDN e o disco em memória |
| `TramaSession` | `package:trama/trama.dart` | Abre um documento sem Flutter: `start`, `read`, `write`, `handle`, `dispatch`, `run` |
| `TramaController` | `package:trama_flutter` | A tela rodando no app: `read`, `write`, `watch`, `events`, `dispatch`, `call` |
| `ExportPlanner` | `package:trama/export.dart` | Confere num teste que as telas exportam sem diagnóstico |

Os mesmos fakes estão em `package:trama_core/testing.dart`; um pacote de
telas já depende do `trama`, então `package:trama/testing.dart` não pede
nada a mais no `pubspec.yaml`.

## 1. Uma tela sem Flutter {#1-a-screen-without-flutter}

No pacote das telas, abra a tela numa `TramaSession` cujo app é feito de
fakes: registre o serviço, as funções e as ações que a tela usa, rode o
`on.init` com `start`, dispare eventos e leia o estado.

```yaml
# screens/pubspec.yaml
dev_dependencies:
  fake_async: ^1.3.0 # só para debounce e atrasos
  test: ^1.25.0
```

```dart
final class OpenedScreen {
  OpenedScreen(Screen screen, {Map<String, Object?> params = const {}}) {
    final registry = (TramaRegistry<void>()
          ..use(coreFunctions)
          ..use(sdkActions)
          ..service(shopApi, api)
          ..function(FunctionDefinition(formatMoney, (args) => '\$${args.first}'))
          ..action(ActionDefinition(showToast, (call) {
            toasts.add(call.string('message'));
            return null;
          }))
          ..observer(observer))
        .freeze();
    session = TramaSession(
      document: TramaDocument.parse(screen.toJson()),
      params: params,
      functions: registry.functions,
      actions: registry.actions,
      extensions: registry.extensions,
      onError: errors.add,
    );
  }

  final api = FakeService();
  final navigator = FakeNavigator();
  final observer = RecordingObserver();
  final toasts = <String?>[];
  final errors = <TramaError>[];
  late final TramaSession session;

  Future<void> start() => session.start(context: navigator.context);

  /// Dispara [event] do nó com a chave [key], como um toque faria.
  Future<void> fire(String key, String event, [Object? data]) {
    TramaNode? found;
    session.document.root.visit((node) {
      if (node.id == key) found = node;
    });
    return session.handle(
      found!.on[event]!,
      TramaSession.rootScope.child({'event': data}),
      context: navigator.context,
    );
  }
}
```

O `init`, e um 503 que a tela trata com `onError`:

```dart
test('a 503 shows the message and stops loading', () async {
  final screen = OpenedScreen(catalog.screen);
  screen.api.replyJson('GET', '/products', 503, {'message': 'down'});

  await screen.start();

  expect(screen.session.read('failure'), 'Could not load products (http 503)');
  expect(screen.session.read('loading'), isFalse);
  expect(screen.errors, isEmpty);
});
```

Uma tela com ações Material (`Do.showDialog`, `Do.showModalBottomSheet`,
`Do.showSnackBar`, os seletores) precisa delas no registry do teste:
`..use(materialPresentations)` de `package:trama/testing.dart`. Cada uma
chega ao `FakeNavigator` como uma apresentação do seu tipo (`dialog`,
`adaptiveDialog`, `modalBottomSheet`, `snackBar`, `datePicker`,
`dateRangePicker`, `timePicker`), respondida como um push:

```dart
screen.navigator
  ..answer('dialog', (_) => true)          // o usuário confirma
  ..answer('datePicker', (_) => '2026-12-24');
```

Um resultado voltando da navegação: `FakeNavigator.results` é o que a tela
ou rota aberta devolve no `pop`.

```dart
test('the step picked in a native page comes back', () async {
  final screen = OpenedScreen(counter.screen);
  screen.navigator.results['/step'] = 5;

  await screen.fire('pick-step', 'pressed');

  expect(screen.navigator.pushed, ['/step']);
  expect(screen.session.read('step'), 5);
});
```

`debounce` e atrasos num relógio falso, com
[`fake_async`](https://pub.dev/packages/fake_async):

```dart
test('typing in the search asks once, after the debounce', () {
  fakeAsync((async) {
    final screen = OpenedScreen(catalog.screen);
    screen.api.replyJson('GET', '/products', 200, []);
    unawaited(screen.start());
    async.flushMicrotasks();

    for (final text in ['t', 'te', 'tea']) {
      screen.session.write('query', text);
      unawaited(screen.fire('search', 'changed', text));
      async.elapse(const Duration(milliseconds: 100));
    }
    async.elapse(const Duration(milliseconds: 200));

    final searches = screen.api.requestsTo('GET', '/products');
    expect(searches, hasLength(2)); // o init e uma busca
    expect(searches.last.query, {'q': 'tea'});
  });
});
```

O handler de um nó dentro de `ForEach` roda no escopo do seu item:
`node.repeat!.item` e `node.repeat!.index` são os nomes das variáveis
locais.

Teste: [`screens/test/session_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/screens/test/session_test.dart)
(também o item de um `ForEach`, um `pop` com valor, uma falha e o
`inFlight`). Que toda tela exporta sem diagnóstico:
[`screens/test/screens_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/screens/test/screens_test.dart).

## 2. Uma tela no app {#2-a-screen-in-the-app}

No app, bombeie a raiz de composição real do app e troque só o que sai
dele: o serviço por um `FakeService` e a CDN por um `MapSource` sobre os
arquivos exportados. O exemplo monta o seu `ShopHost` (registro,
middlewares, `TramaFlutter`) assim:

```dart
MapSource remoteFiles() => MapSource(diskFiles('assets/trama'));

ShopHost testHost({Duration latency = const Duration(milliseconds: 200)}) {
  final api = ShopApi(latency: latency); // responde por um FakeService
  _services.add(api.fake);
  return ShopHost(api: api, remote: remoteFiles(), bundled: bundledFiles());
}
```

Carregamento e requisições são assíncronos. Bombeie até não haver nada
agendado nem requisição dos fakes esperando:

```dart
Future<void> settle(WidgetTester tester) async {
  final end = tester.binding.clock.now().add(const Duration(minutes: 1));
  while (true) {
    await tester.pumpAndSettle();
    if (_services.every((service) => service.inFlight == 0)) return;
    if (tester.binding.clock.now().isAfter(end)) {
      throw TestFailure('the app did not settle: a request is still waiting');
    }
    await tester.pump(const Duration(milliseconds: 50));
  }
}
```

Aí um teste se lê como os passos do usuário:

```dart
testWidgets('the product screen returns the quantity to the catalog', (tester) async {
  final host = testHost();
  await tester.pumpWidget(ShopApp(host: host));
  await settle(tester);
  await tapText(tester, 'Catalog');

  await tapText(tester, 'Coffee beans');
  await tapText(tester, '+');
  await tapText(tester, 'Add to cart');

  expect(find.text('2 items in your cart'), findsOneWidget);
  expect(host.api.cart, {'p1': 2});
  expect(host.errors, isEmpty);
});
```

Para um documento que o teste já tem, pule o carregamento:
`TramaScreen.document(document)` debaixo de um `TramaScope`.

Para achar um item de uma lista, dê ao nó do `ForEach` uma `Key` e ao
`ForEach` um `key:`. Cada item é um widget com a chave `<id>/<chave do item>`:

```dart
ForEach(
  products,
  (item) => ProductCard(key: const Key('product'), title: item['name']),
  key: (item) => item['id'],
)

// no teste
await tester.tap(find.byKey(const ValueKey('product/p07')));
```

O export aceita essa `Key` enquanto nenhum passo mira o nó (um passo com
`target` nele não saberia qual item chamar).

Testes: [`test/support.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/support.dart) (os
ajudantes), [`test/flows_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/flows_test.dart)
(carregamento com cache e cópia empacotada, navegação, `fetch` com erros e
cancelamento, `debounce`, eventos, feeds) e
[`test/host_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/host_test.dart) (middlewares e
estado persistido).

## 3. Telas híbridas {#3-hybrid-screens}

| Caso | Como testar | Teste |
|---|---|---|
| Tela trama abre página Flutter | Tocar na tela trama; o roteador real do app abre a página; fechar com um valor e conferir o estado trama | `flow 2` em [`flows_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/flows_test.dart) |
| Página Flutter abre tela trama | Empilhar `TramaPage.route(...)` ou chamar `openTramaScreen(context, id)` na página, fechar a tela trama com `pop(valor)` e conferir o valor que o código Flutter recebeu | `flow 4` em [`flows_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/flows_test.dart) |
| Fragmento trama em página Flutter | Bombear a página real e pegar o `TramaController` do fragmento para ler o estado e ouvir os eventos | `the controller of a fragment...` em [`hybrid_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/hybrid_test.dart) |
| Widget Flutter em tela trama | O builder real do app roda (`shop.card`, um `hostSlot`); interagir com o widget e conferir o estado trama | `flow 3` e `flow 10` em [`flows_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/flows_test.dart), `the page fills the hostSlot...` em [`hybrid_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/hybrid_test.dart) |
| Fragmentos dividindo estado | Escrever num fragmento (ou no estado compartilhado, pelo Flutter) e conferir que o outro reconstruiu | `adding in the items fragment...` e `the native coupon field...` em [`hybrid_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/hybrid_test.dart) |

Uma página Flutter esperando uma tela trama:

```dart
final profile = tester.element(find.byKey(const Key('order')));
final result = openTramaScreen(profile, 'shop/counter');
await settle(tester);
await tapText(tester, '+1');
await tapText(tester, 'Done'); // a tela roda pop(count)
expect(await result, 1);
```

O controller de um fragmento da página real: o `TramaView` em volta de um
dos seus nós guarda o controller.

```dart
testWidgets('the controller of a fragment reads its state and hears its events', (tester) async {
  await tester.pumpWidget(TramaScope(
    trama: trama,
    child: const MaterialApp(home: CartPage()),
  ));
  await tester.pumpAndSettle();
  final items = tester
      .widget<TramaView>(find.ancestor(
        of: find.byKey(const Key('add-Coffee')),
        matching: find.byType(TramaView),
      ))
      .controller;
  final events = <TramaEvent>[];
  final subscription = items.events.listen(events.add);
  addTearDown(() => unawaited(subscription.cancel()));

  await tester.tap(find.byKey(const Key('add-Coffee')));
  await tester.pumpAndSettle();
  expect(items.read('cart'), {'count': 1, 'total': 12, 'coupon': ''});
  expect(items.watch('cart.count').value, 1);

  await tester.tap(find.byKey(const Key('checkout')));
  await tester.pumpAndSettle();
  expect(events.single.name, 'cart.checkout');
});
```

Cancele a assinatura sem esperar (`unawaited(...)`): dentro de
`testWidgets`, esperar o `cancel()` do stream `events` pode impedir o teste
de terminar.

## 4. O `capabilities.json` do app {#4-the-capabilitiesjson-of-the-app}

O que um build do app abre é `registry.capabilities`. Um teste grava isso,
e cada versão lançada guarda o arquivo dela:

```dart
test('writes the capabilities of the app', () {
  File('capabilities/app.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(ShopHost().registry.capabilities.toJson())}\n',
    );
});
```

Guarde um arquivo por versão do app ainda atendida
(`capabilities/app-3.1.json`, `capabilities/app-4.0.json`) e passe-os para
a exportação: `--keep-for
capabilities/app-3.1.json,capabilities/app-4.0.json --require-compatible`
guarda um candidato que cada versão abre e falha (código de saída 3) antes
que alguma delas perca uma tela. Veja as
[estratégias de compatibilidade](./compatibility.md#compatibility-strategies)
(em inglês).

Teste: [`test/capabilities_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/capabilities_test.dart).

## 5. Pedir atualização {#5-asking-for-an-update}

Quando nenhum candidato abre neste app e não há cópia empacotada, o
carregamento falha com um `TramaLoadError` de tipo `ErrorKind.version`,
cujo `missing` lista o que falta no app. O `errorBuilder` do app vira uma
tela de atualização:

```dart
Widget screenError(BuildContext context, Object error) => Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    if (error is TramaLoadError && error.kind == ErrorKind.version)
      const Text('Update the app to open this screen'),
    Text(error is TramaError ? error.message : '$error'),
  ],
);
```

```dart
testWidgets('nothing fits: a readable version error on screen', (tester) async {
  final host = testHost(withCard: false); // um app sem o shop.card
  await pumpShop(tester, host);

  final error = host.errors.single as TramaLoadError;
  expect(error.kind, ErrorKind.version);
  expect(error.missing, hasLength(1));
  expect(find.text('Update the app to open this screen'), findsOneWidget);
});
```

Teste: `flow 11` em [`flows_test.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/test/flows_test.dart); a
tela de erro é o `screenError` de
[`lib/shop/host.dart`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/example/lib/shop/host.dart).
