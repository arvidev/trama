---
title: Criar uma ação
description: Uma ação do seu app em quatro passos, da classe do contrato até a tela que executa ela.
---

# Criar uma ação

**Objetivo:** as telas poderem executar `Share(text: ...)` e o app abrir
a folha de compartilhamento dele.

## 1. A classe (contratos) {#1-the-class}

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

## 2. O handler (app) {#2-the-handler}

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

Os argumentos chegam avaliados: `action.text` é o texto final.
`call.buildContext` dá o contexto da tela quando você precisa de um.

## 3. O registro (app) {#3-the-registration}

```dart
..handler(Share.fromJson, ShareHandler(shareText))
```

## 4. O uso (tela) {#4-the-use}

```dart
final sent = local<bool?>('sent');

IconButton(
  icon: const Icon(Icons.share),
  onPressed: Share(text: 'Look at ${product['name']}')
      .into(sent)
      .onErrorDo(Do.nothing),
)
```

Uma ação do app encadeia como qualquer passo: `then`, `onError`,
`whenComplete`, `into`. Um handler que lança uma exceção faz o passo
falhar com `e.type` `action`; lance uma `ActionException` com o seu
próprio `type` para as telas distinguirem os erros
(`e.isType('share_unavailable')`).

## Próximos passos {#next}

- `timeout` e `sensitive` em uma ação:
  [Ações](../reference/actions.md#timeouts-and-sensitive-data).
- O quadro completo: [Contratos](../reference/contracts.md).
