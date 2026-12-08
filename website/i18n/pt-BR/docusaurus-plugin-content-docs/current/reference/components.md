---
title: Componentes
description: Os componentes embutidos e os seus nomes do Flutter, reaproveitar partes de uma tela, ícones, tokens de tema e substituir os builders pelo seu design system.
---

# Componentes

Os componentes embutidos têm os nomes do Flutter. As regras:

- o nome da classe em lower camel case é o `type` do nó
  (`FilledButton` é `filledButton`);
- os parâmetros do construtor são as props, com os mesmos nomes
  e valores (`mainAxisAlignment: .center`);
- um callback é um evento sem `on` (`onPressed` vira `pressed`) e
  recebe uma `Action`;
- um construtor nomeado é uma `variant` (`FilledButton.tonal` é
  `"variant": "tonal"`);
- um parâmetro `Widget` é um slot com o mesmo nome (`leading`, `title`),
  e um `List<Widget>` é um slot de lista (`actions`);
- `key: const Key('pay')` vira o id do nó `"id": "pay"`, usado por
  testes e por `Do.method`.

```dart
Scaffold(
  appBar: AppBar(title: const Text('Orders')),
  body: ListView(
    children: [
      ListTile(
        leading: const Icon(Icons.receipt),
        title: const Text('Order #12'),
        onTap: Do.pushNamed('/orders/12'),
      ),
    ],
  ),
  floatingActionButton: FloatingActionButton(
    onPressed: Do.emit('order.new'),
    child: const Icon(Icons.add),
  ),
)
```

Cada componente embutido é um [contrato](./contracts.md) como os seus: uma
classe de `package:trama/widgets.dart` e um builder de
`trama_components`. Existem dois conjuntos de builders:

| Biblioteca | Conjunto | Desenha |
|---|---|---|
| `package:trama_components/widgets.dart` | `widgetComponents` | os componentes que não precisam de Material: layout, texto, imagens, listas, grades, páginas, slivers, animações, gestos, semântica, formulários |
| `package:trama_components/material.dart` | `materialComponents` | todos eles, mais os do Material (`scaffold`, app bars, barras de navegação, abas, `card`, `listTile`, diálogos, botões, `textField`...) e as ações Material |

Registre exatamente um: `registry.use(materialComponents)` ou
`registry.use(widgetComponents)`.

## O catálogo {#the-catalog}

Os componentes sem Material aceitam todo parâmetro do construtor Flutter
que tenha uma forma JSON, com o mesmo nome; a tabela lista as variantes,
eventos, slots, métodos e `bind`. Os parâmetros deixados de fora são
código (controllers, callbacks que respondem na hora, clippers
personalizados e builders de transições), os descontinuados e
`restorationId`.

