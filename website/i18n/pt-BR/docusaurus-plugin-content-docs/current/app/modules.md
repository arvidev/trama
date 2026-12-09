---
title: micro_module e micro_app
description: Divida o lado do app por time. Um micro_module abre telas e pode registrar builders e handlers dentro do base_app; um micro_app também roda sozinho e pode manter um scope próprio.
---

# micro_module e micro_app

O base_app cria o único `TramaFlutter` do app e coloca o seu `TramaScope`
acima de tudo ([Adicione o trama a um app existente](../integrate.md)).
Os times donos de uma parte do app se encaixam nele como um **micro_module** ou um **micro_app**
([Arquitetura](../architecture.md)). Nenhum dos dois importa um base_sdui
ou um micro_sdui: eles abrem telas pelo id, e as telas chegam ao app como
arquivos exportados.

| | micro_module | micro_app |
|---|---|---|
| Roda sozinho | não | normalmente, como um app próprio |
| Depende de | `trama_flutter`; os contratos quando registra builders ou handlers | `trama_flutter` e os contratos |
| Scope | o do base_app | o do base_app, ou um próprio |

## Abra telas pelo id {#open-screens-by-id}

Qualquer widget sob o `TramaScope` abre uma tela pelo id. Guarde os ids
que o app abre (a entrada de cada parte) nos contratos, onde o base_app, o
micro_module e o micro_sdui que declara a tela os enxergam:

```dart
// contracts
const walletEntry = 'wallet/balance';

// micro_module (Flutter)
ListTile(
  title: const Text('Wallet'),
  onTap: () => openTramaScreen(context, walletEntry),
)
```

O `TramaScreen(walletEntry)` coloca a tela dentro de uma página. As
formas de registrá-la em um roteador estão em
[Rotas e roteadores](./routing.md).

## Registre o que é de cada parte {#register-what-a-part-owns}

Um componente ou uma ação que pertence a um time tem a sua classe nos
contratos e o seu builder ou handler no pacote desse time. O pacote expõe
uma função que os registra, e o base_app compõe o registry com ela:

```dart
// micro_module of the wallet team
void walletWidgets(TramaWidgets registry) => registry
  ..node(BalanceCard.fromJson, const BalanceCardBuilder())
  ..handler(OpenStatement.fromJson, const OpenStatementHandler());

// base_app
TramaFlutter buildTrama() => TramaFlutter(
  registry: (TramaWidgets()
        ..use(materialComponents)
        ..use(walletWidgets)
        ..use(profileWidgets))
      .freeze(),
  remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
  bundled: const AssetSource('assets/trama'),
);
```

Toda tela do app pode então usar o `BalanceCard`, seja qual for o
micro_sdui que a escreveu. As capabilities do app (`trama capabilities`)
listam tudo o que o registry composto tem.

## Um micro_app que roda sozinho {#micro-app-alone}

Um micro_app tem um `main` próprio, que cria um `TramaFlutter` com a mesma
função de registro, então ele abre as suas telas do mesmo jeito dentro do
base_app e sozinho:

```dart
// micro_app: lib/main.dart, to run it alone
void main() => runApp(
  TramaScope(
    trama: TramaFlutter(
      registry: (TramaWidgets()
            ..use(materialComponents)
            ..use(walletWidgets))
          .freeze(),
      remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
      bundled: const AssetSource('assets/trama'),
    ),
    child: const MaterialApp(home: TramaScreen(walletEntry)),
  ),
);
```

Sozinho, o micro_app é um base_app: ele pode ligar o base_sdui em debug
com o [`trama link`](./live-edits.md) como qualquer base_app.

## Um scope próprio {#scope-of-its-own}

Dentro do base_app, um micro_app usa por padrão o scope do base_app: um
registry, um cache, um estado compartilhado. Quando precisa de outras
fontes (outra CDN ou servidor), de outro registry ou de um estado
separado, ele coloca o seu próprio `TramaScope` em volta da sua parte da
árvore; as telas abaixo dele usam o scope mais próximo:

```dart
// micro_app, inside the base_app
Widget build(BuildContext context) => TramaScope(
  trama: walletTrama, // a TramaFlutter of the micro_app
  child: const TramaScreen(walletEntry),
);
```

Uma tela empilhada dali é uma nova rota, e uma `TramaPage` carrega pelo
`TramaScope` acima do `Navigator` que a mostra: um micro_app cujas telas
empilhadas precisam ficar no seu próprio scope precisa de um `Navigator`
abaixo desse scope. Mantenha um scope só quando puder: dois scopes
carregam e guardam em cache os mesmos arquivos duas vezes e não
compartilham estado.
