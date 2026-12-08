---
title: O app Flutter
description: Como o renderer funciona, o registry, middlewares e observers, carregamento com cache e fallback, estado persistido, o inspector, erros e performance.
---

# O app Flutter

Como ligar o trama a um app passo a passo está em
[Integrar a um app existente](../integrate.md). Esta página explica o que
acontece em tempo de execução e cada opção do lado do app.

## Como o renderer funciona {#how-the-renderer-works}

```text
main()
 └─ TramaFlutter ─────────── built once: registry, repository, env, onRoute, pageRoute
     └─ TramaScope ────────── InheritedWidget: puts the root above MaterialApp
         └─ TramaScreen('shop/home', params: {...})
             │  1. TramaRepository.load(id)
             │       manifest (memory → remote → cache) → newest compatible candidate
             │       → file by SHA-256 (cache → remote) → bundled fallback
             │  2. TramaController(document, params, env)
             │       └─ TramaSession: state, env, params, actions, handlers
             │  3. FlutterNavigator(context of the screen) for push/pop
             └─ TramaView(controller, navigator)
                 │  runs on.init once, right after the first frame; wraps in PopScope
                 └─ TramaNodeView per node ───── expands templates, `for`, `if`
                     └─ TramaBuilder<X>.build(context, node, TramaBuildScope)
                          reads props/children/slots/bind  → the reads become dependencies
                          fires events                      → TramaSession runs the steps

 a `set` on `count` ──► the session notifies only the nodes that read `count` ──► they rebuild
```

1. **`TramaFlutter`** é a raiz de composição: o registry congelado (o que
   as telas podem usar), o repositório (de onde as telas vêm) e o que toda
   tela compartilha (`env`, destinos de erros e eventos, builders de rota).
   Ele é imutável e não existe global.
2. **`TramaScope`** o coloca na árvore; tudo abaixo o encontra com
   `TramaScope.of(context)`.
3. **`TramaScreen(id)`** pede a tela ao repositório, abre um
   `TramaController` (que possui uma `TramaSession`, o runtime em Dart puro
   de uma tela) e a mostra.
4. **`TramaView`** renderiza o nó raiz. Cada nó é decodificado na sua
   classe (o `fromJson` registrado para o seu `type`) e construído pelo
   `TramaBuilder` registrado com ela, por meio de um `TramaBuildScope`.
5. Todo parâmetro, filho, slot ou `bind` que um builder lê é rastreado.
   Quando um `set` muda um caminho do estado, só os nós que leram esse
   caminho são reconstruídos.
6. Quando o usuário toca, o builder dispara o evento; a sessão roda os
   passos com a política do handler.

## O registry {#the-registry}

