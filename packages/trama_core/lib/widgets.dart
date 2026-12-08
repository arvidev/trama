/// The base of the authoring DSL of trama: screens written in pure Dart,
/// with the widget names of Flutter, that generate the JSON documents of
/// the protocol.
///
/// This library has the base ([Screen], [TramaModule], [TramaWidget],
/// [TramaAction], [StatelessWidget], [ForEach], [Visibility], [Fallback],
/// [Defer], [HostSlot], `Do`, expressions and values). The classes of the
/// basic components ([TramaWidget]s such as `Text`, `Column` and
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
/// the contract packages of its design system), which brings this package.
/// Its screens are classes that extend [Screen], in any folder of `lib/`,
/// and each [TramaModule] lists the screens of one namespace:
///
/// ```dart
/// final class ShopModule extends TramaModule {
///   @override
///   String get namespace => 'shop';
///
///   @override
///   List<Screen> get screens => [ProductScreen(), CartScreen()];
/// }
/// ```
///
/// `trama export --out build/trama` scans `lib/` for the modules, generates
/// every screen they list, checks it and writes
/// `build/trama/<namespace>/manifest.json` plus one file per screen, named
/// by its hash.
///
/// ## A complete screen
///
/// ```dart
/// import 'package:trama/widgets.dart';
///
/// const api = ServiceSpec('shop.api');
///
/// final class ProductScreen extends Screen {
///   ProductScreen() : super('shop/product');
///
///   late final productId = param<String>('id');
///   late final quantity = state('quantity', 1);
///   late final product = state<Map<String, Object?>?>('product', null);
///
///   late final total = DocFunction<num>(
///     'total',
///     (Expr<num> price, Expr<num> qty) => price * qty,
///   );
///
///   @override
///   List<ParamRef<Object?>> get params => [productId];
///
///   @override
///   Action get onInit {
///     final response = local<HttpResult>('response');
///     return Do.get(api, '/products/$productId', into: response)
///         .then(Do.set(product, response.body));
///   }
///
///   @override
///   Widget build() => Column(
///     spacing: 12,
///     children: [
///       Text('${product['name']}', key: const Key('name')),
///       Text('Total: ${total(product['price'], quantity)}'),
///       FilledButton(
///         onPressed: Do.set(quantity, quantity + const .literal(1)),
///         child: const Text('+'),
///       ),
///       FilledButton(
///         onPressed: Do.pop(quantity),
///         child: const Text('Add to cart'),
///       ),
///     ],
///   );
/// }
/// ```
///
/// ## What is checked, and when
///
/// - While generating (the DSL throws [AuthorException]): children, parents
///   and ancestors against each [TramaWidget], the arguments of the SDK
///   actions, `fetch` paths, navigation targets and the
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
        BuilderTemplate,
        CompiledProp,
        ExprTemplate,
        GeneratedScreen,
        HostAction,
        NodeEvent,
        NodeRef,
        NodeRefList,
        NodeTemplate,
        compiledBindOf,
        compiledPropOf,
        containsExpression,
        decodedExpr,
        decodedLambda,
        decodedNodeArgument,
        decodedValue,
        decodeNode,
        failAuthoring,
        generateWithSources,
        lambdaArgumentOf,
        lambdaPropOf,
        literalJsonOf,
        plainArgument,
        recordSources,
        templateOf;
export 'src/domain/contract/catalog.dart';
export 'src/domain/contract/prop_type.dart';
export 'src/domain/contract/specs.dart';
export 'src/domain/contract/validator.dart';
export 'src/domain/protocol/event_handler.dart' show EventPolicy;
export 'src/domain/protocol/feed.dart' show FeedPaging;
export 'src/domain/protocol/route_match.dart';
