# Linha de base dos benchmarks

Medido em 2026-11-18, Apple M4, Dart 3.14.0 (macos_arm64), no Bloco 1 da v3. "Antes" é o código anterior ao Bloco 1 (mesma lógica, nomes `Sdui*`); "depois" é o código com as camadas e os nomes `Trama*`. As duas colunas foram medidas em sequência, na mesma sessão.

```bash
dart run benchmark/expression.dart
dart run benchmark/list.dart
```

| Benchmark | O que mede | Antes (JIT) | Depois (JIT) | Antes (AOT) | Depois (AOT) |
|---|---|---|---|---|---|
| `expression.dart`, sem tracker | 1e6 avaliações de `a.b[i] + f(x)` (estado, local, índice e função do host) | 414 ns | 403–415 ns | 391 ns | 397 ns |
| `expression.dart`, com tracker | o mesmo, com um `Tracker` novo por avaliação (como no build de um nó) | 442 ns | 442–446 ns | 419 ns | 422 ns |
| `list.dart` | expansão de `for` + `if` + `key` sobre 1000 itens e avaliação das 3 props de cada item (900 passam) | 1,10 ms | 1,10 ms | 0,99 ms | 0,98 ms |

Valores: mediana de 7 rodadas (expressão) ou 200 rodadas (lista), depois de aquecer. AOT: `dart compile exe benchmark/<arquivo>.dart`.

A expansão da lista reproduz em Dart puro o `_expand` de `trama_flutter/lib/src/view.dart`, porque a expansão de nós ainda não mora no núcleo (passo 6 da auditoria).

A carga da máquina pesa muito: numa primeira rodada, com a máquina ociosa, o código antigo mediu 211 ns (sem tracker), 229 ns (com tracker) e 0,57 ms (lista). Compare sempre antes e depois na mesma sessão, nunca com os números desta tabela.

## Bloco 2

Medido em 2026-11-18, mesma máquina e mesmo Dart. "Antes" é o código do fim do Bloco 1 (backup), "depois" é o do Bloco 2 (`ActionStep`, registro no núcleo, `ContractChecker`). O caminho quente (avaliador, store, escopo) não mudou; as diferenças estão dentro do ruído.

| Benchmark | Antes (JIT) | Depois (JIT) | Antes (AOT) | Depois (AOT) |
|---|---|---|---|---|
| `expression.dart`, sem tracker | 411 ns | 413 ns | 390–398 ns | 397–404 ns |
| `expression.dart`, com tracker | 443 ns | 441 ns | 424 ns | 421 ns |
| `list.dart` | 1,10 ms | 1,11 ms | 1,00–1,02 ms | 0,99–1,00 ms |

## Bloco 3

Medido em 2026-11-18, mesma máquina e mesmo Dart, duas rodadas alternadas. "Antes" é o código do fim do Bloco 2 (backup); "depois" é o do Bloco 3 (`TramaSession`, `ActionInterpreter`, `expandNodes` no núcleo, raiz `params`). `list.dart` agora mede o `expandNodes` real do núcleo, e não mais uma cópia do `_expand` do Flutter.

| Benchmark | Antes (JIT) | Depois (JIT) | Antes (AOT) | Depois (AOT) |
|---|---|---|---|---|
| `expression.dart`, sem tracker | 412–416 ns | 411–416 ns | 397–402 ns | 408–409 ns |
| `expression.dart`, com tracker | 438 ns | 439–442 ns | 420–423 ns | 428–429 ns |
| `list.dart` | 1,10–1,11 ms | 1,09–1,10 ms | 0,98–0,99 ms | 0,97 ms |

A diferença de 1–3% na expressão em AOT vem da terceira raiz: um identificador de estado agora passa por uma comparação a mais (`params`) antes de cair em `state`. Fica abaixo do limite de 10%.

## Bloco 3b

Medido em 2026-11-18, mesma máquina e mesmo Dart, AOT, duas rodadas alternadas. "Antes" é o código do fim do Bloco 3 (backup) com o `actions.dart` novo copiado para ele; "depois" é o do Bloco 3b (middlewares, portas, observadores), sem nenhuma extensão registrada.