O `TramaWidgets` (o `TramaRegistry` de um app Flutter) lista tudo que uma
tela pode usar; veja a tabela em
[Integrar](../integrate.md#what-the-registry-takes). Regras:

- Nomes do app levam um namespace (`shop.card`, `app.toast`). Nomes sem
  ponto pertencem ao trama. Nomes de serviço podem ser simples (`cards`) ou
  com namespace.
- Registrar um nome duas vezes lança `StateError`; `override: true` o
  substitui de propósito, uma vez por nome.
- `freeze()` devolve o `RegistrySnapshot` imutável que o renderer usa, com
  o seu catálogo, as suas **capabilities** (o que esta versão do app
  consegue abrir) e as suas pipelines. O repositório só abre telas cujos
  requisitos cabem nessas capabilities.
- `coreWidgets` é a base sem design: funções embutidas, `fetch`, as ações
  de navegação e o presenter `generalDialog`, `defer` e `builderChild`. O
  `widgetComponents` e o `materialComponents` o incluem. Use exatamente um
  dos três, uma vez.

## Middlewares e observers {#middlewares-and-observers}

Todo middleware tem o mesmo formato, `Future<O> handle(I input, Next<I, O>
next)`: ele pode mudar a entrada, mudar a saída, pular o `next`, tentar de
novo ou lançar exceção. O primeiro registrado é o mais externo, e
`Middleware.of(fn)` monta um a partir de uma função.

| Registro | Entrada → saída | Uso típico |
|---|---|---|
| `actionMiddleware` | `ActionInvocation` → resultado, em volta de toda ação registrada (`fetch`, `push`, as suas) | analytics, medição de tempo, permissão, confirmação |
| `stateMiddleware` | `StateWrite` → valor a gravar, ou `StateWrite.veto` (síncrono, só escritas) | máscaras, normalização, persistência, auditoria |
| `serviceMiddleware(m, service:)` | `TramaRequest` → `TramaResponse`, para um serviço ou todos | header de autenticação, renovação de token, retry, cache HTTP |
| `navigationMiddleware` | `NavigationRequest` → resultado | guardas de rota, reescrita de deep links, analytics de telas |
| `sourceMiddleware` | `SourceRequest` → `SourceResponse`, toda leitura de manifesto ou arquivo | headers de CDN, espelhos, latência |
| `documentMiddleware` | `DocumentRequest` → `TramaDocument` | assinaturas, descriptografia, migrações |
| `observer` | tudo, sem alterar | logs (`LoggingObserver`), métricas |
| `validator` | `controller.validate()` e `registry.validate(document)` | regras do seu time |
| `sessionHook` | roda quando uma sessão abre | `PersistedState` |

```dart
final registry = TramaWidgets()
  ..use(materialComponents)
  ..actionMiddleware(ActionMiddleware.of((call, next) async {
    final watch = Stopwatch()..start();
    try {
      return await next(call);
    } finally {
      metrics.record(call.name, watch.elapsed);
    }
  }))
  ..stateMiddleware(StateMiddleware.of((write, next) =>
      write.key == 'phone' ? next(write.withValue(digitsOnly(write.value))) : next(write)))
  ..navigationMiddleware(NavigationMiddleware.of((request, next) {
    if (request case Push(target: RouteTarget(name: '/admin')) when !user.isAdmin) {
      return Future.value(null);
    }
    return next(request);
  }))
  ..observer(LoggingObserver(debugPrint));
```

Os **observers** recebem uma `TramaObservation`: `ScreenOpened`,
`ScreenClosed`, `ScreenLoaded`, `ScreenLoadFailed`, `ActionStarted`,
`ActionCompleted`, `ActionFailed`, `ActionCancelled`, `StateChanged`,
`EventEmitted`, `Navigated`, `ServiceRequested`, `ServiceResponded` e
`ErrorReported`. Eles são chamados de forma síncrona e em ordem; uma
exceção num observer vira um `TramaError` do tipo `extension` e os outros
continuam. Novas observações podem chegar numa versão minor: use um
`switch` com um caso default.

`ServiceRequested` e `ServiceResponded` mostram a requisição como a tela a
fez, antes dos `serviceMiddleware`s: um header que um middleware adiciona
(o token de autenticação) não aparece neles. Para registrar o que vai para
a rede, registre num service middleware, depois dos outros.

```dart
final class Analytics implements TramaObserver {
  @override
  void observe(TramaObservation event) {
    switch (event) {
      case ScreenOpened(:final screen):
        tracker.screen(screen);
      case ActionFailed(:final name, :final errorType):
        tracker.error('$name:$errorType');
      default:
    }
  }
}
```

### Dados pessoais fora das observações {#redaction}

As observações levam estado, parâmetros, argumentos de ações, corpos de
requisições e textos de erro, e os observers os mandam para logs, crash
reporters e analytics. O trama redige cada observação uma vez, antes de o
primeiro observer recebê-la, e todos recebem a mesma cópia: nenhum
observer vê o valor original. Um valor escondido vira `[REDACTED]`.

```text
[trama] shop/login state user = {name: Ada, password: [REDACTED]}
[trama] shop/login auth.session POST /login
[trama] shop/login error TramaError(action): refused [REDACTED]
```

O que fica escondido:

- **Valores das chaves escolhidas**, em qualquer profundidade de mapas e
  listas: nas escritas de estado (também pelo caminho, como
  `user.password`), nos parâmetros, nos argumentos e resultados de ações,
  nos dados de eventos, nos parâmetros e resultados de navegação, nos
  corpos de requisições e respostas, nos headers e nos parâmetros de
  query. Sem configuração, as chaves são as de `RedactKey.defaults`:
  password, passwd, secret, token, authorization, cookie, session, pin,
  cvv, cvc, card number, cpf, cnpj e otp, cada uma com a regra que evita
  os falsos positivos óbvios (`pin` pega `pinCode` e `userPin`, mas não
  `shipping`, `spinner` nem `pinned`; `otp` não pega `footprint`).
- **O que o documento marca**: `state(..., sensitive: true)`,
  `param(..., sensitive: true)`, os componentes cujo spec é `sensitive`
  ([campos que recebem dado pessoal](./components.md#sensitive-components))
  e `Emit.sensitive`. As marcas viajam no documento exportado.
- **Segredos em qualquer texto**, sob qualquer chave: valores com formato
  de JWT ou JWE (`eyJ...` com três ou cinco partes) e `Bearer <value>`,
  em valores, mensagens e textos de erro.

Configure as chaves no registry. Elas substituem os padrões; espalhe os
padrões para somar:

```dart
registry.redactKeys([
  ...RedactKey.defaults,
  RedactKey('cpf'),                // `cpf`, `CPF`
  RedactKey.contains('email'),     // `email`, `userEmail`, `emails`
  RedactKey.startsWith('card'),    // `card`, `cardNumber`
  RedactKey.endsWith('token'),     // `token`, `accessToken`
  RedactKey.regex(r'^(cpf|cnpj)$'),
  RedactKey.where((key) => key.length == 11),
]);
```

As regras ignoram maiúsculas e minúsculas; passe `ignoreCase: false` para
diferenciar `Email` de `email`. `RedactKey.word('card number')` pega
palavras inteiras em qualquer estilo de nome (`cardNumber`, `card_number`,
`CARD-NUMBER`), como fazem os padrões.

Ou defina no build, onde um `*` vale qualquer texto. A lista substitui os
padrões:

```bash
flutter build apk --no-tree-shake-icons --dart-define=trama.redactKeys=cpf,*email*,card*,*token
```

A redação nunca lança erro: um valor que ela não consegue ler, um mapa ou
lista com mais de 32 níveis e um mapa ou lista que contém a si mesmo
viram `[REDACTED]`. Sem observers registrados, ela não custa nada.

O que ela cobre:

- toda observação, para todo observer (`LoggingObserver` e os seus) e
  para a [aba do DevTools](../tools/devtools.md#redaction);
- os erros entregues ao `TramaFlutter.onError` (e ao
  `TramaSession.onError`);
- o `state`, o `env` e os `params` ao vivo do
  [inspector](#debug-inspector) (`TramaSession.redactedState`,
  `redactedEnv`, `redactedParams`).

O que ela não cobre:

- o código do app: um handler de ação, um `TramaService`, um builder ou um
  middleware recebe os valores reais, e o que ele registra em log é com
  ele;
- camadas de rede fora do trama, como o interceptor de log do seu cliente
  HTTP;
- crash reporters alimentados fora dos observers e do `onError`, como um
  `FlutterError.onError` global;
- um valor copiado para uma chave comum: `{"value": password}` num
  argumento de ação não é reconhecido pela chave. Marque a ação como
  `sensitive` ou dê à chave um nome que uma regra pegue.

O `onEvent` continua recebendo os dados de um `emit` sensível, e a tela lê
o próprio estado sensível normalmente.

### Portas {#ports}

| Porta | Papel | Adaptadores prontos |
|---|---|---|
| `TramaService` | o cliente HTTP de um serviço nomeado | `HttpTramaService` (`io.dart`), `FakeService` |
| `TramaNavigator` | os métodos do `Navigator` e o `present` dos diálogos | `FlutterNavigator`, `FakeNavigator` |
| `TramaSource` | lê manifestos e arquivos de tela | `AssetSource`, `HttpTramaSource` (`io.dart`), `MapSource` |
| `TramaCache` | manifestos por namespace, arquivos por hash | `StorageCache` |
| `TramaStorage` | bytes chave-valor assíncronos | `FileStorage` (`io.dart`), `MemoryStorage` |
| `TramaCodec` | bytes para o JSON de documentos, manifestos, cache e estado persistido | `JsonTramaCodec` (padrão) |
| `TramaObserver` | escuta tudo | `LoggingObserver`, `RecordingObserver` |
| `DeferResolver` | responde às partes `defer` de uma tela | `RepositoryDeferResolver`, `TramaDeferLoader` |

O `package:trama_core/io.dart` (`dart:io`, ou seja, Android, iOS, desktop
e servidores Dart) tem `FileStorage`, `HttpTramaSource` (envia
`If-None-Match`, trata o `304` e mapeia `404` para `SourceNotFound`) e
`HttpTramaService` (JSON na ida e na volta, aborta no cancelamento). Chame
`close()` neles ao encerrar se você não passou um `HttpClient`. Na web,
implemente `TramaSource` e `TramaService` sobre o `package:http`.

## `env`, placeholders e momento de execução {#env-placeholders-and-timing}

O `env` é um dado somente leitura que toda tela lê como `env.<key>`:

```dart
TramaFlutter(env: {'user': {'name': 'Ada'}, 'flags': {'newCheckout': true}}, ...)
TramaScreen('shop/home', env: {'tab': 'offers'})   // adds to the root env
controller.setEnv('user', {'name': 'Grace'})        // changes an open screen
```

- `placeholder` e `errorBuilder` são o que todo `TramaScreen` e
  `TramaPage` mostram enquanto uma tela carrega e quando ela não pode ser
  aberta, a menos que o widget tenha o seu próprio.
- `unknownBuilder` (um componente que o app não tem, num nó sem
  `fallback`) e `nodeErrorBuilder` (um builder que lançou exceção)
  substituem a nota de debug e a caixa vazia em todas as telas.
- `on.init` roda logo depois do primeiro frame em que a tela é mostrada,
  nunca dentro do `build` (com `PersistedState` ele também espera os
  valores restaurados). Então ele pode fazer `push` de uma rota, `emit` ou
  rodar uma ação do app que usa `call.buildContext`.
- `onError` e `onEvent` nunca são chamados enquanto o Flutter monta a
  árvore: o que um build encontra chega logo depois do frame, então mostrar
  um `SnackBar` ou chamar `setState` ali é seguro.

## Quatro formas de mostrar uma tela {#four-ways-to-show-a-screen}

| | `TramaScreen(id)` | `TramaScreen.document(doc)` / `.json(json)` | `TramaPage.route` / `.documentRoute` / `openTramaScreen` | `TramaView` + controller próprio |
|---|---|---|---|---|
| De onde vem | repositório (CDN, cache, embarcada) | um documento em memória | repositório, ou um documento em memória | qualquer coisa que você carregar |
| O que é | um widget dentro da sua página | um widget dentro da sua página | uma rota própria | um widget dentro da sua página |
| Recebe o valor do `pop` | a rota que a contém | a rota que a contém | sim, o `Future` do push | a rota que a contém |
| O código nativo fala com ela | com `onController` | com `onController` | não | `dispatch`, `setEnv`, `read`, `write`, `run` |
| Quem faz o dispose | o widget | o widget | o widget | você |

O `TramaScreen.document` abre a tela de novo (com estado novo) quando
recebe outra instância de `TramaDocument`, então faça o parse do documento
uma vez só (um `final` de nível superior, um campo `late final`,
`initState`). O `TramaScreen.json` compara o JSON por conteúdo, então pode
ser montado dentro do `build`:

```dart
// lib/confirm_screen.dart: pure Dart, no Flutter import
import 'package:trama/widgets.dart';

final class ConfirmScreen extends Screen {
  ConfirmScreen() : super('local/confirm');

  late final accepted = state('accepted', false);

  @override
  Widget build() => Column(
    children: [
      Checkbox(bind: accepted),
      FilledButton(
        onPressed: Do.pop(.literal({'accepted': accepted})),
        child: const Text('Confirm'),
      ),
    ],
  );
}
```

```dart
// a file of the app
import 'confirm_screen.dart';

final confirm = TramaDocument.parse(ConfirmScreen().toJson());

// a widget: TramaScreen.document(confirm)
// a route:  Navigator.of(context).push(TramaPage.documentRoute(confirm, trama: TramaScope.of(context)))
```

A classe fica num arquivo sem imports do Flutter, como toda tela (a regra
de lint `screen_imports_flutter`); a página importa esse arquivo e faz o
parse de `ConfirmScreen().toJson()`. Quando o `lib/` do app também
declara um `TramaModule` (um pacote só), o `trama export` exige que toda
classe de tela de `lib/` esteja listada num módulo (`unlisted-screen`):
mantenha as telas montadas no dispositivo num pacote sem módulo, ou
liste-as.

O `TramaView` com um controller que você monta com
`TramaScope.of(context).controller(document)` serve para uma página que
carrega o documento sozinha e precisa conversar com ele; o dispose desse
controller é seu. Para uma tela carregada por id, prefira
`TramaScreen(onController:)`.

## Partes adiadas {#deferred-parts}

Um nó `Defer` é resolvido por padrão como um id de tela pelo repositório
(`RepositoryDeferResolver`). Passe `defer:` ao `TramaFlutter` com um
resolver seu (`TramaDeferLoader((request) async => ...)`) para responder
de outro jeito. Uma falha mostra o slot `error` (ou o placeholder) e é
reportada como tipo `defer`; `controller.retryDeferred()` carrega de novo
as partes que falharam (depois que a rede volta, por exemplo). Um `source`
ou `params` novo recarrega a parte.

## Carregamento, cache e fallback {#loading-cache-and-fallback}

```text
TramaScreen('shop/home')
  └─ repository.load(shop/home)
       manifest of "shop":
         memory (younger than manifestMaxAge)
           └─ else remote  shop/manifest.json ──► saved in cache
                └─ else cache (last manifest seen)
       candidate: the newest one whose `requires` fit registry.capabilities
       file by hash:
         cache  shop/files/home.<hash>.json
           └─ else remote ──► SHA-256 checked ──► saved in cache
       nothing usable? the same over `bundled` (manifest + files)
       still nothing? TramaLoadError (kind load, or version with `missing`)
```

- Os arquivos têm o hash no nome e nunca mudam, então o cache nunca serve
  uma tela velha; só o manifesto é lido de novo (`manifestMaxAge`, 5
  minutos por padrão). O `StorageCache` guarda o `ETag` de cada manifesto,
  então a primeira leitura de uma nova execução do app manda
  `If-None-Match` e um `304` mantém o manifesto do cache sem baixá-lo
  (o `HttpTramaSource` responde com `SourceResponse.notModified` e sem
  bytes).
- Uma tela que precisa de uma versão de componente, ação, função ou
  serviço que o app não tem é pulada em favor de um candidato mais antigo
  (a exportação os mantém) e depois da cópia embarcada.
- `repository.expire()` esquece os manifestos em memória (pull to refresh,
  depois de um deploy); `repository.load(id)` pré-carrega uma tela.
- O cache é podado: logo depois que um manifesto novo é salvo no cache, o
  repositório apaga os arquivos em cache de que este app não precisa mais.
  Ele mantém, para cada tela de cada manifesto em cache, o candidato que
  este app escolhe com as suas capabilities, e também os arquivos das telas
  carregadas desde que o app abriu. Não há limite de tamanho, e a cópia
  embarcada nunca é tocada. A poda nunca apaga um arquivo que um
  carregamento está prestes a ler e nunca derruba um carregamento: uma
  falha chega aos observers como um `ErrorReported` do tipo `load`.
  Desligue com `TramaFlutter(pruneCache: false)` (ou
  `TramaRepository(pruneCache: false)`) e chame `repository.prune()` quando
  quiser; ele devolve os hashes apagados.
- Carregamentos concorrentes da mesma tela compartilham uma leitura só.
- Os observers veem `ScreenLoaded` (com a sua `origin`: remote, cache ou
  bundled) e `ScreenLoadFailed`.
- `capabilities:` do `TramaFlutter` finge ser um app mais antigo (testes);
  `repository:` substitui `remote`, `bundled` e `cache` por um
  `TramaRepository` pronto.

Para pedir uma atualização quando nada abre, olhe o tipo `version`:

```dart
errorBuilder: (context, error) =>
    error is TramaLoadError && error.kind == ErrorKind.version
        ? const UpdateAppView()
        : const RetryView(),
```

Por quanto tempo as versões antigas do app são atendidas é uma escolha de
cada empresa; veja [Compatibilidade e versões](./compatibility.md).

## Estado persistido {#persisted-state}

```dart
registry.stateMiddleware(
  PersistedState(storage, keys: ['cart', 'checkoutDraft'], prefix: 'shop/'),
);
```

O `PersistedState` é um `StateMiddleware` mais um `SessionHook`. Quando uma
sessão abre, ele lê cada chave listada que o documento declara no seu
`state`; o `on.init` espera por isso, e uma chave que o usuário escreve
nesse meio-tempo não é sobrescrita. Cada escrita grava o valor final de
nível superior numa microtask (várias escritas gravam uma vez só); `null`
apaga. Uma tela que não declara `cart` nunca o apaga. Um valor guardado de
outro tipo que o inicial não é restaurado e é reportado como erro
`extension`. `await persisted.flush()` espera todas as gravações.

## Inspector de debug {#debug-inspector}

Envolva uma tela no `TramaInspectorOverlay` para ver, dentro do app, como
ela carregou (tempo, origens, `304`, candidato e etapas), o que rodou
(passos, requisições, navegações, mudanças de estado e erros) e o `state`,
o `env` e os `params` ao vivo. Ele lê os mesmos registros da
[aba do DevTools](../tools/devtools.md), mascarados como os observadores veem (veja
[Dados pessoais fora das observações](#redaction)). Usa só
`flutter/widgets.dart`, existe só em builds debug e profile e tem
`enabled: kDebugMode` por padrão (em release devolve `child` sem custo):

```dart
TramaInspectorOverlay(
  controller: controller,
  child: TramaView(controller: controller),
)
```

O `TramaInspectorObserver` está obsoleto: o overlay não precisa mais dele.
Para breakpoints, a árvore de nós e editar o estado, use a
[aba do DevTools](../tools/devtools.md).

## Erros {#errors}

Todo erro é um `TramaError` com um `kind`, uma `message` e, quando se
aplica, `documentId`, `nodeId`, `source` e `cause`. Todos vão para
`TramaFlutter.onError` (para o `debugPrint` se não houver um), já
[redigidos](#redaction); nenhum derruba o app.

| Tipo | Quando | O que o usuário vê |
|---|---|---|
| `load` | nenhuma origem conseguiu entregar a tela, id inválido, `params` inválidos | `errorBuilder` |
| `version` | nenhum candidato serve para o app (`TramaLoadError.missing` lista o que falta) | `errorBuilder` |
| `format` | o JSON não segue o protocolo | `errorBuilder` |
| `unknownComponent` | um nó de um tipo que o app não tem | o nó `fallback` dele, ou o `unknownBuilder` |
| `build` | um builder lançou exceção | só aquele nó: `nodeErrorBuilder` |
| `expression` | uma expressão falhou | o parâmetro lê `null` |
| `action` | um passo falhou e o documento não tinha `onError` | nada; a sequência para |
| `defer` | uma parte adiada falhou | o slot `error` dela |
| `extension` | um observer ou hook lançou exceção | nada |

## Performance {#performance}

- **Rebuild por nó.** Cada nó assina exatamente os caminhos que o seu
  builder leu. Digitar num input ligado a `form.name` reconstrói esse input
  e os nós que mostram `form.name`, mais nada.
- **Listas.** Listas lazy montam os itens sob demanda; `ForEach` com uma
  `key` mantém o estado dos itens quando a lista muda. Uma lista lazy sua
  também o mantém com `findChildIndexCallback: items.indexOf`, em que
  `items` é o `TramaChildren` de `s.lazyChildren(node.children)`.
- **Escritas dentro de listas longas** expandem a lista inteira de novo:
  cerca de 1 ms a mais por tecla com 5.000 itens e 11 ms com 20.000, num
  teste de widget em debug (builds de release são várias vezes mais
  rápidos). Pagine coleções muito longas.
- **Expressões** são parseadas uma vez, quando o documento é decodificado,
  e avaliadas sem `eval` nem geração de código; um state middleware que só
  repassa custa cerca de 0,2 µs por escrita.
- **Carregamento.** Embarque as telas mais usadas em `bundled` para um
  primeiro frame instantâneo offline.
- **Tamanho.** A exportação avisa sobre telas acima de 64 KiB e sobre
  subárvores repetidas.

## Build do app {#building-the-app}

As telas escrevem um ícone pelo seu code point (`{"codePoint": 58727,
"fontFamily": "MaterialIcons"}`), e o app monta o `IconData` do Flutter a
partir dele em tempo de execução, sem tabela de nomes. O Flutter só
consegue reduzir uma fonte de ícones aos glifos de `IconData`s
constantes, então não tem como saber quais glifos uma tela vai usar: o
app embarca a fonte MaterialIcons inteira (cerca de 1,6 MB) e todo
`flutter build` de um app que usa o trama precisa passar
`--no-tree-shake-icons`:

```bash
flutter build apk --no-tree-shake-icons
flutter build ios --no-tree-shake-icons
flutter build web --no-tree-shake-icons
```

Sem a flag, o `flutter build` para Android, iOS e macOS para com:

```text
This application cannot tree shake icons fonts. It has non-constant instances of IconData.
Avoid non-constant invocations of IconData or try to build again with --no-tree-shake-icons.
```

O `flutter build web` não para: ele corta a fonte para os ícones do
código do próprio app, e os ícones das telas aparecem como caixas vazias.
Um build de release que não mostra ícones é esta flag faltando.

A correção é gerar de novo com `--no-tree-shake-icons` (no CI também). O
`flutter run` e o `flutter test` não reduzem os ícones e não aceitam a
flag; só o `flutter build <target>` aceita.

## Limitações {#limitations}

- `TramaScreen` não tem `onResult`: o `pop` fecha a rota que contém a tela.
  Faça o push da tela como uma rota própria (`openTramaScreen`) para
  receber o valor.
- Depois que o `on.popRequest` devolve `true`, a view fecha a sua rota
  mesmo quando outro `PopScope` do app também bloqueia.
- O `trama_flutter` não tem diálogos nem sheets do Material:
  `showGeneralDialog` é o único diálogo do pacote; os outros precisam de um
  presenter (o `materialComponents` os registra).
- State middlewares são síncronos e rodam só em escritas.
- Expressões são uma linguagem pequena e sem efeitos colaterais, não Dart:
  sem laços, atribuições nem tipos definidos pelo usuário.
- Uma exportação (um pacote de telas) produz um namespace.
