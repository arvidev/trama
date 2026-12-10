<!-- Generated from https://trama.arvidev.com/docs/screens/built-in/; edit the site. -->

# Built-in components and actions

What a screen can use without anything of your own: about 130 components with the names and the props of Flutter, the actions and the functions of the expressions. They are the facilitators of trama: the app draws them with the builders of `trama_components`.

## Which builders the app registers

| In the app | What it draws |
| --- | --- |
| `materialComponents`  `package:trama_components/material.dart` | Every component and action of this page, with Material. |
| `widgetComponents`  `package:trama_components/widgets.dart` | The ones without the  (Material) mark, without Material. The marked ones need a builder of your design system. |

## Components

Each one is written as in Flutter, from `package:trama/widgets.dart`.  (Material): needs `materialComponents`.

### Layout (26)

`Align`, `AspectRatio`, `Center`, `ClipOval`, `ClipRRect`, `Column`, `ConstrainedBox`, `Container`, `DecoratedBox`, `Expanded`, `FittedBox`, `Flexible`, `FractionallySizedBox`, `IndexedStack`, `LayoutBuilder`, `Opacity`, `Padding`, `Positioned`, `Row`, `SafeArea`, `SizedBox`, `Spacer`, `Stack`, `Transform`, `Visibility`, `Wrap`

### Text, icons and images (5)

`Icon`, `Image`, `SelectableText` (Material), `Text`, `TextSpan`

### Buttons, chips and menus (16)

`ActionChip` (Material), `ButtonSegment` (Material), `Chip` (Material), `ChoiceChip` (Material), `ElevatedButton` (Material), `FilledButton` (Material), `FilterChip` (Material), `FloatingActionButton` (Material), `IconButton` (Material), `InputChip` (Material), `OutlinedButton` (Material), `PopupMenuButton` (Material), `PopupMenuDivider` (Material), `PopupMenuItem` (Material), `SegmentedButton` (Material), `TextButton` (Material)

### Forms and inputs (20)

`CalendarDatePicker` (Material), `Checkbox` (Material), `CheckboxListTile` (Material), `DropdownButton` (Material), `DropdownButtonFormField` (Material), `DropdownMenu` (Material), `DropdownMenuEntry` (Material), `DropdownMenuFormField` (Material), `DropdownMenuItem` (Material), `Form`, `FormField`, `InputDatePickerFormField` (Material), `Radio` (Material), `RadioGroup`, `RadioListTile` (Material), `Slider` (Material), `Switch` (Material), `SwitchListTile` (Material), `TextField` (Material), `TextFormField` (Material)

### Lists and scrolling (18)

`CustomScrollView`, `Dismissible`, `GridView`, `ListView`, `PageView`, `PinnedHeaderSliver`, `RefreshIndicator` (Material), `SingleChildScrollView`, `SliverAppBar` (Material), `SliverFillRemaining`, `SliverFixedExtentList`, `SliverGrid`, `SliverList`, `SliverMainAxisGroup`, `SliverPadding`, `SliverSafeArea`, `SliverToBoxAdapter`, `SliverVisibility`

### Structure and navigation (17)

`AppBar` (Material), `BackButton` (Material), `BottomAppBar` (Material), `BottomNavigationBar` (Material), `BottomNavigationBarItem` (Material), `CloseButton` (Material), `DefaultTabController` (Material), `Drawer` (Material), `DrawerHeader` (Material), `NavigationBar` (Material), `NavigationDestination` (Material), `NavigationDrawer` (Material), `NavigationDrawerDestination` (Material), `Scaffold` (Material), `Tab` (Material), `TabBar` (Material), `TabBarView` (Material)

### Surfaces, dialogs and feedback (13)

`AlertDialog` (Material), `Card` (Material), `CircularProgressIndicator` (Material), `Dialog` (Material), `Divider` (Material), `ExpansionTile` (Material), `LinearProgressIndicator` (Material), `ListTile` (Material), `SimpleDialog` (Material), `SimpleDialogOption` (Material), `SnackBar` (Material), `SnackBarAction` (Material), `VerticalDivider` (Material)

### Gestures, animation and accessibility (11)

`AnimatedContainer`, `AnimatedCrossFade`, `AnimatedOpacity`, `AnimatedSize`, `AnimatedSwitcher`, `GestureDetector`, `Hero`, `InkWell` (Material), `PopScope`, `Semantics`, `Tooltip` (Material)

### Of trama (3)

`Defer`, `HostSlot`, `Fallback`

## Actions

