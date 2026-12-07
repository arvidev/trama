---
title: Criar uma tela
description: Adicione uma tela do trama na mão, em qualquer um dos dois layouts de projeto.
---

# Criar uma tela

## 1. Crie o arquivo {#1-create-the-file}

| Layout | Arquivo | Id |
|---|---|---|
| três pacotes | `screens/lib/screens/product.dart` | `shop/product` |
| um pacote | `lib/trama/screens/product.dart` | `shop/product` |
| qualquer um, em subpasta | `.../screens/orders/details.dart` | `shop/orders/details` |

O id é `<namespace>/<caminho do arquivo sem .dart>`: letras minúsculas,
dígitos, `_` e `-`. Todas as telas de um pacote compartilham um namespace.
Arquivos cujo nome começa com `_` (`_shared.dart`) são auxiliares, não
telas, e o mesmo vale para arquivos `part of`.

## 2. Declare `final screen` {#2-declare-final-screen}

```dart
// screens/lib/screens/product.dart
import 'package:shop_contracts/widgets.dart';
// one package: import 'package:shop/trama/contracts/widgets.dart';
import 'package:trama/widgets.dart';

final id = param<String>('id');
final quantity = state('quantity', 1);

final Screen screen = Screen(
  id: 'shop/product',
  params: [id],
  build: () => Padding(
    padding: const .all(16),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        Text('Product $id', style: const TextStyle.token('titleLarge')),
        Row(children: [
          IconButton(
            onPressed: Do.set(quantity, maxOf(1, quantity - 1)),
            icon: const Icon(Icons.remove),
          ),
          Text('$quantity'),
          IconButton(
            onPressed: Do.set(quantity, quantity + 1),
            icon: const Icon(Icons.add),
          ),
        ]),
        FilledButton(
          onPressed: Do.pop(quantity),
          child: const Text('Add to cart'),
        ),
      ],
    ),
  ),
);
```

- `trama export` lê o `final screen` (ou `final Screen screen`) de nível
  superior de cada arquivo. O lint avisa quando a tela está em outro lugar
  (`screen_not_exported`) ou quando o id não bate com o caminho
  (`screen_id_mismatch`).
- `param<String>('id')` declara um parâmetro; um tipo não nulo o torna
  obrigatório. Quem abre a tela passa o valor, e a exportação confere
  contra ele cada `push` do pacote.
- `state('quantity', 1)` declara uma chave de estado com o valor inicial.
- Telas que abrem umas às outras precisam do tipo explícito
  `final Screen screen` para quebrar o ciclo de inferência do Dart.

O [guia da DSL](../guides/dsl.md) cobre widgets, estado, parâmetros e
expressões.

## 3. Abra a tela {#3-open-it}

A partir de outra tela trama, passe o próprio `Screen` quando ele estiver
no mesmo pacote (os parâmetros são conferidos na geração) ou o id:

```dart
import 'product.dart' as product;

final picked = local<int?>('picked');

FilledButton(
  onPressed: Do.push(product.screen, params: {'id': 'p1'}, into: picked),
  child: const Text('Choose'),
)
```

A partir do Flutter, com `openTramaScreen(context, 'shop/product', params:
{'id': 'p1'})`, um `TramaScreen('shop/product', params: {...})` dentro de
uma página, ou um nome de rota com `onGenerateRoute` (veja
[Integrar](../integrate.md#9-open-trama-screens-from-flutter)).

## 4. Teste sem Flutter {#4-test-it-without-flutter}

```dart
// screens/test/product_test.dart  (one package: test/product_test.dart)
import 'package:shop_screens/screens/product.dart' as product;
// one package: import 'package:shop/trama/screens/product.dart' as product;
import 'package:test/test.dart';
import 'package:trama/testing.dart';
import 'package:trama/trama.dart';

void main() {
  test('the quantity starts at 1 and pops with the screen', () async {
    final navigator = FakeNavigator();
    final registry = (TramaRegistry<void>()
          ..use(coreFunctions)
          ..use(sdkActions))
        .freeze();
    final session = TramaSession(
      document: TramaDocument.parse(product.screen.toJson()),
      params: {'id': 'p1'},
      functions: registry.functions,
      actions: registry.actions,
      extensions: registry.extensions,
    );
    await session.start(context: navigator.context);

    expect(session.read('quantity'), 1);
  });
}
```

Registre no registry do teste os contratos que a tela usa: um handler
falso para cada ação (`ActionDefinition(showToast, (_) => null)`) e um
`FakeService` para cada serviço. Mais receitas (disparar um botão,
resultados de navegação, `debounce` com relógio falso) estão em
[Testes](../guides/testing.md).

## 5. Exporte e rode {#5-export-and-run}

Com o `trama dev` rodando, basta salvar o arquivo. Sem ele:

```bash
# three packages, in screens/
trama export --out ../app/assets/trama
# one package, at the root
trama export --out assets/trama
```

O arquivo novo aparece em `assets/trama/shop/files/` e no
`manifest.json`; as pastas de assets do namespace já estão declaradas no
`pubspec.yaml` do app. Uma tela de um namespace **novo** precisa de um
novo pacote de telas e de duas novas linhas de assets
(`assets/trama/<namespace>/` e `assets/trama/<namespace>/files/`).

## Checklist {#checklist}

- [ ] o arquivo está na pasta de telas e o nome não começa com `_`;
- [ ] ele declara um `final screen` de nível superior com o id
      `<namespace>/<caminho>`;
- [ ] ele importa `package:trama/widgets.dart` e os contratos, nunca o
      Flutter;
- [ ] `trama check --out <assets>` passa depois da exportação.
