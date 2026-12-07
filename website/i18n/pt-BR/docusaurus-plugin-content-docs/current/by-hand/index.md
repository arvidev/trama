---
title: Na mão, passo a passo
description: Onde vai cada arquivo ao adicionar uma tela, um componente, uma ação ou um serviço, nos dois layouts de projeto.
---

# Na mão, passo a passo

Não existe gerador de telas, componentes, ações ou serviços: cada um são
algumas linhas em arquivos que você já tem. Estas páginas listam, em ordem,
os arquivos exatos a mexer, para os dois layouts do
[`trama create`](../getting-started.md#2-create-a-project). Funcionam do
mesmo jeito para um app que você [integrou na mão](../integrate.md).

- [Criar uma tela](./screen.md)
- [Criar um componente](./component.md): um widget do seu app que as telas
  podem usar
- [Criar uma ação](./action.md): algo que o app faz quando uma tela pede
- [Criar um serviço](./service.md): uma API HTTP que as telas chamam pelo
  nome

## Onde ficam os arquivos {#where-the-files-are}

Os exemplos usam o namespace `shop`. Troque pelo nome do seu projeto (em
lowerCamelCase nos specs: `myShop.badge` para `my_shop`).

| O quê | Três pacotes (`--layout three`) | Um pacote (`--layout single`) |
|---|---|---|
| specs e catálogo dos contratos | `contracts/lib/contracts.dart` | `lib/trama/contracts/contracts.dart` |
| DSL dos contratos | `contracts/lib/widgets.dart` | `lib/trama/contracts/widgets.dart` |
| import dos contratos | `package:shop_contracts/contracts.dart`, `.../widgets.dart` | `package:shop/trama/contracts/contracts.dart`, `.../widgets.dart` |
| catálogo contra o qual a exportação confere | `screens/lib/catalog.dart` | `lib/trama/catalog.dart` |
| telas | `screens/lib/screens/` | `lib/trama/screens/` |
| testes das telas | `screens/test/` | `test/` |
| builders e handlers do app | `app/lib/trama/` | `lib/trama/` |
| raiz de composição | `app/lib/trama/host.dart` | `lib/trama/host.dart` |
| telas exportadas | `app/assets/trama/shop/` | `assets/trama/shop/` |
| comando de exportação | `trama export --out ../app/assets/trama` (em `screens/`) | `trama export --out assets/trama` (na raiz) |

Com o `trama dev` rodando, salvar qualquer um desses arquivos exporta e
mostra a mudança no app; uma mudança no `host.dart` ou num builder precisa
de um hot reload (`r`) ou de um hot restart (`R`), como qualquer código
Flutter.

## A regra dos três lados {#the-rule-of-the-three-sides}

Tudo o que uma tela usa do app tem três lados:

```mermaid
flowchart LR
  spec["spec<br/>(contratos)"] --> dsl["helper da DSL<br/>(contratos)"]
  dsl --> screen["tela<br/>(telas)"]
  spec --> impl["implementação<br/>(app)"]
  impl --> host["registrada no<br/>host.dart"]
```

1. **O spec**, nos contratos: o nome (com o namespace), as props ou
   argumentos e seus tipos, e uma `version`. Listado no `TramaCatalog`,
   para que a exportação confira as telas contra ele.
2. **O helper da DSL**, nos contratos: uma classe de widget ou uma função,
   para que as telas o escrevam como Dart. Opcional para serviços.
3. **A implementação**, no app, registrada no `buildTrama()`.

Quando o app não tem uma implementação, as telas que a usam não são
abertas: o app recua para uma versão mais antiga da tela ou para a cópia
embarcada. Quando as telas usam algo que o catálogo não lista, a exportação
falha. Mantenha os dois lados no mesmo commit.
