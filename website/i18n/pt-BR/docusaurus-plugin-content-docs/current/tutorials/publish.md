---
title: 8. Publique as telas
description: Exporte as telas para uma CDN, leia-as no app com cache, mantenha funcionando as versões antigas do app e confira tudo no CI.
---

# 8. Publique as telas

**Objetivo:** mudar as telas do app instalado sem uma nova versão na loja,
sem quebrar as versões do app que as pessoas ainda têm.

## Leia as telas de uma CDN {#read-the-screens-from-a-cdn}

Até aqui o app lê as telas empacotadas nos assets. Aponte-o para a pasta
que você vai publicar e guarde uma cópia em disco. Em `app/`:

```bash
flutter pub add trama_core path_provider
```

Depois o `app/lib/trama/host.dart`:

```dart title="app/lib/trama/host.dart"
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:tasks_contracts/contracts.dart';
import 'package:trama_components/material.dart';
import 'package:trama_core/io.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '../backend.dart';
import 'badge.dart';
import 'toast.dart';

/// Where the published screens live: the folder `trama export` writes.
final cdn = Uri.parse('https://cdn.example.com/trama/');

/// The composition root of the app: what the screens may use and where
/// they come from. The screens come from [cdn], are kept in [cacheDir]
/// and fall back to the copy in `assets/trama`. Under `trama dev`,
/// `TramaDev.sourceOr` reads them from the computer instead.
TramaFlutter buildTrama({TramaService? api, Directory? cacheDir}) =>
    TramaFlutter(
      registry:
          (TramaWidgets()
                ..use(materialComponents)
                ..component(const ComponentDefinition(tasksBadge, badge))
                ..action(const ActionDefinition(showToast, toast))
                ..service(tasksApi, api ?? FakeBackend()))
              .freeze(),
      remote: TramaDev.sourceOr(
        HttpTramaSource(cdn, timeout: const Duration(seconds: 10)),
      ),
      bundled: const AssetSource('assets/trama'),
      cache: cacheDir == null
          ? null
          : StorageCache(FileStorage(Directory('${cacheDir.path}/trama'))),
      pageRoute: (page, settings) => MaterialPageRoute(
        settings: settings,
        builder: (_) => Scaffold(
          appBar: AppBar(),
          body: SafeArea(child: page),
        ),
      ),
    );
```

E o `main` em `app/lib/main.dart`:

```dart
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final support = await getApplicationSupportDirectory();
  runApp(App(trama: buildTrama(cacheDir: support)));
}
```

- **`remote`** é onde ficam as telas publicadas. O `HttpTramaSource`
  envia `If-None-Match` e reaproveita o que não mudou.
- **`cache`** guarda manifestos e arquivos entre execuções e apaga os
  arquivos que nenhum manifesto lista mais.
- **`bundled`** é a cópia dentro do app: abre offline na primeira
  execução, e quando nenhuma versão remota serve para este app.
- **`TramaDev.sourceOr`** continua trocando a CDN pelo `trama dev` em
  builds de debug.

`HttpTramaSource` e `FileStorage` usam `dart:io`: Android, iOS e desktop.
Na web, escreva uma `TramaSource` sobre o `package:http`.

## Exporte e envie {#export-and-upload}

```bash
cd screens
trama export --out build/trama
```

```text
trama: 4 screens exported to build/trama/tasks (9 files written, 0 removed)
trama: summary: 4 new, 0 changed, 0 removed, 0 unchanged; 14770 bytes
  + tasks/home (4264 bytes)
  + tasks/list (3039 bytes)
  + tasks/new_task (3256 bytes)
  + tasks/task_sheet (4211 bytes)
```

Envie `build/trama/tasks/` para `https://cdn.example.com/trama/tasks/`:
os arquivos primeiro (cada tela com o seu `.map.json`, o mapa de origem
que o DevTools lê), o `manifest.json` por último. Cada arquivo tem o
hash no nome e nunca muda; só o manifesto é reescrito. Use uma cópia que
não apague: os arquivos antigos ficam para os apps antigos.
[Publicar numa CDN](../guides/publishing.md) tem scripts prontos para S3,
Google Cloud Storage, Azure Blob Storage e Firebase Hosting, com rollback
(`trama create --publish`).