Written with `Do`. The first two groups are in [Actions and events](https://trama.arvidev.com/docs/screens/actions/); services and navigation are in section 4.

### State and flow

`set`, `Do.all`, `Do.when`, `Do.parallel`, `Do.unawaited`, `Do.run`, `Do.returns`, `Do.nothing`

### Events and nodes

`Do.emit`, `Do.emitSensitive`, `Do.method`

### Services of the app

`Do.get`, `Do.post`, `Do.put`, `Do.patch`, `Do.delete`, `Do.fetch`

### Feeds

`feed.loadMore()`, `feed.refresh()`

### Navigation

`Do.push`, `Do.pushNamed`, `Do.pushReplacement`, `Do.pushReplacementNamed`, `Do.pushAndRemoveUntil`, `Do.pushNamedAndRemoveUntil`, `Do.popAndPush`, `Do.popAndPushNamed`, `Do.pop`, `Do.maybePop`, `Do.popUntil`, `Do.canPop`, `Do.showGeneralDialog`

### Material

`Do.showDialog` (Material), `Do.showAdaptiveDialog` (Material), `Do.showModalBottomSheet` (Material), `Do.showSnackBar` (Material), `Do.hideCurrentSnackBar` (Material), `Do.removeCurrentSnackBar` (Material), `Do.clearSnackBars` (Material), `Do.showDatePicker` (Material), `Do.showDateRangePicker` (Material), `Do.showTimePicker` (Material)

A dialog, then a snack bar:

`foo_screen.dart`:

```dart
import 'package:trama/widgets.dart';

final class FooScreen extends Screen {
  FooScreen() : super('foo/home');

  late final confirm = local<bool?>('confirm');

  @override
  Widget build() => FilledButton(
    key: const Key('delete'),
    onPressed: Do.showDialog(
      builder: (context) => AlertDialog(
        title: const Text('Delete the foo?'),
        actions: [
          TextButton(
            onPressed: Do.pop(const .literal(false)),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: Do.pop(const .literal(true)),
            child: const Text('Delete'),
          ),
        ],
      ),
      into: confirm,
    ).then(
      Do.when(
        confirm,
        then: Do.showSnackBar(const SnackBar(content: Text('Deleted'))),
      ),
    ),
    child: const Text('Delete'),
  );
}
```

Generated JSON: `foo/home`:

```json
{
  "sdui": 1,
  "id": "foo/home",
  "root": {
    "type": "filledButton",
    "id": "delete",
    "on": {
      "pressed": [
        {
          "do": "showDialog",
          "child": {
            "type": "alertDialog",
            "slots": {
              "title": {
                "type": "text",
                "data": "Delete the foo?"
              },
              "actions": [
                {
                  "type": "textButton",
                  "on": {
                    "pressed": [
                      {
                        "do": "pop",
                        "result": false
                      }
                    ]
                  },
                  "children": [
                    {
                      "type": "text",
                      "data": "Cancel"
                    }
                  ]
                },
                {
                  "type": "filledButton",
                  "on": {
                    "pressed": [
                      {
                        "do": "pop",
                        "result": true
                      }
                    ]
                  },
                  "children": [
                    {
                      "type": "text",
                      "data": "Delete"
                    }
                  ]
                }
              ]
            }
          },
          "as": "confirm"
        },
        {
          "do": "if",
          "when": "confirm",
          "then": [
            {
              "do": "showSnackBar",
              "child": {
                "type": "snackBar",
                "slots": {
                  "content": {
                    "type": "text",
                    "data": "Deleted"
                  }
                }
              }
            }
          ]
        }
      ]
    },
    "children": [
      {
        "type": "text",
        "data": "Delete"
      }
    ]
  }
}
```

## Functions of the expressions (41)

The functions the app evaluates; the Dart methods of [State and expressions](https://trama.arvidev.com/docs/screens/state/) write them for you.

`abs`, `all`, `any`, `append`, `ceil`, `clamp`, `contains`, `endsWith`, `filter`, `find`, `first`, `floor`, `int`, `isEmpty`, `isNotEmpty`, `join`, `keys`, `last`, `len`, `lower`, `map`, `max`, `merge`, `min`, `num`, `put`, `range`, `removeAt`, `replace`, `reverse`, `round`, `skip`, `sort`, `split`, `startsWith`, `str`, `sum`, `take`, `trim`, `upper`, `values`

## Next

[Testing screens](https://trama.arvidev.com/docs/screens/testing/)

Source: https://trama.arvidev.com/docs/screens/built-in/