| Componente | Flutter | Variantes | Eventos | Filhos, slots, métodos, bind |
|---|---|---|---|---|
| `align`, `center`, `fractionallySizedBox` | `Align`, `Center`, `FractionallySizedBox` | | | um filho |
| `aspectRatio`, `constrainedBox`, `opacity`, `fittedBox` | `AspectRatio`, `ConstrainedBox`, `Opacity`, `FittedBox` | | | um filho |
| `clipOval`, `clipRRect` | `ClipOval`, `ClipRRect` | | | um filho |
| `container`, `decoratedBox`, `padding`, `safeArea` | `Container`, `DecoratedBox`, `Padding`, `SafeArea` | | | um filho |
| `sizedBox` | `SizedBox` | `expand`, `shrink`, `fromSize`, `square` | | um filho |
| `column`, `row`, `stack`, `wrap`, `indexedStack` | `Column`, `Row`, `Stack`, `Wrap`, `IndexedStack` | | | vários filhos |
| `expanded`, `flexible`, `spacer` | `Expanded`, `Flexible`, `Spacer` | | | um filho (`spacer` nenhum); dentro de `row` ou `column` |
| `positioned` | `Positioned` | `fromRect`, `fromRelativeRect`, `fill`, `directional` | | um filho; dentro de `stack` ou `indexedStack` |
| `transform` | `Transform` | `rotate`, `translate`, `scale`, `flip` | | um filho; `transform` é uma lista de 16 números |
| `visibility` | `Visibility` | `maintain` | | um filho; `replacement` |
| `layoutBuilder` | `LayoutBuilder` | | | um filho, um template com o local `constraints` |
| `text` | `Text` | `rich` | | `textSpan` (um nó `textSpan`) |
| `textSpan` | `TextSpan` | | `tap`, `enter`, `exit` | filhos `textSpan` |
| `icon` | `Icon` | | | `icon` é um code point e uma fonte (`{"codePoint": 58727, "fontFamily": "MaterialIcons"}`) |
| `image` | `Image` | `network`, `file`, `asset`, `memory` (`bytes` em base64) | | `frame`, `loading` (local `loadingProgress`), `error` (locais `error`, `stackTrace`) |
| `listView` | `ListView` (lazy) | | | vários filhos (`for` repete um); `prototypeItem`; `separator` (local `index`); `animateTo`, `jumpTo` |
| `gridView` | `GridView` (lazy) | `count`, `extent` | | vários filhos; `animateTo`, `jumpTo` |
| `pageView` | `PageView` (lazy) | | `pageChanged` | vários filhos; `animateToPage`, `jumpToPage`, `nextPage`, `previousPage`; `bind` (página) |
| `singleChildScrollView` | `SingleChildScrollView` | | | um filho; `animateTo`, `jumpTo` |
| `customScrollView` | `CustomScrollView` | | | vários slivers; `center` nomeia o `id` de um sliver; `animateTo`, `jumpTo` |
| `sliverList`, `sliverGrid` | `SliverList`, `SliverGrid` (lazy) | `list`; `count`, `extent`, `list` | | vários filhos; `separator` de `sliverList` |
| `sliverPadding`, `sliverToBoxAdapter` | `SliverPadding`, `SliverToBoxAdapter` | | | um filho |
| `dismissible` | `Dismissible` | | `confirmDismiss` (responde com `return`), `dismissed`, `resize`, `update` | um filho; `background`, `secondaryBackground` |
| `animatedContainer`, `animatedOpacity`, `animatedSize` | `AnimatedContainer`, `AnimatedOpacity`, `AnimatedSize` | | `end` | um filho |
| `animatedCrossFade` | `AnimatedCrossFade` | | `end` | `firstChild`, `secondChild` |
| `animatedSwitcher` | `AnimatedSwitcher` | | | mostra o primeiro filho visível: um ramo de `if` ou uma nova chave de `for` entra com fade |
| `hero` | `Hero` | | | um filho |
| `gestureDetector` | `GestureDetector` | | todo callback (`tap`, `tapDown`, `longPressStart`, `panUpdate`, `scaleUpdate`...), com os detalhes em `event` | um filho |
| `semantics` | `Semantics` | | `tap`, `longPress`, `increase`, `setText`... | um filho |
| `popScope` | `PopScope` | | `popInvokedWithResult` (`{"didPop": ..., "result": ...}`) | um filho |
| `radioGroup` | `RadioGroup` | | `changed` | um filho; `bind` (o valor selecionado) |
| `form` | `Form` | | `changed`, `popInvokedWithResult` | um filho; `validate` (informa se todo campo é válido), `save`, `reset`, `clearError` |
| `formField` | `FormField` | | `saved`, `reset` | um filho, um template com o local `field` (`value`, `errorText`, `hasError`, `isValid`, `hasInteractedByUser`); `validate`, `save`, `reset`, `clearError`, `didChange`; `bind` (qualquer valor) |
| `elevatedButton` | `ElevatedButton` | `icon` | `pressed`, `longPress`, `hover`, `focusChange` | um filho; `icon`, `label`; `requestFocus`, `unfocus` |
| `filledButton` | `FilledButton` | `icon`, `tonal`, `tonalIcon` | `pressed`, `longPress`, `hover`, `focusChange` | um filho; `icon`, `label`; `requestFocus`, `unfocus` |
| `outlinedButton`, `textButton` | `OutlinedButton`, `TextButton` | `icon` | `pressed`, `longPress`, `hover`, `focusChange` | um filho; `icon`, `label`; `requestFocus`, `unfocus` |
| `floatingActionButton` | `FloatingActionButton` | `small`, `large`, `extended` | `pressed` | um filho; `icon`, `label`; `requestFocus`, `unfocus` |
| `iconButton` | `IconButton` | `filled`, `filledTonal`, `outlined` | `pressed`, `longPress`, `hover` | `icon`, `selectedIcon`; `requestFocus`, `unfocus` |
| `popupMenuButton` | `PopupMenuButton` | | `opened`, `selected`, `canceled` | um filho; `icon`, `items` (lista de `popupMenuItem` e `popupMenuDivider`); `showButtonMenu`; `bind` (o valor escolhido) |
| `popupMenuItem`, `popupMenuDivider` | `PopupMenuItem`, `PopupMenuDivider` | | `tap` (o item) | um filho |
| `segmentedButton` | `SegmentedButton` | | `selectionChanged` | `segments` (lista de `buttonSegment`, lida como dados), `selectedIcon`; `bind` (lista de valores) |
| `actionChip` | `ActionChip` | `elevated` | `pressed` | `avatar`, `label`; `requestFocus`, `unfocus` |
| `chip` | `Chip` | | `deleted` | `avatar`, `label`, `deleteIcon`; `requestFocus`, `unfocus` |
| `choiceChip`, `filterChip` | `ChoiceChip`, `FilterChip` | `elevated` | `selected`; `deleted` (filter) | `avatar`, `label`, `deleteIcon` (filter); `requestFocus`, `unfocus`; `bind` (selecionado) |
| `inputChip` | `InputChip` | | `selected`, `deleted`, `pressed` | `avatar`, `label`, `deleteIcon`; `requestFocus`, `unfocus`; `bind` (selecionado) |
| `checkbox`, `switch` | `Checkbox`, `Switch` | | `changed`; `focusChange` e os erros de imagem (switch) | `requestFocus`, `unfocus`; `bind` (booleano); `thumbIcon` de `switch` aceita um ícone ou um mapa por estado (`{'selected': Icons.check, 'default': Icons.close}`) |
| `checkboxListTile`, `switchListTile` | `CheckboxListTile`, `SwitchListTile` | | `changed`, `focusChange` | `title`, `subtitle`, `secondary`; `requestFocus`, `unfocus`; `bind` (booleano); `thumbIcon` de `switchListTile` como em `switch` |
| `radio`, `radioListTile` | `Radio`, `RadioListTile` | | `focusChange` (tile) | dentro de um `radioGroup`, que guarda o valor; `title`, `subtitle`, `secondary` (tile); `requestFocus`, `unfocus` |
| `slider` | `Slider` | | `changed`, `changeStart`, `changeEnd` | `requestFocus`, `unfocus`; `bind` (número) |
| `calendarDatePicker` | `CalendarDatePicker` | | `dateChanged`, `displayedMonthChanged` | `day`, `weekday` (templates com o local `details`); `bind` (o dia, ISO 8601) |
| `dropdownButton` | `DropdownButton` | | `changed`, `tap` | `items` (lista de `dropdownMenuItem`), `selectedItems` (lista), `hint`, `disabledHint`, `underline`, `icon`; `requestFocus`, `unfocus`; `bind` (o valor escolhido) |
| `dropdownMenuItem` | `DropdownMenuItem` | | `tap` | um filho |
| `dropdownMenu` | `DropdownMenu` | | `selected` | `dropdownMenuEntries` (lista de `dropdownMenuEntry`, lida como dados), `label`, `leadingIcon`, `trailingIcon`, `selectedTrailingIcon`; `requestFocus`, `unfocus`, `open`, `close`; `bind` (o valor escolhido) |
| `textField` | `TextField` | | `changed`, `submitted`, `editingComplete`, `tap`, `tapOutside`, `tapUpOutside` | os widgets de `decoration` (`prefixIcon`, `suffixIcon`, `label`...); `requestFocus`, `unfocus`, `animateTo`, `jumpTo`; `bind` (texto) |
| `textFormField` | `TextFormField` | | `changed`, `fieldSubmitted`, `saved`, `editingComplete`, `tap`, `tapOutside`, `tapUpOutside` | os widgets de `decoration`; `error` (um template com o local `errorText`); os métodos de `textField` mais `validate`, `save`, `reset`, `clearError`; `bind` (texto) |
| `dropdownButtonFormField` | `DropdownButtonFormField` | | `changed`, `tap`, `saved` | os slots de `dropdownButton` e de `decoration`; `error` (local `errorText`); `requestFocus`, `unfocus`, `validate`, `save`, `reset`, `clearError`; `bind` (o valor escolhido) |
| `dropdownMenuFormField` | `DropdownMenuFormField` | | `selected`, `saved` | os slots de `dropdownMenu`; `error` (local `errorText`); `requestFocus`, `unfocus`, `open`, `close`, `validate`, `save`, `reset`, `clearError`; `bind` (o valor escolhido) |
| `inputDatePickerFormField` | `InputDatePickerFormField` | | `dateSubmitted`, `dateSaved` | `requestFocus`, `unfocus`; `bind` (o dia, ISO 8601, escrito quando o campo é enviado ou o formulário é salvo) |
| `scaffold` | `Scaffold` | | `drawerChanged`, `endDrawerChanged` | `appBar`, `body`, `floatingActionButton`, `drawer`, `endDrawer`, `bottomNavigationBar`, `bottomSheet`, `persistentFooterButtons` (lista); `openDrawer`, `openEndDrawer`, `closeDrawer`, `closeEndDrawer` |
| `appBar` | `AppBar` | | | `leading`, `title`, `actions` (lista), `flexibleSpace`, `bottom` |
| `sliverAppBar` | `SliverAppBar` | `medium`, `large` | `stretchTrigger` | os slots de `appBar` |
| `bottomAppBar` | `BottomAppBar` | | | um filho; `shape` `circularNotchedRectangle` |
| `backButton`, `closeButton` | `BackButton`, `CloseButton` | | `pressed` (sem ele, a página faz pop) | |
| `bottomNavigationBar` | `BottomNavigationBar` | | `tap` | `items` (lista de `bottomNavigationBarItem`, lida como dados); `bind` (índice) |
| `navigationBar` | `NavigationBar` | | `destinationSelected` | `destinations` (lista de `navigationDestination`); `bind` (índice) |
| `navigationDrawer` | `NavigationDrawer` | | `destinationSelected` | vários filhos (`navigationDrawerDestination` e outros); `header`, `footer`; `bind` (índice) |
| `drawer`, `drawerHeader` | `Drawer`, `DrawerHeader` | | | um filho |
| `defaultTabController` | `DefaultTabController` | | | um filho; `animateTo` |
| `tabBar` | `TabBar` | `secondary` | `tap`, `hover`, `focusChange` (`{"value", "index"}`) | `tabs` (lista de `tab`); `animateTo`; `bind` (índice) |
| `tabBarView` | `TabBarView` | | | vários filhos; `animateTo`; `bind` (índice) |
| `tab` | `Tab` | | | um filho; `icon` |
| `card` | `Card` | `filled`, `outlined` | | um filho |
| `listTile` | `ListTile` | | `tap`, `longPress`, `focusChange` | `leading`, `title`, `subtitle`, `trailing`; `requestFocus`, `unfocus` |
| `expansionTile` | `ExpansionTile` | | `expansionChanged` | vários filhos; `leading`, `title`, `subtitle`, `trailing`; `expand`, `collapse`; `bind` (aberto) |
| `inkWell` | `InkWell` | | todo callback, com os detalhes em `event` | um filho; `requestFocus`, `unfocus` |
| `divider`, `verticalDivider` | `Divider`, `VerticalDivider` | | | |
| `selectableText` | `SelectableText` | `rich` | `tap`, `selectionChanged` | `textSpan`; `requestFocus`, `unfocus` |
| `tooltip` | `Tooltip` | | `triggered` | um filho; `richMessage` (um nó `textSpan`) |
| `alertDialog` | `AlertDialog` | | | `icon`, `title`, `content`, `actions` (lista) |
| `dialog` | `Dialog` | `fullscreen` | | um filho |
| `simpleDialog`, `simpleDialogOption` | `SimpleDialog`, `SimpleDialogOption` | | `pressed` (a opção) | vários filhos, `title`; um filho |
| `snackBar`, `snackBarAction` | `SnackBar`, `SnackBarAction` | | `visible`; `pressed` | `content`, `action` (um `snackBarAction`, lido como dados) |
| `circularProgressIndicator`, `linearProgressIndicator` | os indicadores de progresso | | | |
| `refreshIndicator` | `RefreshIndicator` | `noSpinner` | `refresh` (o spinner fica até os seus passos terminarem), `statusChange` | um filho; `show` |
| `defer`, `builderChild` | (de `coreWidgets`) | | | `placeholder`, `error` |

