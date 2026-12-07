---
title: Componentes
description: Todos os componentes do catálogo do trama, com seu widget do Flutter, variants, eventos, slots, métodos e bind.
---

# Referência dos componentes

Os componentes do trama têm os nomes do Flutter: o `type` é o nome da classe
em lower camel case (`Container` é `container`), as props são os parâmetros
do construtor (`mainAxisAlignment`), os eventos são os callbacks sem `on`
(`onPressed` é `pressed`) e um construtor nomeado é uma `variant`
(`FilledButton.tonal` é `"variant": "tonal"`). Os specs deles estão no
`basicCatalog` do `package:trama` (`textSpec`, `filledButtonSpec`...), as
classes da DSL em `package:trama/widgets.dart`, e os builders no
`trama_components`: `widgetComponents` desenha os que não são Material,
`materialComponents` desenha todos. Como as props são escritas em JSON está
em [Componentes](../guides/components.md#how-props-are-written).

## O catálogo {#the-catalog}

Os componentes sem Material aceitam todo parâmetro do construtor Flutter
deles que tenha forma em JSON, com o mesmo nome; a tabela lista as variants,
eventos, slots, métodos e o `bind`. Os parâmetros deixados de fora são
código (controllers, callbacks que respondem na hora, clippers
personalizados e builders de transição), os depreciados e o `restorationId`.

| Componente | Flutter | Variants | Eventos | Filhos, slots, métodos, bind |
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
| `icon` | `Icon` | | | `icon` é um nome registrado |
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
| `animatedSwitcher` | `AnimatedSwitcher` | | | mostra o primeiro filho visível: um ramo de `if` ou uma key nova de `for` entra com fade |
| `hero` | `Hero` | | | um filho |
| `gestureDetector` | `GestureDetector` | | todo callback (`tap`, `tapDown`, `longPressStart`, `panUpdate`, `scaleUpdate`...), com os detalhes em `event` | um filho |
| `semantics` | `Semantics` | | `tap`, `longPress`, `increase`, `setText`... | um filho |
| `popScope` | `PopScope` | | `popInvokedWithResult` (`{"didPop": ..., "result": ...}`) | um filho |
| `radioGroup` | `RadioGroup` | | `changed` | um filho; `bind` (o valor selecionado) |
| `form` | `Form` | | `changed`, `popInvokedWithResult` | um filho; `validate` (diz se todo campo é válido), `save`, `reset`, `clearError` |
| `formField` | `FormField` | | `saved`, `reset` | um filho, um template com o local `field` (`value`, `errorText`, `hasError`, `isValid`, `hasInteractedByUser`); `validate`, `save`, `reset`, `clearError`, `didChange`; `bind` (qualquer valor) |
| `elevatedButton` | `ElevatedButton` | `icon` | `pressed`, `longPress`, `hover`, `focusChange` | um filho; `icon`, `label`; `requestFocus`, `unfocus` |
| `filledButton` | `FilledButton` | `icon`, `tonal`, `tonalIcon` | `pressed`, `longPress`, `hover`, `focusChange` | um filho; `icon`, `label`; `requestFocus`, `unfocus` |
| `outlinedButton`, `textButton` | `OutlinedButton`, `TextButton` | `icon` | `pressed`, `longPress`, `hover`, `focusChange` | um filho; `icon`, `label`; `requestFocus`, `unfocus` |
| `floatingActionButton` | `FloatingActionButton` | `small`, `large`, `extended` | `pressed` | um filho; `icon`, `label`; `requestFocus`, `unfocus` |
| `iconButton` | `IconButton` | `filled`, `filledTonal`, `outlined` | `pressed`, `longPress`, `hover` | `icon`, `selectedIcon`; `requestFocus`, `unfocus` |
| `popupMenuButton` | `PopupMenuButton` | | `opened`, `selected`, `canceled` | um filho; `icon`, `items` (lista de `popupMenuItem` e `popupMenuDivider`); `showButtonMenu`; `bind` (o valor escolhido) |
| `popupMenuItem`, `popupMenuDivider` | `PopupMenuItem`, `PopupMenuDivider` | | `tap` (o item) | um filho |
| `segmentedButton` | `SegmentedButton` | | `selectionChanged` | `segments` (lista de `buttonSegment`, lida como dado), `selectedIcon`; `bind` (lista de valores) |
| `actionChip` | `ActionChip` | `elevated` | `pressed` | `avatar`, `label`; `requestFocus`, `unfocus` |
| `chip` | `Chip` | | `deleted` | `avatar`, `label`, `deleteIcon`; `requestFocus`, `unfocus` |
| `choiceChip`, `filterChip` | `ChoiceChip`, `FilterChip` | `elevated` | `selected`; `deleted` (filter) | `avatar`, `label`, `deleteIcon` (filter); `requestFocus`, `unfocus`; `bind` (selecionado) |
| `inputChip` | `InputChip` | | `selected`, `deleted`, `pressed` | `avatar`, `label`, `deleteIcon`; `requestFocus`, `unfocus`; `bind` (selecionado) |
| `checkbox`, `switch` | `Checkbox`, `Switch` | | `changed`; `focusChange` e os erros de imagem (switch) | `requestFocus`, `unfocus`; `bind` (booleano) |
| `checkboxListTile`, `switchListTile` | `CheckboxListTile`, `SwitchListTile` | | `changed`, `focusChange` | `title`, `subtitle`, `secondary`; `requestFocus`, `unfocus`; `bind` (booleano) |
| `radio`, `radioListTile` | `Radio`, `RadioListTile` | | `focusChange` (tile) | dentro de um `radioGroup`, que guarda o valor; `title`, `subtitle`, `secondary` (tile); `requestFocus`, `unfocus` |
| `slider` | `Slider` | | `changed`, `changeStart`, `changeEnd` | `requestFocus`, `unfocus`; `bind` (número) |
| `calendarDatePicker` | `CalendarDatePicker` | | `dateChanged`, `displayedMonthChanged` | `day`, `weekday` (templates com o local `details`); `bind` (o dia, ISO 8601) |
| `dropdownButton` | `DropdownButton` | | `changed`, `tap` | `items` (lista de `dropdownMenuItem`), `selectedItems` (lista), `hint`, `disabledHint`, `underline`, `icon`; `requestFocus`, `unfocus`; `bind` (o valor escolhido) |
| `dropdownMenuItem` | `DropdownMenuItem` | | `tap` | um filho |
| `dropdownMenu` | `DropdownMenu` | | `selected` | `dropdownMenuEntries` (lista de `dropdownMenuEntry`, lida como dado), `label`, `leadingIcon`, `trailingIcon`, `selectedTrailingIcon`; `requestFocus`, `unfocus`, `open`, `close`; `bind` (o valor escolhido) |
| `textField` | `TextField` | | `changed`, `submitted`, `editingComplete`, `tap`, `tapOutside`, `tapUpOutside` | os widgets de `decoration` (`prefixIcon`, `suffixIcon`, `label`...); `requestFocus`, `unfocus`, `animateTo`, `jumpTo`; `bind` (texto) |
| `textFormField` | `TextFormField` | | `changed`, `fieldSubmitted`, `saved`, `editingComplete`, `tap`, `tapOutside`, `tapUpOutside` | os widgets de `decoration`; `error` (um template com o local `errorText`); os métodos de `textField` mais `validate`, `save`, `reset`, `clearError`; `bind` (texto) |
| `dropdownButtonFormField` | `DropdownButtonFormField` | | `changed`, `tap`, `saved` | os slots de `dropdownButton` e de `decoration`; `error` (local `errorText`); `requestFocus`, `unfocus`, `validate`, `save`, `reset`, `clearError`; `bind` (o valor escolhido) |
| `dropdownMenuFormField` | `DropdownMenuFormField` | | `selected`, `saved` | os slots de `dropdownMenu`; `error` (local `errorText`); `requestFocus`, `unfocus`, `open`, `close`, `validate`, `save`, `reset`, `clearError`; `bind` (o valor escolhido) |
| `inputDatePickerFormField` | `InputDatePickerFormField` | | `dateSubmitted`, `dateSaved` | `requestFocus`, `unfocus`; `bind` (o dia, ISO 8601, gravado quando o campo é enviado ou o formulário é salvo) |
| `scaffold` | `Scaffold` | | `drawerChanged`, `endDrawerChanged` | `appBar`, `body`, `floatingActionButton`, `drawer`, `endDrawer`, `bottomNavigationBar`, `bottomSheet`, `persistentFooterButtons` (lista); `openDrawer`, `openEndDrawer`, `closeDrawer`, `closeEndDrawer` |
| `appBar` | `AppBar` | | | `leading`, `title`, `actions` (lista), `flexibleSpace`, `bottom` |
| `sliverAppBar` | `SliverAppBar` | `medium`, `large` | `stretchTrigger` | os slots de `appBar` |
| `bottomAppBar` | `BottomAppBar` | | | um filho; `shape` `circularNotchedRectangle` |
| `backButton`, `closeButton` | `BackButton`, `CloseButton` | | `pressed` (sem ele, a página dá pop) | |
| `bottomNavigationBar` | `BottomNavigationBar` | | `tap` | `items` (lista de `bottomNavigationBarItem`, lida como dado); `bind` (índice) |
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
| `snackBar`, `snackBarAction` | `SnackBar`, `SnackBarAction` | | `visible`; `pressed` | `content`, `action` (um `snackBarAction`, lido como dado) |
| `circularProgressIndicator`, `linearProgressIndicator` | os indicadores de progresso | | | |
| `refreshIndicator` | `RefreshIndicator` | `noSpinner` | `refresh` (o spinner fica até seus passos terminarem), `statusChange` | um filho; `show` |
| `defer`, `builderChild` | (do `coreWidgets`) | | | `placeholder`, `error` |

Os contratos são escritos pelo `tool/catalog_gen` a partir dos construtores
do SDK do Flutter, então uma prop tem exatamente o nome e os valores do
Flutter. `inputFormatters` é uma lista dos formatters do Flutter
(`digitsOnly`, `singleLineFormatter`, `allow` e `deny` com um `pattern`,
`lengthLimit` com `maxLength`).

Um `appBar` no slot `appBar` do `scaffold`, e um `tabBar` em `bottom`,
ficam com a altura que o nó deles pede (o `toolbarHeight`, o `tab` mais
alto), como um `PreferredSizeWidget` faz no Flutter; outro nó ali fica com a
altura de uma toolbar.

A acessibilidade segue o Flutter: `semantics` nomeia e descreve qualquer
subárvore (um `gestureDetector` com um ícone precisa de um para ser
anunciado como botão), `checkbox` e `image` aceitam `semanticLabel`, e os
indicadores de progresso `semanticsLabel`.

## As ações do Material em JSON {#the-material-actions-in-json}

`materialComponents` implementa as ações do Material do `package:trama`.
`showDialog` e `showModalBottomSheet` mostram um nó da tela (`child`, com o
estado dela), outra tela do trama (`screen`) ou uma página do app (`route`),
com as opções das funções do Flutter; `as` recebe o valor do `pop` lá
dentro:

```json
{"do": "showDialog", "as": "ok", "barrierDismissible": false,
 "child": {"type": "alertDialog",
   "slots": {"title": {"type": "text", "data": "Delete?"},
             "actions": [{"type": "textButton", "on": {"pressed": [{"do": "pop", "result": true}]},
                          "children": [{"type": "text", "data": "Delete"}]}]}}}
{"do": "showModalBottomSheet", "screen": "address/picker", "showDragHandle": true, "as": "address"}
```

`showSnackBar` recebe um nó `snackBar` em `child`, ou o atalho `content` (o
texto) e `action` (o rótulo do botão); `as` recebe o motivo do fechamento
(`action`, `timeout`, `swipe`, `dismiss`, `hide`, `remove`).
`hideCurrentSnackBar`, `removeCurrentSnackBar` e `clearSnackBars` agem sobre
o `ScaffoldMessenger` da tela. Uma sequência cancelada por `restart` ou pela
saída da tela fecha seu snack bar.

```json
{"do": "showSnackBar", "content": "Saved", "action": "Undo", "as": "why"}
```

`showDatePicker`, `showDateRangePicker` e `showTimePicker` abrem os pickers
do Material com os parâmetros do Flutter; datas vão como texto ISO 8601, um
intervalo como `{"start": ..., "end": ...}` e um horário como `HH:mm`, e
`as` recebe a escolha na mesma forma, ou `null` quando o usuário cancela.
Os pickers usam as `MaterialLocalizations` do app:

```json
{"do": "showDatePicker", "firstDate": "2026-01-01", "lastDate": "2026-12-31",
 "initialDate": {"$": "due"}, "as": "day"}
{"do": "showTimePicker", "initialTime": "08:30", "as": "time"}
```

Os presenters por trás deles são `dialog` (sobre `showDialog`),
`modalBottomSheet` (sobre `showModalBottomSheet`) e `snackBar` (sobre
`ScaffoldMessenger.showSnackBar`). Uma página Flutter abre uma tela do trama
com os dois primeiros e recebe o valor do `pop` dela:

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