| Benchmark | Antes (AOT) | Depois (AOT) |
|---|---|---|
| `expression.dart`, sem tracker | 406 ns | 405–407 ns |
| `expression.dart`, com tracker | 430 ns | 426–427 ns |
| `list.dart` | 0,96–0,97 ms | 0,98 ms |
| `actions.dart`, `write` com uma assinatura | 1145–1147 ns | 1152–1163 ns |
| `actions.dart`, `run` de ação nomeada (call + set) | 3223–3227 ns | 3300–3311 ns |

`actions.dart` mede o que o bloco mexeu: escrita pela sessão e ação registrada síncrona. Sem extensão, o caminho é direto (sem `ActionInvocation`, `StateWrite` nem `Future` a mais); a diferença de 1–3% vem dos testes de nulo dos pipelines e do registro de chaves escritas. Com um `ActionMiddleware` e um `StateMiddleware` que só repassam, o custo sobe para 1372 ns por escrita e 4210 ns por `run` (medida informativa: só paga quem registra).

## Bloco 4

Medido em 2026-11-18, mesma máquina e mesmo Dart, AOT, duas rodadas alternadas. "Antes" é o código do fim do Bloco 3b (backup); "depois" é o do Bloco 4 (carregamento, `TramaRepository`, observações novas). O avaliador, o store, o escopo, o interpretador e a expansão de nós não mudaram.

| Benchmark | Antes (AOT) | Depois (AOT) |
|---|---|---|
| `expression.dart`, sem tracker | 405–407 ns | 407–414 ns |
| `expression.dart`, com tracker | 424–428 ns | 428 ns |
| `list.dart` | 0,97–0,98 ms | 0,97–0,98 ms |
| `actions.dart`, `write` com uma assinatura | 1151–1153 ns | 1153–1160 ns |
| `actions.dart`, `run` de ação nomeada (call + set) | 3313–3325 ns | 3311–3354 ns |

## Bloco 5

Medido em 2026-11-18, mesma máquina e mesmo Dart, AOT, duas rodadas alternadas. "Antes" é o código do fim do Bloco 4 (backup); "depois" é o do Bloco 5 (`fetch`, `open`, `close`, `ActionPorts`, guarda de saída). O avaliador, o store, o escopo e a expansão de nós não mudaram; o interpretador só passa as portas adiante.

| Benchmark | Antes (AOT) | Depois (AOT) |
|---|---|---|
| `expression.dart`, sem tracker | 404–405 ns | 402–406 ns |
| `expression.dart`, com tracker | 422–423 ns | 419–424 ns |
| `list.dart` | 0,97–0,98 ms | 0,98 ms |
| `actions.dart`, `write` com uma assinatura | 1153–1159 ns | 1154–1157 ns |
| `actions.dart`, `run` de ação nomeada (call + set) | 3303–3313 ns | 3288–3299 ns |

## Correções da revisão do núcleo

Medido em 2026-11-20, mesma máquina, Dart 3.14 (Flutter 3.50.0), AOT, duas rodadas alternadas. "Antes" é o backup anterior às correções; "depois" tem o orçamento de avaliação (um contador por nó), o índice double, o isolamento de listeners do store, a checagem de lambda no `set` e as constantes congeladas.

| Benchmark | Antes (AOT) | Depois (AOT) |
|---|---|---|
| `expression.dart`, sem tracker | 207–210 ns | 214 ns |
| `expression.dart`, com tracker | 217–219 ns | 226–227 ns |
| `list.dart` | 0,50–0,51 ms | 0,51–0,52 ms |
| `actions.dart`, `write` com uma assinatura | 591–596 ns | 628–637 ns |
| `actions.dart`, `run` de ação nomeada | 1658–1677 ns | 1702–1760 ns |

Tudo abaixo do limite de 10%. A maior diferença (6–7% no `write`) vem do `try` por listener no store e da contagem de avaliações ativas no `path`.
