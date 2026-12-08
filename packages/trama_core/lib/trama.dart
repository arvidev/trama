/// The pure Dart core of trama, a Server-Driven UI SDK: no Flutter, and a
/// single pure Dart dependency (`pointycastle`, the AES-256-GCM of the
/// encrypted cache), so it runs in apps, on servers (BFF) and in build
/// pipelines.
///
/// The contracts of the components (the `basicCatalog`) and their DSL
/// classes live in `package:trama`, which re-exports this library; here are
/// the protocol, the core and the [coreCatalog] (`defer`, the built-in
/// functions and the SDK effects).
///
/// ## The flow
///
/// ```text
/// screens package (DSL)  ----trama export---->     JSON + manifest.json
///        |                                                  |
///  Screen + TramaModule                             CDN / blob storage
///                                                           |
/// app: TramaRegistry --freeze--> RegistrySnapshot     TramaRepository.load
///        (contracts + implementations)          manifest -> candidate -> file
///                                                           |
///                                         TramaSession(document, params, env)
///                                    start -> on.init -> render -> events -> actions
///                                                           |
///                                     fetch -> TramaService, push/pop   -> TramaNavigator
/// ```
///
/// 1. A screens package writes `Screen` classes with
///    `package:trama/widgets.dart`, lists them in `TramaModule`s and exports
///    them to JSON files addressed by SHA-256 plus a [Manifest] per
///    namespace (one per module).
/// 2. The app builds a [TramaRegistry] with the components, actions,
///    functions and services it offers (each with its contract) and the
///    extensions it wants (middlewares, observers, validators, codec).
/// 3. A [TramaRepository] reads the manifest, picks the newest candidate the
///    app's [Capabilities] can open, reads the file by hash (cache first)
///    and decodes it into a [TramaDocument].
/// 4. A [TramaSession] runs the document: state, `env`, `params`,
///    expressions and actions. `fetch` reaches a named [TramaService];
///    `push`, `pop` and the other navigation actions reach a
///    [TramaNavigator].
///
/// ```dart
/// final registry = (TramaRegistry<void>()
///       ..use(coreFunctions)
///       ..use(sdkActions))
///     .freeze();
/// final document = TramaDocument.parse({
///   'sdui': 1,
///   'id': 'shop/hello',
///   'state': {'count': 0},
///   'root': {'type': 'text', 'text': {r'$': r"'Count: ${count}'"}},
/// });
/// final session = TramaSession(
///   document: document,
///   functions: registry.functions,
///   actions: registry.actions,
///   extensions: registry.extensions,
/// );
/// await session.start();
/// session.write('count', 1);
/// print(session.read('count')); // 1
/// ```
///
/// ## Which library
///
/// | Library | For |
/// |---|---|
/// | `package:trama_core/trama.dart` | apps and servers: documents, contracts, registry, session, loading, validation, manifest, ports, middlewares and adapters |
/// | `package:trama_core/widgets.dart` | the base of the authoring DSL; screens packages import `package:trama/widgets.dart`, with the basic components |
/// | `package:trama_core/authoring.dart` | component packages: helpers for their DSL classes |
/// | `package:trama_core/export.dart` | the export script and tools (uses `dart:io`) |
/// | `package:trama_core/io.dart` | ready-to-use `dart:io` adapters: `FileStorage`, `HttpTramaSource`, `HttpTramaService` |
/// | `package:trama_core/testing.dart` | tests: `FakeService`, `FakeNavigator`, `RecordingObserver` |
/// | `package:trama_core/renderer.dart` | renderers: node expansion, scopes, the store, paths; no stability promise |
///
/// Flutter apps usually import `package:trama_flutter/trama_flutter.dart`,
/// which re-exports this library and renders the documents.
library;

export 'src/adapters/bearer_auth_source.dart';
export 'src/adapters/capabilities_header.dart';
export 'src/adapters/encrypted_storage.dart';
export 'src/adapters/logging_observer.dart';
export 'src/adapters/map_source.dart';
export 'src/adapters/memory_storage.dart';
export 'src/adapters/persisted_state.dart';
export 'src/adapters/storage_cache.dart';
export 'src/application/actions/action_call.dart' hide ActionHandler;
export 'src/application/actions/action_interpreter.dart' show MethodCaller;
export 'src/application/actions/action_invocation.dart' show ActionInvocation;
export 'src/application/actions/builtin/sdk_actions.dart';
export 'src/application/eval/core_functions.dart'
    show coreFunctionDefinitions, coreFunctions;
export 'src/application/eval/evaluator.dart'
    show EvaluationLimits, TramaCallable, TramaFunction;
export 'src/application/loading/repository.dart';
export 'src/application/loading/repository_defer.dart';
export 'src/application/ports/cache.dart';
export 'src/application/ports/codec.dart';
export 'src/application/ports/debugger.dart';
export 'src/application/ports/defer_resolver.dart';
export 'src/application/ports/middleware.dart';
export 'src/application/ports/middlewares.dart';
export 'src/application/ports/navigator.dart';
export 'src/application/ports/observer.dart';
export 'src/application/ports/service.dart';
export 'src/application/ports/session_hook.dart';
export 'src/application/ports/source.dart';
export 'src/application/ports/state_middleware.dart';
export 'src/application/ports/storage.dart';
export 'src/domain/contract/validator.dart';
export 'src/application/redaction/redactor.dart';
export 'src/application/registry/definitions.dart'
    show FunctionDefinition, TramaActions;
export 'src/application/registry/name_policy.dart';
export 'src/application/registry/registry.dart' hide RegistryDefinitions;
export 'src/application/session/extensions.dart';
export 'src/application/session/session.dart';
export 'src/application/state/shared_state.dart' show TramaSharedState;
export 'src/application/state/store.dart' show Subscription;
export 'src/application/validation/validate.dart';
export 'src/author/author.dart'
    show
        ActionDecoder,
        ArgsReader,
        ConfigReader,
        NodeDecoder,
        NodeReader,
        TramaAction,
        TramaWidget,
        Value,
        ValueReader,
        ValueReaders,
        actionSpecOf,
        specOf;
export 'src/components/actions.dart';
export 'src/components/declarations.dart';
export 'src/domain/contract/core_catalog.dart';
export 'src/domain/contract/catalog.dart';
export 'src/domain/contract/contract_checker.dart';
export 'src/domain/contract/core_function_specs.dart';
export 'src/domain/contract/issue.dart';
export 'src/domain/contract/prop_type.dart';
export 'src/domain/contract/sdk_action_specs.dart';
export 'src/domain/contract/specs.dart';
export 'src/domain/errors.dart';
export 'src/domain/expr/ast.dart' show TramaExpr;
export 'src/domain/manifest/capabilities.dart';
export 'src/domain/manifest/manifest.dart';
export 'src/domain/manifest/requirements.dart';
export 'src/domain/manifest/source_map.dart';
export 'src/domain/protocol/action_step.dart';
export 'src/domain/protocol/document.dart'
    show
        TramaConstant,
        TramaDocument,
        TramaExprValue,
        TramaFor,
        TramaListValue,
        TramaMapValue,
        TramaNode,
        TramaValue;
export 'src/domain/protocol/document_codec.dart';
export 'src/domain/protocol/event_handler.dart';
export 'src/domain/protocol/feed.dart';
export 'src/domain/protocol/protocol.dart';
export 'src/domain/protocol/screen_id.dart';
export 'src/domain/support/redact_key.dart';
export 'src/domain/values.dart' show tramaString, tramaTruthy;
