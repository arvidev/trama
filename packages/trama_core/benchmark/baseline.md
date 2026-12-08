# Benchmark baseline

Measured on 2026-11-18, Apple M4, Dart 3.14.0 (macos_arm64), in Block 1 of v3. "Before" is the code before Block 1 (same logic, `Sdui*` names); "after" is the code with the layers and the `Trama*` names. Both columns were measured one after the other, in the same session.

```bash
dart run benchmark/expression.dart
dart run benchmark/list.dart
```

| Benchmark | What it measures | Before (JIT) | After (JIT) | Before (AOT) | After (AOT) |
|---|---|---|---|---|---|
| `expression.dart`, no tracker | 1e6 evaluations of `a.b[i] + f(x)` (state, local, index and host function) | 414 ns | 403–415 ns | 391 ns | 397 ns |
| `expression.dart`, with tracker | the same, with a new `Tracker` per evaluation (as in the build of a node) | 442 ns | 442–446 ns | 419 ns | 422 ns |
| `list.dart` | expansion of `for` + `if` + `key` over 1000 items and evaluation of the 3 props of each item (900 pass) | 1.10 ms | 1.10 ms | 0.99 ms | 0.98 ms |

Values: median of 7 runs (expression) or 200 runs (list), after warming up. AOT: `dart compile exe benchmark/<file>.dart`.

The list expansion reproduces in pure Dart the `_expand` of `trama_flutter/lib/src/view.dart`, because the expansion of nodes does not live in the core yet (step 6 of the audit).

The load of the machine weighs a lot: in a first run, with the machine idle, the old code measured 211 ns (no tracker), 229 ns (with tracker) and 0.57 ms (list). Always compare before and after in the same session, never with the numbers of this table.

## Block 2

Measured on 2026-11-18, same machine and same Dart. "Before" is the code at the end of Block 1 (backup), "after" is that of Block 2 (`ActionStep`, registry in the core, `ContractChecker`). The hot path (evaluator, store, scope) did not change; the differences are within the noise.

| Benchmark | Before (JIT) | After (JIT) | Before (AOT) | After (AOT) |
|---|---|---|---|---|
| `expression.dart`, no tracker | 411 ns | 413 ns | 390–398 ns | 397–404 ns |
| `expression.dart`, with tracker | 443 ns | 441 ns | 424 ns | 421 ns |
| `list.dart` | 1.10 ms | 1.11 ms | 1.00–1.02 ms | 0.99–1.00 ms |

## Block 3

Measured on 2026-11-18, same machine and same Dart, two alternating runs. "Before" is the code at the end of Block 2 (backup); "after" is that of Block 3 (`TramaSession`, `ActionInterpreter`, `expandNodes` in the core, the `params` root). `list.dart` now measures the real `expandNodes` of the core, no longer a copy of the Flutter `_expand`.

| Benchmark | Before (JIT) | After (JIT) | Before (AOT) | After (AOT) |
|---|---|---|---|---|
| `expression.dart`, no tracker | 412–416 ns | 411–416 ns | 397–402 ns | 408–409 ns |
| `expression.dart`, with tracker | 438 ns | 439–442 ns | 420–423 ns | 428–429 ns |
| `list.dart` | 1.10–1.11 ms | 1.09–1.10 ms | 0.98–0.99 ms | 0.97 ms |

The 1–3% difference in the expression in AOT comes from the third root: a state identifier now goes through one more comparison (`params`) before falling into `state`. It stays below the 10% limit.

## Block 3b

Measured on 2026-11-18, same machine and same Dart, AOT, two alternating runs. "Before" is the code at the end of Block 3 (backup) with the new `actions.dart` copied into it; "after" is that of Block 3b (middlewares, ports, observers), with no extension registered.

| Benchmark | Before (AOT) | After (AOT) |
|---|---|---|
| `expression.dart`, no tracker | 406 ns | 405–407 ns |
| `expression.dart`, with tracker | 430 ns | 426–427 ns |
| `list.dart` | 0.96–0.97 ms | 0.98 ms |
| `actions.dart`, `write` with one subscription | 1145–1147 ns | 1152–1163 ns |
| `actions.dart`, `run` of a named action (call + set) | 3223–3227 ns | 3300–3311 ns |

`actions.dart` measures what the block touched: a write through the session and a synchronous registered action. Without extensions, the path is direct (no extra `ActionInvocation`, `StateWrite` or `Future`); the 1–3% difference comes from the null checks of the pipelines and from recording the written keys. With an `ActionMiddleware` and a `StateMiddleware` that only forward, the cost rises to 1372 ns per write and 4210 ns per `run` (an informative measure: only who registers pays).

## Block 4

Measured on 2026-11-18, same machine and same Dart, AOT, two alternating runs. "Before" is the code at the end of Block 3b (backup); "after" is that of Block 4 (loading, `TramaRepository`, new observations). The evaluator, the store, the scope, the interpreter and the expansion of nodes did not change.

| Benchmark | Before (AOT) | After (AOT) |
|---|---|---|
| `expression.dart`, no tracker | 405–407 ns | 407–414 ns |
| `expression.dart`, with tracker | 424–428 ns | 428 ns |
| `list.dart` | 0.97–0.98 ms | 0.97–0.98 ms |
| `actions.dart`, `write` with one subscription | 1151–1153 ns | 1153–1160 ns |
| `actions.dart`, `run` of a named action (call + set) | 3313–3325 ns | 3311–3354 ns |

## Block 5

Measured on 2026-11-18, same machine and same Dart, AOT, two alternating runs. "Before" is the code at the end of Block 4 (backup); "after" is that of Block 5 (`fetch`, `open`, `close`, `ActionPorts`, exit guard). The evaluator, the store, the scope and the expansion of nodes did not change; the interpreter only passes the ports along.

| Benchmark | Before (AOT) | After (AOT) |
|---|---|---|
| `expression.dart`, no tracker | 404–405 ns | 402–406 ns |
| `expression.dart`, with tracker | 422–423 ns | 419–424 ns |
| `list.dart` | 0.97–0.98 ms | 0.98 ms |
| `actions.dart`, `write` with one subscription | 1153–1159 ns | 1154–1157 ns |
| `actions.dart`, `run` of a named action (call + set) | 3303–3313 ns | 3288–3299 ns |

## Fixes of the core review

Measured on 2026-11-20, same machine, Dart 3.14 (Flutter 3.50.0), AOT, two alternating runs. "Before" is the backup before the fixes; "after" has the evaluation budget (one counter per node), the double index, the isolation of the store listeners, the lambda check in `set` and the frozen constants.

| Benchmark | Before (AOT) | After (AOT) |
|---|---|---|
| `expression.dart`, no tracker | 207–210 ns | 214 ns |
| `expression.dart`, with tracker | 217–219 ns | 226–227 ns |
| `list.dart` | 0.50–0.51 ms | 0.51–0.52 ms |
| `actions.dart`, `write` with one subscription | 591–596 ns | 628–637 ns |
| `actions.dart`, `run` of a named action | 1658–1677 ns | 1702–1760 ns |

Everything is below the 10% limit. The largest difference (6–7% in `write`) comes from the `try` per listener in the store and from counting the active evaluations in `path`.
