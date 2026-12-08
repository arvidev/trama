---
title: Depurar uma tela
description: Um passeio pela aba do DevTools num app híbrido, o Tramarket, de um sintoma até a causa, com fragmentos trama dentro de páginas Flutter, estado compartilhado e um slot nativo.
---

# Depurar uma tela

Este guia segue um app de verdade pela [aba trama do DevTools](../tools/devtools.md):
o **Tramarket**, o app de referência do repositório
([`integration/`](https://github.com/arvidev/trama/tree/main/integration)).
Ele é híbrido dos jeitos que tornam a depuração interessante:

- as abas da página inicial (home, catálogo, carrinho, pedidos) são telas
  trama dentro de uma **página shell nativa** (`ShellPage`, um
  `IndexedStack` de `TramaScreen`s);
- o carrinho mora num **`TramaSharedState`** acima do `MaterialApp`: o
  catálogo, o carrinho e o badge nativo do shell leem e escrevem o mesmo;
- a tela do carrinho tem um **`hostSlot`** chamado `delivery` que o shell
  preenche com um `SwitchListTile` nativo;
- a página de perfil é nativa, com um **fragmento trama**
  (`market/profile_card`) dentro; a página despacha `refresh` para o
  fragmento e escreve o estado `note` dele.

## Rodar {#run-it}

```bash
cd integration
./run.sh up                       # exports the screens and starts the server on :8790
cd app && fvm flutter run --dart-define=MARKET_SERVER=http://localhost:8790
```

Entre com `ada@tramarket.test` / `correct-horse-42`, abra o DevTools pelo
link que o `flutter run` mostra e escolha a aba **trama**.

## 1. Onde estou? Sessões {#sessions}

O painel Sessões lista as telas sob a rota do shell: `market/home`,
`market/catalog`, `market/cart` e `market/orders` são **fragments** (são
`TramaScreen`s dentro de uma página Flutter, não `TramaPage`s), e as duas
partes `defer` da home aparecem sob ela. O catálogo e o carrinho pertencem
ao mesmo **grupo compartilhado**: uma escrita em `cart` por um deles é vista
pelo outro, e pelo badge do shell, que é código Flutter.

Abra o perfil (o ícone da app bar): surge uma nova rota com um fragmento,
`market/profile_card`, dentro da `ProfilePage` nativa.

Cada sessão diz quanto levou para abrir e para desenhar o primeiro quadro,
e lista os **problemas** do documento contra os contratos deste build do
app. Um problema aqui quer dizer que foi publicada uma tela que este app
não suporta por inteiro.

## 2. Por que esta versão, e por que tão lenta? Carregamento {#load}

Escolha `market/cart` no painel Carregamento. A linha diz de onde veio o
manifesto (da memória, com a idade, depois do primeiro carregamento), de
onde veio o arquivo (`remote`, ou `cache` pelo hash depois da primeira
execução), se o servidor respondeu `304` e o candidato que este app abriu.

O Tramarket também roda como a versão 1.0 dele
(`MarketHost(legacy: true)`, como fazem os testes de integração), que não
tem o componente `market.deliveryEta`. Lá a tela de produto abre um
candidato mais velho, e o painel Carregamento diz por que o mais novo foi
pulado: ele `needs component market.deliveryEta`. É a resposta inteira a
"meu celular mostra a tela antiga".

A segunda linha divide o tempo: se `fetch` domina, olhe a CDN; se `parse`
ou `validate` dominam, o documento é grande; se `first draw` domina, olhe
os widgets dos componentes.

## 3. O que aconteceu quando toquei? Ações {#actions}

No carrinho, toque em **+** numa linha. O painel Ações ganha uma execução,
`pressed`, com o nó e a location do handler. Abra-a:

```text
pressed  #...  (root...ForEach...on.pressed)  48 ms  ok
  fetch {service: market.api, method: PATCH, path: /cart/items/7, body: {quantity: 3}}  45 ms  ok
    market.api PATCH /cart/items/7  45 ms  200
  if {condition: true}  0.1 ms  ok
    set {path: cart, value: {items: [...], count: 4, total: 37.9}}  0.0 ms  ok
```

O passo `fetch` mostra sob ele a requisição que fez; o `.then(...)` é o
`if` que vem depois, e o `set` escreve o carrinho.

Pare o servidor (`./run.sh down`) e toque em **+** de novo: o passo `fetch`
fica vermelho com `error http`, o passo `onError` sob ele escreve
`failure`, e a mensagem *Could not change the cart* aparece na tela. Filtre
por **erros** para ver só esses.

## 4. O que há no estado agora? Estado {#state}

Escolha `market/cart` no painel Estado. O `cart` está lá com os itens, e o
log abaixo diz quem escreveu cada mudança: `step` com a location do `set`
acima, depois do seu toque.

Agora vá ao catálogo e adicione um produto: o log do carrinho não recebe a
escrita (foi um passo da sessão do catálogo), mas o valor de `cart` muda,
porque os dois o compartilham. Dê um duplo clique em `cart.count` e
escreva `99`: o badge nativo do shell acompanha na hora, e o log registra a
escrita como da aba. É um jeito rápido de ver como uma tela se comporta com
dados que você não consegue produzir facilmente.

## 5. Por que isso reconstruiu, ou não? Árvore {#tree}

Escolha `market/cart` no painel Árvore. `#cart-total` mostra quantas vezes
reconstruiu e por quê: `last: cart`. As linhas do `ForEach` mostram
`for cart.items: 3 items`. O `hostSlot` mostra `host: SwitchListTile`: o
widget que o shell dá ao slot `delivery`. Se o shell não desse nenhum,
leria `fallback` e o filho do nó (*Standard delivery*) apareceria.

Escolha `#cart-total` para ver o JSON dele como está no documento e o valor
do `data` agora: `Total $37.90`. Quando um valor na tela parece errado,
isto diz se a culpa é da expressão ou dos dados.

## 6. Parar no momento certo: Breakpoints {#breakpoints}

**Uma falha que ninguém trata.** O fragmento de perfil lê `GET /me` no
`refresh` sem `onError`, de propósito: a falha vai para o `onError` do app,
que mostra um snack bar nativo. Adicione um breakpoint de **falha** com
*só passos sem onError*, pare o servidor e, no perfil, toque em
**Refresh** na app bar. O trama para no passo `fetch` antes de a falha
subir; a UI segue rodando. Avalie `error.type` (`http`) e
`error.message`, depois **Continue**: o snack bar aparece.

**Quem escreveu isso?** A página nativa de perfil escreve o `note` do
fragmento depois que o usuário avalia o app (`_card?.write('note', text)`,
código Flutter). Adicione um breakpoint de **mudança de estado** em `note`,
com **app inteiro**. Avalie o app: o depurador Dart para dentro da escrita,
e a pilha mostra `_ProfilePageState._rate`, o código Flutter que escreveu.
Sem app inteiro, o trama pararia antes do próximo passo de qualquer
sequência.

**Só quando importa.** No carrinho, adicione um breakpoint de **ação** em
`fetch` limitado a `market/cart`, com a condição
`args.body.quantity > 5`. Tocar em **+** roda livre até a sexta unidade.
Troque-o por um **logpoint** com a mensagem
`quantity ${args.body.quantity}`: cada toque escreve uma linha em Ações e
nada para.

**Passo a passo.** Adicione um breakpoint de **nó** em `go-checkout` e
toque em *Checkout*: o trama para antes do primeiro passo do handler, o
`push` do checkout. Enquanto ele espera, toque no switch de entrega do
shell: funciona, porque só o trama está pausado; uma ação trama que você
comece nesse meio tempo espera o seu **Continue**. **Next** roda o `push`:
o checkout abre, e a sequência espera o que ele devolver.

## 7. Num aparelho, sem computador {#on-a-device}

Para QA num celular, envolva uma tela no `TramaInspectorOverlay` num build
debug ou profile. Ele mostra os mesmos Load, Actions e State, sem
breakpoints. Em release ele não existe.

## Para onde ir {#where-next}

- [DevTools](../tools/devtools.md): todo painel e toda opção de breakpoint.
- [Depurar no VS Code](../tools/vscode.md): os mesmos breakpoints nas
  linhas da DSL da tela.
- [Agentes de IA](../tools/ai-agents.md): o servidor MCP lê e pausa o app rodando
  pelo mesmo canal.
