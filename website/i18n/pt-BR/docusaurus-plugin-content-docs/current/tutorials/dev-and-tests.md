---
title: 7. Edição rápida e testes
description: Edite telas com o trama dev e teste-as sem Flutter e no app.
---

# 7. Edição rápida e testes

**Objetivo:** ver cada save no app rodando em cerca de um segundo, e
fixar com testes o que as telas fazem.

## Edite com o `trama dev` {#edit-with-trama-dev}

Na raiz do projeto:

```bash
trama dev -- -d macos
```

Ele faz três coisas:

1. exporta as telas para `app/assets/trama`, e de novo a cada save em
   `screens/` ou `contracts/`, com um compilador que fica residente;
2. serve essa pasta em `http://localhost:7357` e avisa o app do que
   mudou;
3. roda o `flutter run` em `app/`, compartilhando o terminal: `r`, `R` e
   `q` vão para o Flutter.

O app lê esse servidor pelo `TramaDev.sourceOr(...)` no `buildTrama()`,
só em builds de debug. Em release, é a source que você passou, e nada do
`trama dev` fica no app.

## O que você vê enquanto edita {#what-you-see-while-editing}

Troque `'Today'` por `'Hoje'` no `home.dart` e salve: o app mostra em
cerca de um segundo, sem perder o estado da tela. Agora quebre a tela:
dê a um `Visibility` a condição `summary['open'] == 0` e salve. O
terminal mostra o problema com o arquivo da tela:

```text
trama: lib/screens/home.dart (tasks/home): error dsl: Bad state: "==" on a trama expression compares Dart objects at generation time and freezes the result; use .eq(): a.eq(b)
```

O app mantém a última versão boa sob um aviso amarelo fino até o próximo
save corrigir (`summary['open'].eq(0)`).

Telas e contratos recarregam no save. Uma mudança em `app/`
(`host.dart`, um builder, `main.dart`) é código Flutter: aperte `r` ou
`R`.

## Teste uma tela sem Flutter {#test-a-screen-without-flutter}

Uma tela é um documento, então o pacote das telas a testa na Dart VM,
com fakes no lugar do app. Um helper abre o JSON exportado de uma tela
com um `FakeService` como `tasks.api`. Crie `screens/test/open.dart`:

```dart
import 'package:tasks_contracts/contracts.dart';
import 'package:trama/testing.dart';
import 'package:trama/trama.dart';

/// Opens the exported [json] of a screen, with [api] as `tasks.api`.
TramaSession open(Map<String, Object?> json, FakeService api) {
  final registry =
      (TramaRegistry<void>()
            ..use(coreFunctions)
            ..use(sdkActions)
            ..action(ActionDefinition(showToast, (_) => null))
            ..service(tasksApi, api))
          .freeze();
  return TramaSession(
    document: TramaDocument.parse(json),
    functions: registry.functions,
    actions: registry.actions,
    extensions: registry.extensions,
  );
}
```

Substitua o `screens/test/home_test.dart` gerado:

```dart
import 'package:tasks_screens/screens/home.dart' as home;
import 'package:test/test.dart';
import 'package:trama/testing.dart';

import 'open.dart';

void main() {
  test('shows the summary of the server', () async {
    final api = FakeService()
      ..replyJson('GET', '/summary', 200, {'open': 3, 'done': 2});
    final session = open(home.screen.toJson(), api);

    await session.start();

    expect(session.read('summary'), {'open': 3, 'done': 2});
    expect(session.read('loading'), isFalse);
  });

  test('a 503 shows the error, and Try again loads it', () async {
    final api = FakeService()
      ..replyJson('GET', '/summary', 503)
      ..replyJson('GET', '/summary', 200, {'open': 1, 'done': 0});
    final session = open(home.screen.toJson(), api);

    await session.start();
    expect(session.read('failure'), 'The server answered 503');

    await session.run('load');
    expect(session.read('failure'), isNull);
    expect(session.read('summary'), {'open': 1, 'done': 0});
  });
}
```

- `session.start()` roda o `onInit` e espera por ele, requisição
  incluída.
- `session.read` lê o estado; `session.run('load')` roda uma named
  action, como faz o botão **Try again**.
- O `FakeService` responde em ordem: o primeiro `GET /summary` recebe
  503, os seguintes 200.

O formulário, em `screens/test/new_task_test.dart`. `save` é uma
`NamedAction`, então o teste a roda sem o widget `Form`, e um
`FakeNavigator` recebe o `pop`:

```dart
import 'package:tasks_screens/screens/new_task.dart' as new_task;
import 'package:test/test.dart';
import 'package:trama/testing.dart';

import 'open.dart';

void main() {
  test('a title the server refuses shows under the field', () async {
    final api = FakeService()
      ..replyJson('POST', '/tasks', 422, {
        'errors': {'title': 'You already have a task with this title'},
      });
    final session = open(new_task.screen.toJson(), api);
    await session.start();

    session.write('title', 'Task 1');
    await session.run('save');

    expect(api.requests.single.body, {'title': 'Task 1'});
    expect(session.read('serverErrors'), {
      'title': 'You already have a task with this title',
    });
    expect(session.read('saving'), isFalse);
  });

  test('a saved task closes the screen with it', () async {
    final api = FakeService()
      ..replyJson('POST', '/tasks', 201, {'id': 't9', 'title': 'Buy milk'});
    final navigator = FakeNavigator();
    final session = open(new_task.screen.toJson(), api);
    await session.start();

    session.write('title', '  Buy milk ');
    await session.run('save', context: navigator.context);

    expect(api.requests.single.body, {'title': 'Buy milk'});
    expect(navigator.popped, [
      {'id': 't9', 'title': 'Buy milk'},
    ]);
  });
}
```

```bash
cd screens
dart test
```

Com um pacote, os testes de tela e os do app ficam juntos em `test/` e
rodam com `flutter test`.

## Teste o app {#test-the-app}

No app, monte o `App` de verdade com um `FakeBackend` rápido e toque como
um usuário tocaria. `app/test/home_page_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:tasks/backend.dart';
import 'package:tasks/main.dart';
import 'package:tasks/trama/host.dart';

/// Pumps frames until the screens loaded and the backend answered.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('the refresh of the app bar loads the summary again', (
    tester,
  ) async {
    final backend = FakeBackend(latency: const Duration(milliseconds: 10));
    await tester.pumpWidget(App(trama: buildTrama(api: backend)));
    await settle(tester);
    expect(find.text('30 open, 15 done'), findsOneWidget);

    backend.tasks.removeAt(0); // Task 45, which is done
    await tester.tap(find.byTooltip('Refresh'));
    await settle(tester);

    expect(find.text('30 open, 14 done'), findsOneWidget);
  });
}
```

As telas vêm dos assets empacotados, então exporte-as antes do
`flutter test`. Carregamento e requisições são assíncronos: o `settle`
avança frames por dois segundos de tempo falso, mais que a latência.

```bash
cd app
flutter test
```

## Vá além {#go-further}

- Como o `trama dev` alcança um emulador ou um celular: [referência da CLI](../reference/cli.md#trama-dev).
- Fakes, `debounce` num relógio falso, páginas híbridas: [Testes](../guides/testing.md).
