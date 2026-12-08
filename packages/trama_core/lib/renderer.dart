/// Internal building blocks for renderers and tests: scopes, the state
/// store, node expansion ([expandNodes], [instantiateTemplate]), paths and
/// the definitions the classes of the components and actions compile to
/// ([ComponentDefinition], [ActionDefinition], registered with
/// [RegistryDefinitions]).
/// The decoded protocol tree ([TramaNode], [TramaValue], [ActionStep])
/// comes from `package:trama_core/trama.dart`, re-exported here.
///
/// A renderer (such as `trama_flutter`) expands the nodes of a
/// [TramaSession] in a [Scope], resolves their props with
/// `session.resolve`, records what it read in a [Tracker] and subscribes to
/// those paths to rebuild:
///
/// ```dart
/// final tracker = Tracker();
/// for (final instance in expandNodes(
///   session,
///   [session.document.root],
///   TramaSession.rootScope,
///   tracker,
/// )) {
///   final text = instance.node.props['text'];
///   if (text != null) print(session.resolve(text, instance.scope));
/// }
/// session.subscribe(tracker.deps, rebuild);
/// ```
///
/// This library re-exports `package:trama_core/trama.dart` and has no stability
/// promise; apps should use `package:trama_core/trama.dart` instead.
library;

export 'src/application/eval/scope.dart';
export 'src/author/author.dart'
    show
        CompiledProp,
        NodeEvent,
        NodeRef,
        NodeRefList,
        NodeTemplate,
        compiledBindOf,
        compiledPropOf,
        decodedExpr,
        decodedLambda,
        decodedNodeArgument,
        decodedValue,
        decodeNode,
        lambdaArgumentOf,
        lambdaPropOf,
        literalJsonOf,
        plainArgument,
        templateOf;
export 'src/application/actions/action_call.dart' show ActionHandler;
export 'src/application/ports/tools.dart';
export 'src/application/registry/definitions.dart'
    show ActionDefinition, ComponentDefinition, tramaActions;
export 'src/application/registry/registry.dart' show RegistryDefinitions;
export 'src/application/render/node_expander.dart';
export 'src/application/state/store.dart';
export 'src/domain/protocol/path.dart';
export 'src/domain/values.dart'
    show tramaEquals, tramaIsPrimitive, tramaTypeName;
export 'trama.dart';