Cada componente é uma classe escrita à mão em `package:trama/widgets.dart`
cujo `fromJson` é o seu contrato, escrito a partir do construtor do
widget Flutter, então uma prop tem exatamente o nome e os valores do
Flutter. `inputFormatters` é uma lista dos formatters do Flutter
(`digitsOnly`, `singleLineFormatter`, `allow` e `deny` com um `pattern`,
`lengthLimit` com `maxLength`).

Um `appBar` no slot `appBar` de `scaffold`, e um `tabBar` em `bottom`,
assumem a altura que o seu nó pede (o `toolbarHeight`, a `tab` mais alta),
como faz um `PreferredSizeWidget` no Flutter; outro nó ali assume a altura
de uma toolbar.

A acessibilidade segue o Flutter: `semantics` nomeia e descreve qualquer
subárvore (um `gestureDetector` com um ícone precisa de um para ser
anunciado como botão), `checkbox` e `image` aceitam `semanticLabel`, os
indicadores de progresso `semanticsLabel`.

## Reaproveitar partes de uma tela {#reusing-parts-of-a-screen}

**Um `StatelessWidget` do DSL** agrupa widgets, como no Flutter. Ele é
embutido onde é usado:

```dart
final class PriceTag extends StatelessWidget {
  const PriceTag(this.price, {super.key});

  final String price; // a text: 'Free' or '\$$total'

  @override
  Widget build(BuildContext context) =>
      Text(price, style: const TextStyle.token('titleMedium'));
}
```

