/// The base of the authoring DSL of trama: screens written in pure Dart,
/// with the widget names of Flutter, that generate the JSON documents of
/// the protocol.
///
/// This library has the base ([Screen], [Node], [StatelessWidget],
/// [ForEach], [Visibility], [Fallback], [Defer], [HostSlot], `Do`,
/// expressions and values). The
/// classes of the basic components ([Node]s such as `Text`, `Column` and
/// `FilledButton`) live in `package:trama/widgets.dart`, which re-exports
/// this library; screens packages import that one.
///
/// A screen written here never runs on the device as Dart. `Screen.toJson`
/// walks the widget tree once and produces a document (nodes, state,
/// expressions, actions); the app downloads that document and renders it
/// with its own components. Everything that has to change at runtime is an
/// [Expr]: a [state], a [param], `env`, an item of [ForEach] or a
/// computation over them. Dart code only decides the *shape* of the screen.
///
/// ## A screens package
///
/// A screens package is a pure Dart package that depends on `trama` (and on
/// the contract packages of its design system), which brings this package:
///
/// ```text
/// pubspec.yaml
/// lib/catalog.dart             final catalog = TramaCatalog(...)  (optional)
/// lib/screens/home.dart        final screen = Screen(...)
/// lib/screens/cart/detail.dart final screen = Screen(...)
/// lib/screens/_shared.dart     helpers: files starting with "_" are skipped
/// ```
///
/// `trama export --out build/trama` generates every screen, checks
/// it and writes `build/trama/<namespace>/manifest.json` plus one file per
/// screen, named by its hash.
///
/// ## A complete screen
///
/// ```dart
/// import 'package:trama/widgets.dart';
///
/// const api = ServiceSpec('shop.api');
///
/// final id = param<String>('id');
/// final quantity = state('quantity', 1);
/// final product = state<Map<String, Object?>?>('product', null);
///
/// final response = local<HttpResult>('response');
///
/// final total = DocFunction<num>(
///   'total',
///   (Expr<num> price, Expr<num> qty) => price * qty,
/// );
///
/// final screen = Screen(
///   id: 'shop/product',
///   params: [id],
///   onInit: Do.get(api, '/products/$id', into: response)
///       .then(Do.set(product, response.body)),
///   build: () => Column(
///     spacing: 12,
///     children: [
///       Text('${product['name']}', key: const Key('name')),
///       Text('Total: ${total(product['price'], quantity)}'),
///       FilledButton(
///         onPressed: Do.set(quantity, quantity + 1),
///         child: const Text('+'),
///       ),
///       FilledButton(
///         onPressed: Do.pop(quantity),
///         child: const Text('Add to cart'),
///       ),
///     ],
///   ),
/// );
/// ```
///
/// ## What is checked, and when
///
/// - While generating (the DSL throws [AuthorException]): props, events,
///   slots and children against each [ComponentSpec], arguments of actions
///   against their [ActionSpec], `fetch` paths, navigation targets and the
///   `params` of a target [Screen], misplaced [Return], undeclared
///   parameters, names that hide each other, `==` on expressions.
/// - At export (`trama export`): the generated JSON is parsed and
///   validated against the catalog of the package (merged with the basic
///   one) and the extra `validators`, so unknown state, components outside
///   the catalog, unknown services, wrong argument types and the
///   parameters of navigation targets are reported with stable codes; big
///   screens and repeated subtrees get warnings.
library;

export 'src/author/author.dart'
    hide
        GeneratedScreen,
        containsExpression,
        failAuthoring,
        generateWithSources,
        recordSources;
export 'src/domain/contract/catalog.dart';
export 'src/domain/contract/prop_type.dart';
export 'src/domain/contract/specs.dart';
export 'src/domain/protocol/event_handler.dart' show EventPolicy;
export 'src/domain/protocol/feed.dart' show FeedPaging;
export 'src/domain/protocol/route_match.dart';
