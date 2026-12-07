---
title: Criar uma ação
description: Adicione uma ação do seu app (spec, chamada na DSL, handler Flutter, registro) na mão, em qualquer um dos dois layouts de projeto.
---

# Criar uma ação

Uma ação é algo que o app faz quando uma tela pede: compartilhar um link,
abrir a câmera, adicionar a um carrinho nativo, mostrar um toast. Como
exemplo, `shop.share`, que devolve se o usuário compartilhou.

| Passo | Três pacotes | Um pacote |
|---|---|---|
| 1. spec e catálogo | `contracts/lib/contracts.dart` | `lib/trama/contracts/contracts.dart` |
| 2. função da DSL | `contracts/lib/widgets.dart` | `lib/trama/contracts/widgets.dart` |
| 3. handler | `app/lib/trama/share.dart` | `lib/trama/share.dart` |
| 4. registro | `app/lib/trama/host.dart` | `lib/trama/host.dart` |
| 5. uso | `screens/lib/screens/*.dart` | `lib/trama/screens/*.dart` |

## 1. O spec {#1-the-spec}

```dart
// contracts.dart
const shareSpec = ActionSpec(
  'shop.share',
  args: {
    'text': Prop(PropType.string, required: true),
    'url': Prop(PropType.string),
  },
  timeout: Duration(seconds: 30),
);

final shopCatalog = TramaCatalog(
  components: const [shopBadge],
  actions: const [showToast, shareSpec], // add it here
  services: const [shopApi],
);
```

O `ActionSpec` aceita `args` (conferidos quando são constantes), uma
`version`, um `timeout` opcional (a ação falha com `error.type`
`timeout`) e `sensitive: true` para manter os argumentos e o resultado
fora dos logs e dos observers.

## 2. A função da DSL {#2-the-dsl-function}

```dart
// widgets.dart
Action share(Object text, {Object? url, Ref<Object?>? into}) =>
    Do.call(shareSpec, {'text': text, 'url': url}, into);
```

O `Do.call` confere os argumentos contra o spec na geração da tela. Um
argumento `null` fica de fora.

## 3. O handler {#3-the-handler}

```dart
// app/lib/trama/share.dart
import 'package:trama_flutter/trama_flutter.dart';

Future<Object?> share(ActionCall call) async {
  final text = call.string('text')!;
  final url = call.string('url');
  final shared = await nativeShare(text, url: url); // your code
  if (!shared) {
    throw ActionException('The user closed the sheet', type: 'share_cancelled');
  }
  return {'shared': true};
}
```

| Membro do `ActionCall` | O que é |
|---|---|
| `args`, `call['x']`, `string`, `number`, `flag` | os argumentos já avaliados |
| `state.read(path)`, `state.write(path, value)` | o estado da tela que disparou a ação |
| `buildContext` | o `BuildContext` do nó que disparou, ou o da sua tela quando o nó já saiu da árvore |
| `context.navigator` | o `TramaNavigator` da tela |
| `ports.service(name)`, `ports.navigate(request)` | os serviços e o pipeline de navegação |
| `cancelled`, `isCancelled`, `cancellation` | a tela saiu ou o evento reiniciou: pare de trabalhar |

O que o handler devolve é normalizado para JSON (enums viram o nome,
`DateTime` vira texto ISO 8601, objetos com `toJson()` viram o resultado
dele) e vai para o `into:` do passo. Lance `ActionException(message,
type:, data:)` para falhar: a tela vê `error.type`, `error.message` e
`error.data` no `onError`. Confira `call.buildContext?.mounted` antes de
usar o contexto depois de um `await`.

## 4. Registre {#4-register-it}

```dart
// host.dart, inside buildTrama()
registry: (TramaWidgets()
      ..use(materialComponents)
      ..component(const ComponentDefinition(shopBadge, badge))
      ..action(const ActionDefinition(showToast, toast))
      ..action(const ActionDefinition(shareSpec, share)) // here
      ..service(shopApi, api ?? const NoBackend()))
    .freeze(),
```

com `import 'share.dart';` no topo do `host.dart`. O handler é uma função
de nível superior, então a definição pode ser `const`.

## 5. Use em uma tela {#5-use-it-in-a-screen}

```dart
final shared = local<Object?>('shared');
final failure = state<String?>('failure', null);

FilledButton(
  onPressed: share('Look at this', url: 'https://example.com/p1', into: shared)
      .onError((e) => Do.when(
            e.isType('share_cancelled'),
            then: Do.nothing,
            orElse: Do.set(failure, e.message),
          )),
  child: const Text('Share'),
)
```

```json
{"do": "shop.share", "text": "Look at this", "url": "https://example.com/p1", "as": "shared",
 "onError": [{"do": "if", "when": "error.type == 'share_cancelled'", "then": [],
              "else": [{"do": "set", "path": "failure", "value": {"$": "error.message"}}]}]}
```

Sem `onError`, a falha é reportada ao `TramaFlutter.onError` e a sequência
para. Veja [Ações](../guides/actions.md) para encadeamento, políticas e
cancelamento.

## 6. Teste {#6-test-it}

Em um teste de tela, registre um handler falso e leia o que ele recebeu:

```dart
final calls = <Map<String, Object?>>[];
final registry = (TramaRegistry<void>()
      ..use(coreFunctions)
      ..use(sdkActions)
      ..action(ActionDefinition(shareSpec, (call) {
        calls.add(call.args);
        return {'shared': true};
      })))
    .freeze();
```

Ou grave todas as ações com um `RecordingObserver` e
`observer.of<ActionStarted>()`, como faz o teste do `trama create`.

## Ações ou eventos? {#actions-or-events}

- Uma **ação** é "faça isso agora, e talvez responda": a tela espera por
  ela e recebe o resultado ou o erro.
- Um **evento** (`Do.emit('order.placed', data)`) é "isso aconteceu": ele
  vai para o `TramaFlutter(onEvent:)` e para os observers, e a tela não
  espera. Use para analytics e para estado que pertence ao app.

## Checklist {#checklist}

- [ ] o spec está no `TramaCatalog` dos contratos;
- [ ] a função da DSL passa os argumentos do spec ao `Do.call`;
- [ ] o handler está registrado em `buildTrama()` com o mesmo spec;
- [ ] as telas tratam a falha com `onError` (a regra de lint
      `unhandled_request_error` cobre requisições; as ações ficam por sua
      conta).