## Escreva o que cada versão abre {#write-what-each-release-opens}

Antes de cada versão na loja, escreva o que aquele build do app consegue
abrir. Em `app/`:

```bash
trama capabilities
```

```text
trama: wrote capabilities/0.1.0+1.json
```

O nome é a `version` do `app/pubspec.yaml`. Faça commit do arquivo: a
pasta `app/capabilities/` é a lista das versões do app que você ainda
atende.

## A próxima exportação {#the-next-export}

Digamos que o app 0.2.0 sobe o `tasks.toast` para `version: 2`, com um
argumento opcional novo, e a tela inicial o usa. O app 0.1.0 ainda está
em muitos celulares. Exporte contra o manifesto publicado e as duas
versões:

```bash
curl -fsSL https://cdn.example.com/trama/tasks/manifest.json -o published.json
trama export --out build/trama --previous published.json \
  --keep-for ../app/capabilities/0.1.0+1.json,../app/capabilities/0.2.0+2.json \
  --require-compatible
```

```text
trama: compatibility with 2 app versions:
  tasks/home
    0.1.0+1: older #1, 5713e4190c7c (newest needs action tasks.toast v2)
    0.2.0+2: newest, cfea18369527
```

- **`--previous`** lê o manifesto publicado, para que os candidatos mais
  antigos dele possam ficar.
- **`--keep-for`** mantém o candidato mais novo de cada tela e o mais
  novo que cada versão listada abre, e nada mais. O app 0.1.0 continua
  abrindo a tela inicial antiga; o app 0.2.0 abre a nova.
- **`--require-compatible`** falha, sem escrever nada, quando uma versão
  listada perderia uma tela que abria. Com `--keep 1` no lugar de
  `--keep-for`, a mesma exportação para:

```text
trama: 1 screen was lost by app versions that opened them; nothing was written:
  0.1.0+1: tasks/home has no candidate it opens; missing action tasks.toast v2
```

O código de saída é `3`, então um job de CI para antes do envio.

## Confira antes de cada commit {#check-before-each-commit}

A cópia empacotada precisa bater com as telas. Em `screens/`:

```bash
trama check --out ../app/assets/trama
```

```text
trama: output up to date in ../app/assets/trama/tasks (4 screens)
```

Quando está desatualizada, ele lista cada arquivo
(`files/home.cfea18369527.json is missing`) e sai com `1`; o
`--format json` mostra os mesmos problemas para ferramentas. O
`.github/workflows/trama.yml` que o `trama create` escreveu roda o
analyzer, o `trama check`, os testes e, quando `app/capabilities/` tem
arquivos, a barreira de compatibilidade.

## O que você vê {#what-you-see}

Um build de release lê o manifesto da CDN e guarda o que baixa no cache.
Sem rede, abre a cópia do cache; numa primeira execução offline, a
empacotada. Publique uma mudança de uma tela: o app lê o manifesto de
novo depois do `manifestMaxAge` (5 minutos por padrão) e mostra a versão
nova na próxima vez que a tela carregar, sem versão nova na loja. O app
0.1.0 continua abrindo a tela inicial antiga. Um app que não abre nenhum
candidato de uma tela mostra a cópia empacotada, ou então o
`errorBuilder` da `TramaScreen`, onde você pode pedir ao usuário que
atualize.

## Vá além {#go-further}

- Candidatos, capabilities e todas as estratégias: [Compatibilidade e versões](../guides/compatibility.md).
- A ordem de carregamento, a conferência do hash e o cache: [O app Flutter](../guides/flutter-app.md#loading-cache-and-fallback).
- Todas as opções e códigos de saída: [referência da CLI](../reference/cli.md#trama-export).
