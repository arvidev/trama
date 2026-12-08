/// The authoring DSL of trama with the basic components: screens written
/// in pure Dart, with the widget names of Flutter, that generate the JSON
/// documents of the protocol.
///
/// This library re-exports `package:trama_core/widgets.dart` (`Screen`,
/// `TramaModule`, `TramaWidget`, `TramaAction`, `StatelessWidget`,
/// `ForEach`, `Defer`, `Do`, expressions and values) and adds a class for
/// each component, with the name and the
/// constructors of Flutter: the widgets without Material ([Align],
/// [Column], [Container], [Stack], [Positioned], [Transform], [Wrap],
/// [LayoutBuilder], [Text], [TextSpan], [Image], [Icon], [ListView],
/// [GridView], [PageView], [CustomScrollView], [SliverList],
/// [SliverGrid], [Dismissible], the implicit animations such as
/// [AnimatedContainer] and [AnimatedSwitcher], [Hero], [GestureDetector],
/// [Semantics], [PopScope], [RadioGroup], [Form], [FormField] and the
/// others of the catalog)
/// and the Material ones ([Scaffold], [AppBar], [SliverAppBar],
/// [NavigationBar], [BottomNavigationBar], [NavigationDrawer], [Drawer],
/// [TabBar], [TabBarView], [Card], [ListTile], [ExpansionTile], [InkWell],
/// [Tooltip], [SelectableText], [AlertDialog], [Dialog], [SnackBar],
/// [RefreshIndicator], the buttons ([ElevatedButton], [FilledButton],
/// [IconButton], [FloatingActionButton], [PopupMenuButton],
/// [SegmentedButton]...), the chips, [TextField], [DropdownButton],
/// [DropdownMenu], the form fields ([TextFormField],
/// [DropdownButtonFormField], [DropdownMenuFormField],
/// [InputDatePickerFormField]), [Checkbox], [Radio], [Slider], [Switch],
/// [CalendarDatePicker], [Divider], the progress indicators and the others
/// of the catalog), the
/// enums of Flutter they take (such as [Clip]) and [Icons], the most used
/// Material icons by the code points of their glyphs (any other glyph is
/// `IconData(0xe5d5, fontFamily: 'MaterialIcons')`).
///
/// The Material actions are members of `Do` ([MaterialDo]):
/// `Do.showDialog`, `Do.showModalBottomSheet`, `Do.showSnackBar`,
/// `Do.hideCurrentSnackBar`, `Do.removeCurrentSnackBar`,
/// `Do.clearSnackBars`, `Do.showDatePicker`, `Do.showDateRangePicker` and
/// `Do.showTimePicker`. Dates and times are text: `'2026-12-04'` and
/// `'14:30'`.
///
/// [Visibility] keeps the API of Flutter: with no `maintain` prop nor
/// `replacement` it writes an `if` on its child, as the `Visibility` of
/// `package:trama_core/widgets.dart` does; otherwise it writes a
/// `visibility` node.
///
/// ```dart
/// import 'package:trama/widgets.dart';
///
/// final class CounterScreen extends Screen {
///   CounterScreen() : super('shop/counter');
///
///   late final count = state('count', 0);
///
///   @override
///   Widget build() => Column(
///     spacing: 12,
///     children: [
///       Text('Count: $count'),
///       FilledButton(
///         onPressed: Do.set(count, count + const .literal(1)),
///         child: const Text('+'),
///       ),
///     ],
///   );
/// }
///
/// final class ShopModule extends TramaModule {
///   @override
///   String get namespace => 'shop';
///
///   @override
///   List<Screen> get screens => [CounterScreen()];
/// }
/// ```
///
/// A screens package depends on `trama` and runs `trama export`, which
/// finds the modules anywhere in `lib/`.
library;

export 'package:trama_core/widgets.dart' hide Visibility;

export 'src/enums.dart';
export 'src/icons.dart';
export 'src/material_do.dart';
export 'src/nodes/nodes.dart' hide basicNodes;