**Uma função helper** que devolve um widget ou uma ação funciona do mesmo
jeito. Helpers compartilhados por várias telas ficam em qualquer arquivo
de `lib/`.

A exportação avisa sobre subárvores repetidas de 300 bytes ou mais
(`repeated-subtree`); a correção é um `ForEach`, uma ação nomeada ou uma
função do documento.

**`Fallback`** mostra outro nó em apps que não têm um componente. Veja
[Contratos](./contracts.md#when-the-app-does-not-have-a-component).

**`Defer`** preenche um lugar com outra tela, carregada depois que esta
abre: um banner mantido por outro time, uma seção lenta. Ele tem o seu
próprio estado e params.

```dart
Defer(
  source: 'promo/banner',
  params: {'placement': const .literal('home')},
  placeholder: const SizedBox(height: 120),
  error: const SizedBox.shrink(),
)
```

**`HostSlot`** é um lugar que a página Flutter que mostra a tela preenche
com um widget próprio (`TramaScreen(hostSlots: {'promo': ...})`). O seu
filho aparece quando a página não dá nada. Veja
[Widgets Flutter dentro de telas trama](../app/flutter-and-trama.md#flutter-inside-trama).

```dart
const HostSlot(name: 'promo', child: Text('No offers today'))
```

## Ícones {#icons}

Um ícone viaja como os campos do `IconData` do Flutter: um code point e uma
fonte. `Icons` de `package:trama/widgets.dart` lista cerca de 150 ícones
Material comuns, com os nomes do Flutter. Qualquer outro glifo é escrito
com o seu code point, como no Flutter:

```dart
const Icon(Icons.search)
const Icon(IconData(0xe5d5, fontFamily: 'MaterialIcons'))
const Icon(IconData(0xe900, fontFamily: 'BrandIcons', fontPackage: 'brand_icons'))
```

```json
{"type": "icon", "icon": {"codePoint": 58727, "fontFamily": "MaterialIcons"}}
```

O app monta o `IconData` a partir do code point, então qualquer glifo de
uma fonte que ele inclua funciona sem uma tabela de nomes. Em troca, o
Flutter não consegue reduzir a fonte de ícones: todo `flutter build`
precisa de `--no-tree-shake-icons`.
Sem ele, os builds de Android, iOS e macOS param com um erro, e um build
web reduz a fonte em silêncio: os ícones das telas aparecem como
caixas vazias. Veja [Compilando o app](./flutter-app.md#building-the-app).

## Tokens de tema {#theme-tokens}

`Color.token('primary')` e `TextStyle.token('titleMedium')` nomeiam um
token do tema do app em vez de um valor fixo. Com
`materialComponents`, os tokens de cor são resolvidos no `ColorScheme`
do Material 3 (`primary`, `onPrimary`, `primaryContainer`, `secondary`,
`tertiary`, `error`, `surface`, `onSurface`, `surfaceContainerLowest` a
`surfaceContainerHighest`, `outline`...) e os tokens de texto no
`TextTheme` (`displayLarge` a `labelSmall`), em claro e escuro.

`TramaTheme` adiciona ou sobrescreve tokens na subárvore abaixo dele:

```dart
TramaTheme(
  colors: const {
    'primary': Color(0xFF1565C0),
    'brand.accent': Color(0xFF00897B),
  },
  textStyles: const {
    'hero': TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
  },
  child: const TramaScreen('shop/home'),
)
```

Em um builder seu, resolva uma cor com
`TramaStyle.colorOf(context, s.raw(node.color))` e um estilo de texto com
`TramaStyle.textStyleOf(context, s.raw(node.style))`.

## Substituir um builder pelo seu design system {#replacing-a-builder}

As telas dizem `"type": "filledButton"`; o app decide em qual widget isso
vira. Registre um builder seu para a mesma classe, depois do
conjunto, com `override: true`:

```dart
import 'package:trama/widgets.dart' as t;

final class BrandButtonBuilder extends TramaBuilder<t.FilledButton> {
  const BrandButtonBuilder();

  @override
  Widget build(BuildContext context, t.FilledButton node, TramaBuildScope s) {
    final enabled = s.watch(node.enabled) ?? true;
    final onPressed = enabled ? s.handler(node.onPressed) : null;
    final child = s.child(node.child);
    return switch (node.variant) {
      'tonal' => BrandSecondaryButton(onPressed: onPressed, child: child),
      _ => BrandPrimaryButton(onPressed: onPressed, child: child),
    };
  }
}

final registry = (TramaWidgets()
      ..use(materialComponents)
      ..node(t.FilledButton.fromJson, const BrandButtonBuilder(), override: true))
    .freeze();
```

A classe continua a de `package:trama`, então o contrato e as capacidades
do app não mudam. Cada nome pode ser sobrescrito uma vez.
Um arquivo Flutter que usa o DSL e o Flutter importa o DSL com um prefixo
(`as t`), porque os nomes são iguais.

## Sem Material {#without-material}

Um app com outro visual usa `widgetComponents` e registra os seus próprios
builders para os componentes que precisam de Material:

```dart
import 'package:trama/widgets.dart' as t;
import 'package:trama_components/widgets.dart';
import 'package:trama_flutter/trama_flutter.dart';

final registry = (TramaWidgets()
      ..use(widgetComponents)
      ..node(t.FilledButton.fromJson, const BrandButtonBuilder())
      ..node(t.TextField.fromJson, const BrandTextFieldBuilder()))
    .freeze();
```

Sem Material, os tokens de tema vêm só do `TramaTheme` mais próximo.
Uma tela que usa um componente que o app não registrou é ignorada em uma
versão compatível, como acontece com os seus próprios componentes.

## Componentes que guardam dados pessoais {#sensitive-components}

Um componente cujo valor é dado pessoal ou um segredo (uma senha, um número
de cartão) sobrescreve `sensitive` na sua classe:

```dart
@override
bool get sensitive => true;
```

A exportação então marca como sensível o estado que o seu `bind` escreve, e
o estado que os seus handlers de evento escrevem a partir de `event`.
Observers, logs e DevTools veem `[REDACTED]`; a tela e o builder mantêm o
valor real. Veja [Mantendo dados pessoais fora das observações](./flutter-app.md#redaction).

## As ações Material em JSON {#the-material-actions-in-json}

`materialComponents` implementa as ações Material de `package:trama`.
`showDialog` e `showModalBottomSheet` mostram um nó da tela
(`child`, com o seu estado), outra tela trama (`screen`) ou uma página do
app (`route`), com as opções das funções do Flutter; `as`
recebe o valor do `pop` dentro delas:

```json
{"do": "showDialog", "as": "ok", "barrierDismissible": false,
 "child": {"type": "alertDialog",
   "slots": {"title": {"type": "text", "data": "Delete?"},
             "actions": [{"type": "textButton", "on": {"pressed": [{"do": "pop", "result": true}]},
                          "children": [{"type": "text", "data": "Delete"}]}]}}}
{"do": "showModalBottomSheet", "screen": "address/picker", "showDragHandle": true, "as": "address"}
```

`showSnackBar` recebe um nó `snackBar` em `child`, ou o atalho
`content` (o texto) e `action` (o rótulo do seu botão); `as`
recebe por que fechou (`action`, `timeout`, `swipe`, `dismiss`, `hide`,
`remove`). `hideCurrentSnackBar`, `removeCurrentSnackBar` e
`clearSnackBars` agem no `ScaffoldMessenger` da tela. Uma sequência
cancelada por `restart` ou pela saída da tela fecha a sua snack bar.

```json
{"do": "showSnackBar", "content": "Saved", "action": "Undo", "as": "why"}
```

`showDatePicker`, `showDateRangePicker` e `showTimePicker` abrem os
seletores do Material com os parâmetros do Flutter; datas vão como texto
ISO 8601, um intervalo como `{"start": ..., "end": ...}` e uma hora como
`HH:mm`, e `as` recebe a escolha na mesma forma, ou `null` quando o
usuário cancela. Os seletores usam os `MaterialLocalizations` do app:

```json
{"do": "showDatePicker", "firstDate": "2026-01-01", "lastDate": "2026-12-31",
 "initialDate": {"$": "due"}, "as": "day"}
{"do": "showTimePicker", "initialTime": "08:30", "as": "time"}
```

Os presenters por trás deles são `dialog` (sobre `showDialog`),
`modalBottomSheet` (sobre `showModalBottomSheet`) e `snackBar` (sobre
`ScaffoldMessenger.showSnackBar`). Uma página Flutter abre uma tela trama
com os dois primeiros e recebe o valor do seu `pop`:

```dart
final confirmed = await showTramaDialog(
  context,
  'orders/confirm_cancel',
  params: {'orderId': order.id},
);

final filters = await showTramaModalBottomSheet(
  context,
  'search/filters',
  isScrollControlled: true,
  showDragHandle: true,
);
```

A tela dentro do diálogo enxerga o `TramaSharedScope` da página. Troque um
presenter com `registry.presenter('dialog', ..., override: true)`.
