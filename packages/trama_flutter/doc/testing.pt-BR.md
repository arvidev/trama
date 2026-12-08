# Testar telas trama

[English](testing.md)

O guia de testes (uma tela sem Flutter, uma tela no app, páginas híbridas,
o `capabilities.json` do app, pedir atualização) fica no site da
documentação:
[trama.arvidev.com/pt-BR/docs/reference/testing](https://trama.arvidev.com/pt-BR/docs/reference/testing/).

Os apps em [`examples/`](../../../examples) do repositório têm testes
de widget que usam estes helpers.

## `package:trama_flutter/testing.dart`

Os ajudantes de teste de widget, para o `flutter test`. A biblioteca
reexporta os dublês de `package:trama_core/testing.dart` (`FakeService`,
`FakeNavigator`, `RecordingObserver`, `MemoryStorage`, `MapSource`).

| Ajudante | Faz |
|---|---|
| `pumpTramaScreen(tester, screen, components: ..., services: ...)` | Mostra um `TramaDocument`, o JSON dele ou uma instância de uma classe `Screen` da DSL (`OrdersScreen()`) com os componentes do app e serviços falsos, confere que é válido e deixa a tela começar. Navega com um `FakeNavigator` (ou pelas rotas de verdade com `fakeNavigator: false`) dentro de `app`, um `WidgetsApp` simples por padrão |
| `TramaTester.of(tester, finder)` | O fragmento trama de uma página Flutter de verdade, em volta do widget que o `finder` acha |
| `settle()` | Bombeia até não haver quadro agendado nem pedido dos serviços falsos esperando, no relógio falso |
| `read`, `write` | O estado da tela |
| `node(id)`, `tap(id)`, `enterText(id, texto)` | Nós pelo id (`id/chave` para um item de `for`) |
| `dispatch(evento, dado)`, `call(id, método)` | O `on.<evento>` da tela; um método de um nó (`validate`, `save` e `reset` de um `form`) |
| `feed(nome)`, `loadMore(nome)`, `refresh(nome)`, `scrollToEnd(id)` | Feeds e os roláveis ligados a eles |
| `errors`, `events`, `eventNames`, `navigator` | O que a tela relatou, emitiu e empilhou |

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/testing.dart';

testWidgets('a tela de pedidos carrega a primeira página', (tester) async {
  final api = FakeService()
    ..replyJson('GET', '/orders', 200, {'items': [], 'next': null});
  final screen = await pumpTramaScreen(
    tester,
    OrdersScreen(), // uma classe Screen da DSL
    components: materialComponents,
    services: {shopApi: api},
    app: (screen) => MaterialApp(home: Scaffold(body: screen)),
  );
  expect(screen.feed('orders')!['status'], 'ready');
  await screen.tap('new-order');
  expect(screen.navigator!.pushed, ['shop/new_order']);
  expect(screen.errors, isEmpty);
});
```

Um fragmento de uma página:

```dart
final items = TramaTester.of(tester, find.byKey(const Key('add-Coffee')));
await items.tap('add-Coffee');
expect(items.read('cart.count'), 1);
expect(items.eventNames, isEmpty);
```

[`examples/counter_four_ways/app/test/shared_counter_test.dart`](../../../examples/counter_four_ways/app/test/shared_counter_test.dart)
testa um contador compartilhado por páginas Flutter e telas trama.
