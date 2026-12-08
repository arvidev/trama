---
title: Os três kinds de props
description: Toda prop é uma variável (Value<T>), um texto (String) ou uma configuração (um tipo simples). O que cada kind aceita e como o compilador confere.
---

# Os três kinds de props

Toda prop de todo componente é de um entre três kinds. O kind decide o
que uma tela pode passar, e o compilador confere. Nenhum parâmetro da DSL
aceita `Object`.

| Kind | Tipo | Exemplos | Aceita |
|---|---|---|---|
| **variável** | `Value<T>` | o `value` de um `Checkbox`, o `opacity` de um `Opacity`, o `index` de um `IndexedStack` | um estado ou qualquer expressão como está, `.literal(x)`, `.when(...)`, `.match(...)`, `.byState(...)` |
| **texto** | `String` | `data` do `Text`, `label`, `tooltip`, `semanticsLabel` | uma constante, uma interpolação ou `expr.asText` |
| **configuração** | o tipo simples | `maxLines`, `softWrap`, `padding`, `style`, `color`, enums | uma constante, com os dot shorthands do Flutter; uma classe de valor se liga ao estado com `X.of(expr)` |

## Props variáveis: `Value<T>` {#variable-props}

Uma prop variável acompanha o estado. Ela aceita um `Value<T>`:

```dart
// a state of the right type, as it is
Checkbox(value: accepted, onChanged: accepted.set(event.cast()))

// a constant
Switch(value: const .literal(true))

// one of two values
Opacity(
  opacity: .when(loading, then: .literal(0.4), orElse: .literal(1)),
  child: const Text('Body'),
)

// one value per key
Checkbox(
  value: accepted,
  fillColor: .match(status, {
    'error': const Color(0xFFC62828),
    'done': const Color(0xFF2E7D32),
  }, orElse: const Color.token('primary')),
)

// one value per widget state (hovered, focused, pressed, selected, disabled, error)
Checkbox(
  value: accepted,
  fillColor: .byState(
    {.selected: const Color(0xFF2E7D32)},
    orElse: const Color(0xFF9E9E9E),
  ),
)
```

| Escrito como | JSON |
|---|---|
| `accepted` (um `Expr<bool>`) | `{"$": "accepted"}` |
| `.literal(3)` | `3` |
| `.when(c, then: .literal('many'), orElse: .literal('few'))` | `{"$": "c ? 'many' : 'few'"}` |
| `.match(status, {'idle': .literal(0)}, orElse: .literal(1))` | `{"$": "status == 'idle' ? 0 : 1"}` |
| `.byState({.selected: a}, orElse: b)` | `{"default": b, "selected": a}` |
| `Color(0xFF2E7D32)` em um `Value<Color>` | `"#2E7D32"` |

`.when` e `.match` compilam para o condicional da linguagem de
expressões. Não existe um novo formato JSON para eles.

Um valor vindo de um mapa tem o tipo `Object?`. Dê a ele o tipo da prop
com `.cast<T>()` ou `field<T>('key')`:
`Checkbox(value: task.field<bool>('done'))`.

## Props de texto: `String` {#text-props}

Uma prop de texto é uma `String` simples do Dart, então continua `const`
quando é uma constante.

```dart
const Text('Save')                 // a constant: "Save"
Text('Total $count')               // an interpolation: {"$": "'Total ${count}'"}
Text(name.asText)                  // an expression as the whole text: {"$": "name"}
Image.network(product['photo'].asText)
Image.network('https://cdn.example.com/${product['id']}.png')
```

`$count` dentro de uma string Dart escreve uma interpolação do
documento, então o texto acompanha o estado. `.asText` escreve a própria
expressão como o texto inteiro. `Text('$name')` e `Text(name.asText)`
mostram a mesma coisa.

Para escolher entre textos, monte a expressão e termine com `.asText`:

```dart
Text(
  when(count.eq(const .literal(1)), const .literal('item'), const .literal('items'))
      .asText,
)
```

## Props de configuração: tipos simples {#configuration-props}

Configuração é tudo o que não é conteúdo: `maxLines`, `softWrap`,
`textAlign`, paddings, estilos, cores, durações, formas. Ela aceita o
tipo simples, como no Flutter, com dot shorthands:

```dart
const Text('Save', softWrap: false, textAlign: .center)
Padding(padding: const .all(16), child: const Text('In'))
Switch(value: wifi, trackOutlineWidth: const .all(2))
```

Uma prop de configuração não aceita expressão. Passar uma interrompe a
exportação, com o caminho do nó.

As classes de valor da DSL (`Color`, `EdgeInsets`, `TextStyle`,
`BorderRadius`, `Alignment`, `BoxDecoration`, `ShapeBorder`,
`ButtonStyle`...) têm os nomes e construtores do Flutter. Quando uma
precisa acompanhar o estado, `X.of(expr)` liga o valor inteiro:

```dart
Icon(Icons.star, color: Color.of(env['brand'].cast()))
Text('Hi', style: TextStyle.of(env['titleStyle'].cast()))
```

Cores e estilos de texto também aceitam tokens do tema do app:

```dart
Container(
  padding: const .all(16),
  decoration: BoxDecoration(
    color: const Color.token('surfaceContainer'),
    borderRadius: .circular(12),
  ),
  child: const Text(
    'Spring offer',
    style: TextStyle.token('headlineMedium', color: Color.token('primary')),
  ),
)
```

Veja [Tokens de tema](./components.md#theme-tokens).

## Como um componente declara cada kind {#how-a-component-declares-each-kind}

Um componente do seu app escolhe o kind de cada prop na sua classe. O
tipo do campo, a leitura no `fromJson`, a escrita no `encode` e a leitura
no builder Flutter decorrem disso:

| Kind | Campo | `fromJson` | `encode` | Builder |
|---|---|---|---|---|
| variável | `Value<int>` | `r.require<int>('stars', PropType.integer)`, `r.integer`, `r.boolean`, `r.string`... | `w.value` | `s.watch(node.stars)` |
| texto | `String` | `r.requireText('label')`, `r.text('label')` | `w.text` | `s.text(node.label)` |
| configuração | `double?`, `int?`, um enum... | `r.config.number('size')`, `r.config.integer`... | `w.config` | `node.size` |
| classe de valor | `Color?`, `EdgeInsets?`... | `r.color('color')`, `r.insets(...)` | `w.value` | `s.raw(node.color)` com `TramaStyle` |

O exemplo completo está em [Contratos](./contracts.md). A tabela
completa, com filhos, slots, templates e lambdas, está no
[guia de contribuição sobre componentes](https://github.com/arvidev/trama/blob/main/doc/contributing/components.md).
