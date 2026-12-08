---
title: Extensão do VS Code
description: Breakpoints nas linhas da DSL da tela, a pilha dos passos trama, variáveis, avaliação e passo a passo, dentro da sessão de depuração do Flutter.
---

# Depurar no VS Code

Uma tela trama roda a partir de um JSON, então um breakpoint numa linha de
`lib/cart/cart_screen.dart` nunca é atingido pela VM do Dart: o pacote de
telas não está no app. A extensão **trama** do VS Code resolve isso. Ela
roda ao lado da extensão do Dart e abre uma sessão de depuração `trama`
dentro da sessão do Flutter, que para nas linhas da DSL.

## Preparar

1. Instale a extensão trama ao lado da extensão do Dart: o `.vsix` sai de
   `packages/trama_vscode` do repositório com `npm run package`; instale
   com **Extensions: Install from VSIX...**.
2. Exporte as telas como sempre. O `trama export` grava, ao lado de cada
   tela, um mapa de origem (`files/<name>.<hash>.map.json`) com o arquivo, a
   linha e a coluna de cada passo e de cada nó com `id`. Não vai código-fonte;
   `--no-source-map` desliga.
3. Abra o pacote de telas (ou um workspace com ele e o app) e rode o app com
   a configuração de sempre, em debug ou profile.
   Os mapas de um base_sdui apontam também para os seus micro_sdui
   (`../wallet/lib/...`), então um breakpoint num arquivo de um micro_sdui
   funciona quando o workspace tem essa pasta.

Não há mais nada para configurar. Quando o app sobe, o agente trama dá
oi e a extensão abre uma sessão `trama` dentro da do Flutter. O hot restart
abre outra.

## O que dá para fazer

| No VS Code | No trama |
|---|---|
| Breakpoint numa linha da DSL | Para antes do passo escrito naquela linha, em toda tela que o tem. Linha vazia vai para a próxima linha com passo. Linha de um helper para em toda tela que o chama. |
| Condição, contagem, logpoint | A condição é uma expressão trama (`args.amount > 500`); a contagem é `3`, `%3` ou `>=3`; o logpoint escreve as partes `${expression}` no console de depuração e não para. |
| Breakpoint de função `shop.pay` | Para antes de todo passo que roda a ação `shop.pay`. |
| Breakpoint de função `node:checkout` | Para antes do primeiro passo de qualquer handler do nó `checkout`. |
| Painel de breakpoints, **Failed steps** | Para quando um passo falha, antes do `onError`; **Failed steps without onError** só nos que não têm. |
| Pilha de chamadas | O passo parado, a linha que chamou o helper que o escreveu e os passos em que ele está aninhado (`run`, `if`, `onError`, `finally`). |
| Variáveis | `Arguments` do passo, `Locals` (`event`, `item`, os valores de `as`), `State`, `Env` e `Params`. Listas e mapas abrem pelo caminho. |
| Set Value numa variável do estado | Escreve no estado passando pelos middlewares de estado do app; locais, `env` e `params` são só leitura. |
| Break on Value Change numa variável do estado | Para depois do passo que escreve aquele caminho (ou algo dentro dele); uma escrita fora de passos para antes do próximo passo. |
| Watch, hover, console de depuração | Expressões trama no escopo do passo parado (`cart.total * 2`). |
| Continue, Step Over, Step Into, Step Out, Pause | Continua; o próximo passo da mesma lista; o próximo passo mesmo dentro de `run`, `if`, `onError` ou `finally`; o próximo passo da lista de cima; para antes do próximo passo em qualquer lugar. |

Só o trama pausa: a UI do app continua viva, rola e anima, e toda outra
sequência espera antes do próximo passo. Um breakpoint que a aba do
DevTools marca para pausar o app inteiro para a sessão do Dart; a sessão
trama mostra o mesmo passo, e o Step Over nela segue no trama.

Os valores seguem a redação do app: chaves de `redactKeys`, o que o
documento marca como sensível e tokens aparecem como `[REDACTED]`.

## Quando o mapa está velho

O mapa guarda o SHA-256 de cada arquivo-fonte. Depois de editar uma tela sem
exportar, os breakpoints continuam valendo nas linhas antigas e o VS Code
mostra "source map out of date; run the export"; o console de depuração
avisa uma vez por arquivo. Exporte de novo.

Uma tela de outro time, cujo pacote não está no seu workspace, ainda pode
parar (Pause, Step Into, um breakpoint de função): o app lê o mapa dela, e
os passos aparecem na pilha de chamadas como texto
(`team_screens lib/banner.dart:7`). Um arquivo de telas do workspace sem
mapa próprio (o mapa foi publicado, não exportado aqui) é verificado pelos
mapas que o app leu.

## Próximos passos

- [Testes](../reference/testing.md): as mesmas telas no `flutter test`.
- [Navegação](../reference/navigation.md) e [ações](../reference/actions.md): o que são os passos
  da pilha de chamadas.
