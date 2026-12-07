import '../../domain/contract/catalog.dart';
import '../../domain/contract/issue.dart';
import '../../domain/contract/specs.dart';
import '../../domain/errors.dart';
import '../../domain/manifest/capabilities.dart';
import '../../domain/protocol/document.dart';
import '../../domain/support/redact_key.dart';
import '../actions/action_call.dart';
import '../actions/step_zone.dart';
import '../eval/evaluator.dart';
import '../ports/codec.dart';
import '../ports/middleware.dart';
import '../ports/middlewares.dart';
import '../ports/navigator.dart';
import '../ports/observer.dart';
import '../ports/service.dart';
import '../ports/session_hook.dart';
import '../ports/source.dart';
import '../ports/state_middleware.dart';
import '../ports/tools.dart';
import '../ports/validator.dart';
import '../redaction/redactor.dart';
import '../session/extensions.dart';
import '../session/observers.dart';
import '../validation/validate.dart';
import 'definitions.dart';
import 'name_policy.dart';

/// A bundle of registrations that a design system or micro-app publishes,
/// applied with [TramaRegistry.use].
///
/// ```dart
/// void shopWidgets<B>(TramaRegistry<B> registry) {
///   registry
///     ..action(ActionDefinition(toastSpec, showToast))
///     ..function(const FunctionDefinition(moneySpec, formatMoney));
/// }
///
/// final registry = TramaRegistry<void>()..use(shopWidgets);
/// ```
typedef TramaModule<B> = void Function(TramaRegistry<B> registry);

/// What the app offers to screens: components (with builders of type [B]),
/// functions, actions and services, each with its contract, and the
/// extensions (middlewares, observers, validators, hooks and codec).
///
/// Registering a name twice throws [StateError], unless with
/// `override: true`, accepted once per name. Names follow the [NamePolicy].
/// [freeze] returns the immutable version the renderer uses, with the
/// pipelines built once. At each point, the first registered middleware is
/// the outermost.
///
/// The core does not know what a component builder is: [B] is the builder
/// type of the renderer (`ComponentBuilder` in `trama_flutter`, whose
/// `TramaWidgets` is a `TramaRegistry<ComponentBuilder>`). A registry
/// without a renderer, on a server, in a tool or in a test, is a
/// `TramaRegistry<void>` with `null` builders.
///
/// Every registration pairs a contract (spec) with its implementation, so
/// the same spec drives validation, the DSL, the capabilities of the app
/// and the runtime.
///
/// ```dart
/// final snapshot = (TramaRegistry<void>()
///       ..use(coreFunctions)
///       ..use(sdkActions)
///       ..component(const ComponentDefinition(orderLine, null))
///       ..function(const FunctionDefinition(moneySpec, formatMoney))
///       ..action(ActionDefinition(toastSpec, (call) {
///         showToast(call.string('message')!);
///         return null;
///       }))
///       ..service(ordersApi, OrdersHttpService(client))
///       ..serviceMiddleware(AuthHeader(tokens), service: 'shop.orders')
///       ..observer(LoggingObserver(print)))
///     .freeze();
/// ```
final class TramaRegistry<B> {
  /// An empty registry whose names follow [policy]: names without a dot
  /// belong to trama, host names carry a namespace (`app.toast`).
  TramaRegistry({this._policy = const NamePolicy()});

  NamePolicy _policy;
  final Map<String, ComponentDefinition<B>> _components = {};
  final Map<String, FunctionDefinition> _functions = {};
  final Map<String, ActionDefinition> _actions = {};
  final Map<String, (ServiceSpec, TramaService)> _services = {};
  final Set<String> _overridden = {};
  final List<ActionMiddleware> _actionMiddlewares = [];
  final List<StateMiddleware> _stateMiddlewares = [];
  final List<DocumentMiddleware> _documentMiddlewares = [];
  final List<SourceMiddleware> _sourceMiddlewares = [];
  final List<(String?, ServiceMiddleware)> _serviceMiddlewares = [];
  final List<NavigationMiddleware> _navigationMiddlewares = [];
  final List<TramaObserver> _observers = [];
  final List<TramaValidator> _validators = [];
  final List<SessionHook> _hooks = [];
  TramaCodec? _codec;
  TramaRedactor? _redactor;
  EvaluationLimits _limits = EvaluationLimits.standard;
  final Map<String, Object> _icons = {};
  final Map<String, Object> _presenters = {};
  Object? _feedPlaceholder;
  RegistrySnapshot<B>? _snapshot;

  /// Registers the icons of [set], by name: what the `icon` props of the
  /// screens may name. `trama_components/material.dart` registers every
  /// icon of Material without a prefix; an icon set of the app takes a
  /// prefix (`brand.logo`). A name registered twice throws, unless
  /// [override] (the new icon wins).
  ///
  /// ```dart
  /// registry.icons(IconSet({'logo': BrandIcons.logo}, prefix: 'brand'));
  /// ```
  void icons(IconSet set, {bool override = false}) => _extend(() {
    set.named.forEach((name, icon) {
      if (_icons.containsKey(name) && !override) {
        throw StateError(
          'the icon "$name" is already registered; register the set with '
          'override: true to replace it',
        );
      }
      _icons[name] = icon;
    });
  });

  /// Registers the presenter of the overlays of [type] (`generalDialog`,
  /// `dialog`, `modalBottomSheet`...): what the navigator of the renderer
  /// calls for a `Present` of that type, as the `showGeneralDialog` action
  /// sends. The renderer decides the type of [presenter]; in
  /// `trama_flutter` it is a `TramaPresenter`, which `coreWidgets`
  /// registers for `generalDialog`. A type registered twice throws, unless
  /// [override] (the new presenter wins), as a design system that draws
  /// its own dialogs does.
  ///
  /// ```dart
  /// registry.presenter('dialog', (context, request) => showDialog<Object?>(
  ///   context: context,
  ///   builder: (_) => request.content,
  /// ));
  /// ```
  void presenter(String type, Object presenter, {bool override = false}) =>
      _extend(() {
        if (type.isEmpty) throw ArgumentError.value(type, 'type', 'is empty');
        if (_presenters.containsKey(type) && !override) {
          throw StateError(
            'the presenter "$type" is already registered; register it with '
            'override: true to replace it',
          );
        }
        _presenters[type] = presenter;
      });

  /// Registers what a scrollable bound to a feed shows where its node has
  /// no slot of its own: an indicator while the first or the next page
  /// loads, the message with a way to try again when it fails. The
  /// renderer decides the type of [placeholder]; in `trama_flutter` it is
  /// a `FeedPlaceholderBuilder`, which `coreWidgets` registers without a
  /// design and `materialComponents` again with Material. Registering it
  /// twice throws, unless [override] (the new one wins).
  ///
  /// ```dart
  /// registry.feedPlaceholder(
  ///   (context, placeholder) => BrandFeedState(placeholder),
  ///   override: true,
  /// );
  /// ```
  void feedPlaceholder(Object placeholder, {bool override = false}) =>
      _extend(() {
        if (_feedPlaceholder != null && !override) {
          throw StateError(
            'the feed placeholder is already registered; register it with '
            'override: true to replace it',
          );
        }
        _feedPlaceholder = placeholder;
      });

  /// Registers a component: its [ComponentSpec] and the builder of the
  /// renderer. With [override], replaces an earlier registration (once per
  /// name), as a design system that swaps a basic component does.
  ///
  /// ```dart
  /// registry.component(ComponentDefinition(orderLine, buildOrderLine));
  /// ```
  void component(ComponentDefinition<B> definition, {bool override = false}) {
    _policy.component(definition.spec);
    _claim('component', definition.spec.name, _components, override);
    _components[definition.spec.name] = definition;
  }

  /// Registers a function callable from expressions, such as
  /// `shop.money(total, env.currency)`. The [FunctionSpec] bounds its arity.
  ///
  /// ```dart
  /// registry.function(
  ///   FunctionDefinition(moneySpec, (args) => '\$${args.first}'),
  /// );
  /// ```
  void function(FunctionDefinition definition, {bool override = false}) {
    _policy.function(definition.spec);
    _claim('function', definition.spec.name, _functions, override);
    _functions[definition.spec.name] = definition;
  }

  /// Registers an action callable with `{"do": name}`. The handler gets an
  /// `ActionCall` and may return a value (normalized to JSON, for `as`) or
  /// throw an `ActionException` (caught by `onError`). The control-flow
  /// names (`set`, `if`, `run`, `return`, `emit`) cannot be registered.
  ///
  /// ```dart
  /// registry.action(ActionDefinition(toastSpec, (call) {
  ///   messenger.show(call.string('message')!);
  ///   return null;
  /// }));
  /// ```
  void action(ActionDefinition definition, {bool override = false}) {
    _policy.action(definition.spec);
    _claim('action', definition.spec.name, _actions, override);
    _actions[definition.spec.name] = definition;
  }

  /// Registers the named [service] that `fetch` reaches by `spec.name`.
  /// The screen only names the service and a relative path; [service]
  /// decides host, headers and client.
  ///
  /// ```dart
  /// registry.service(
  ///   const ServiceSpec('shop.orders', timeout: Duration(seconds: 10)),
  ///   OrdersHttpService(http.Client(), Uri.parse('https://api.shop.test')),
  /// );
  /// ```
  void service(
    ServiceSpec spec,
    TramaService service, {
    bool override = false,
  }) {
    _policy.service(spec);
    _claim('service', spec.name, _services, override);
    _services[spec.name] = (spec, service);
  }

  /// Reserves the names without a dot of [catalog] for its very specs, on
  /// top of the [NamePolicy] of this registry, as the modules of
  /// `trama_components` do with the `basicCatalog` of `package:trama`
  /// before registering its components. Reserving a spec twice is
  /// harmless; another spec under a reserved name is an [ArgumentError].
  ///
  /// ```dart
  /// registry
  ///   ..reserve(basicCatalog)
  ///   ..component(ComponentDefinition(textSpec, buildText));
  /// ```
  void reserve(TramaCatalog catalog) => _policy = _policy.reserving(catalog);

  /// Applies [module], which registers its own definitions, such as
  /// `coreFunctions`, `sdkActions` or `materialComponents`.
  void use(TramaModule<B> module) => module(this);

  /// Adds a middleware around every registered action (the `CallStep`s,
  /// `fetch` and the navigation actions included; not the control flow).
  ///
  /// ```dart
  /// registry.actionMiddleware(ActionMiddleware.of((call, next) async {
  ///   final watch = Stopwatch()..start();
  ///   try {
  ///     return await next(call);
  ///   } finally {
  ///     metrics.record(call.name, watch.elapsed);
  ///   }
  /// }));
  /// ```
  void actionMiddleware(ActionMiddleware middleware) =>
      _extend(() => _actionMiddlewares.add(middleware));

  /// Adds a middleware around every state write. A middleware that is also
  /// a [SessionHook], such as `PersistedState`, is registered as a hook too.
  ///
  /// ```dart
  /// registry.stateMiddleware(PersistedState(storage, keys: ['cart']));
  /// ```
  void stateMiddleware(StateMiddleware middleware) => _extend(() {
    _stateMiddlewares.add(middleware);
    if (middleware is SessionHook) _hooks.add(middleware as SessionHook);
  });

  /// Adds a middleware around document decoding (decrypt, decompress,
  /// migrate keys).
  ///
  /// ```dart
  /// registry.documentMiddleware(DocumentMiddleware.of(
  ///   (request, next) => next(request.withBytes(decrypt(request.bytes))),
  /// ));
  /// ```
  void documentMiddleware(DocumentMiddleware middleware) =>
      _extend(() => _documentMiddlewares.add(middleware));

  /// Adds a middleware around the reads of every source (manifests and
  /// screen files, remote and bundled).
  ///
  /// ```dart
  /// registry.sourceMiddleware(SourceMiddleware.of(
  ///   (request, next) => next(
  ///     request.copyWith(metadata: {...request.metadata, 'x-app': '2.0'}),
  ///   ),
  /// ));
  /// ```
  void sourceMiddleware(SourceMiddleware middleware) =>
      _extend(() => _sourceMiddlewares.add(middleware));

  /// Adds a middleware around the requests of [service], or of every
  /// service when [service] is `null`. Global middlewares run outside the
  /// ones of a service. Naming an unregistered service fails at [freeze].
  ///
  /// ```dart
  /// registry.serviceMiddleware(
  ///   ServiceMiddleware.of((request, next) async => next(
  ///     request.copyWith(headers: {
  ///       ...request.headers,
  ///       'authorization': 'Bearer ${await tokens.current()}',
  ///     }),
  ///   )),
  ///   service: 'shop.orders',
  /// );
  /// ```
  void serviceMiddleware(ServiceMiddleware middleware, {String? service}) =>
      _extend(() => _serviceMiddlewares.add((service, middleware)));

  /// Adds a middleware around every navigation (`push`, `pop`, the other
  /// methods of the `Navigator` and the dialogs and sheets): route guards,
  /// deep link rewriting, screen analytics.
  ///
  /// ```dart
  /// registry.navigationMiddleware(NavigationMiddleware.of((request, next) {
  ///   if (request case Push(target: RouteTarget(name: '/admin'))
  ///       when !user.isAdmin) {
  ///     return Future.value(null);
  ///   }
  ///   return next(request);
  /// }));
  /// ```
  void navigationMiddleware(NavigationMiddleware middleware) =>
      _extend(() => _navigationMiddlewares.add(middleware));

  /// Adds an observer; every observer sees every event, in order. An
  /// observer that throws is reported as an `extension` error and does not
  /// stop the others.
  ///
  /// ```dart
  /// registry.observer(LoggingObserver(print));
  /// ```
  void observer(TramaObserver observer) =>
      _extend(() => _observers.add(observer));

  /// Sets the rules that pick the keys whose values observers never see,
  /// replacing [RedactKey.defaults] (or the rules of
  /// `--dart-define=trama.redactKeys=...`). Spread the defaults to add to
  /// them. The same rules mask the state shown by the inspector and the
  /// errors given to `onError`.
  ///
  /// ```dart
  /// registry.redactKeys([
  ///   ...RedactKey.defaults,
  ///   RedactKey.contains('email'),
  ///   RedactKey('birthDate'),
  /// ]);
  /// ```
  ///
  /// Besides the keys, observers never see what the documents mark as
  /// sensitive (`state(..., sensitive: true)`, `param(..., sensitive:
  /// true)`, components whose spec is `sensitive`) nor JWT and `Bearer`
  /// values in any text. See `TramaRedactor`.
  void redactKeys(List<RedactKey> keys) =>
      _extend(() => _redactor = TramaRedactor(keys));

  /// Adds a validation rule, run after `tramaValidate` by
  /// [RegistrySnapshot.validate].
  ///
  /// ```dart
  /// registry.validator(NoHardcodedText());
  /// ```
  void validator(TramaValidator validator) =>
      _extend(() => _validators.add(validator));

  /// Adds a hook that runs when a session opens, before `on.init`, such as
  /// one that restores state from a server.
  void sessionHook(SessionHook hook) => _extend(() => _hooks.add(hook));

  /// Sets the [EvaluationLimits] of every session, such as a larger budget
  /// of steps for screens with big lists.
  ///
  /// ```dart
  /// registry.evaluationLimits(const EvaluationLimits(maxSteps: 5000000));
  /// ```
  void evaluationLimits(EvaluationLimits limits) =>
      _extend(() => _limits = limits);

  /// Replaces the default [JsonTramaCodec] used for documents, manifests,
  /// the cache and persisted state. Only one codec may be set, unless
  /// [override] is true.
  ///
  /// With the `GzipJsonCodec` written in the example of [TramaCodec]:
  ///
  /// ```dart
  /// registry.codec(const GzipJsonCodec());
  /// ```
  void codec(TramaCodec codec, {bool override = false}) => _extend(() {
    if (_codec != null && !override) {
      throw StateError(
        'codec already registered; use override: true to replace it on purpose',
      );
    }
    _codec = codec;
  });

  void _extend(void Function() change) {
    change();
    _snapshot = null;
  }

  /// The contracts registered so far, as a [TramaCatalog]; the same as
  /// `freeze().catalog`.
  TramaCatalog get catalog => freeze().catalog;

  /// What this app supports, as written in a capabilities file. Save
  /// `capabilities.toJson()` for each released version (`trama
  /// capabilities` does it) and pass the files to `trama export
  /// --capabilities`.
  Capabilities get capabilities => freeze().capabilities;

  /// The immutable version of what was registered so far, with catalog and
  /// capabilities computed once and the pipelines composed. Later
  /// registrations produce another one; calling it again without changes
  /// returns the same instance. Throws [StateError] when a service
  /// middleware names a service that was not registered.
  RegistrySnapshot<B> freeze() => _snapshot ??= _build();

  RegistrySnapshot<B> _build() {
    for (final (service, _) in _serviceMiddlewares) {
      if (service != null && !_services.containsKey(service)) {
        throw StateError(
          'service middleware for "$service", which is not registered',
        );
      }
    }
    final observers = List<TramaObserver>.unmodifiable(_observers);
    final redactor = _redactor ?? TramaRedactor.standard;
    final codec = _codec ?? const JsonTramaCodec();
    final services = Map<String, TramaService>.unmodifiable({
      for (final MapEntry(:key, :value) in _services.entries)
        key: _composeService(value.$1, value.$2, observers, redactor),
    });
    final navigation = _NavigationPipelines(
      List.unmodifiable(_navigationMiddlewares),
      observers,
      redactor,
    );
    return RegistrySnapshot._(
      components: Map.unmodifiable(_components),
      functions: Map.unmodifiable({
        for (final MapEntry(:key, :value) in _functions.entries)
          key: value.impl,
      }),
      actions: Map.unmodifiable(_actions),
      services: services,
      catalog: TramaCatalog(
        components: [for (final d in _components.values) d.spec],
        actions: [for (final d in _actions.values) d.spec],
        functions: [for (final d in _functions.values) d.spec],
        services: [for (final (spec, _) in _services.values) spec],
        icons: _icons.keys,
      ),
      icons: Map.unmodifiable(_icons),
      presenters: Map.unmodifiable(_presenters),
      feedPlaceholder: _feedPlaceholder,
      extensions: TramaExtensions(
        actions: _actionMiddlewares,
        state: _stateMiddlewares,
        observers: observers,
        redactor: redactor,
        hooks: _hooks,
        limits: _limits,
        ports: ActionPorts(
          services: services,
          serviceSpecs: Map.unmodifiable({
            for (final MapEntry(:key, :value) in _services.entries)
              key: value.$1,
          }),
          navigation: navigation.of,
        ),
      ),
      codec: codec,
      validators: List.unmodifiable(_validators),
      observers: observers,
      redactor: redactor,
      documents: Pipeline(
        _documentMiddlewares,
        (request) async => _parseDocument(request, codec),
      ),
      sourceMiddlewares: List.unmodifiable(_sourceMiddlewares),
      navigation: navigation,
    );
  }

  static TramaDocument _parseDocument(
    DocumentRequest request,
    TramaCodec codec,
  ) {
    final json = request.json ?? codec.decode(request.bytes);
    if (json == null) {
      throw TramaFormatException('the document "${request.source}" is empty');
    }
    return TramaDocument.parse(json);
  }

  TramaService _composeService(
    ServiceSpec spec,
    TramaService service,
    List<TramaObserver> observers,
    TramaRedactor redactor,
  ) {
    final name = spec.name;
    final middlewares = [
      for (final (target, middleware) in _serviceMiddlewares)
        if (target == null) middleware,
      for (final (target, middleware) in _serviceMiddlewares)
        if (target == name) middleware,
    ];
    final timeout = spec.timeout;
    if (middlewares.isEmpty &&
        observers.isEmpty &&
        timeout == null &&
        !TramaTools.available) {
      return service;
    }
    return _ComposedService(
      spec,
      Pipeline(
        middlewares,
        timeout == null
            ? service.send
            : (request) => _sendWithin(service, request, timeout, name),
      ),
      observers,
      redactor,
    );
  }

  static Future<TramaResponse> _sendWithin(
    TramaService service,
    TramaRequest request,
    Duration timeout,
    String name,
  ) {
    final signal = CancelToken.child(request.cancellation);
    return service
        .send(request.copyWith(cancellation: signal))
        .timeout(
          timeout,
          onTimeout: () {
            signal.cancel();
            throw ActionException(
              'service "$name" did not answer ${request.method} '
              '${request.path} within ${timeout.inMilliseconds} ms',
              type: 'timeout',
            );
          },
        );
  }

  void _claim(
    String kind,
    String name,
    Map<String, Object?> registered,
    bool override,
  ) {
    if (registered.containsKey(name)) {
      if (!override) {
        throw StateError(
          '$kind "$name" already registered; '
          'use override: true to replace it on purpose',
        );
      }
      if (!_overridden.add('$kind:$name')) {
        throw StateError(
          '$kind "$name" was already overridden once; '
          'only one override per name is accepted',
        );
      }
    }
    _snapshot = null;
  }
}

/// A frozen registry: immutable maps, catalog, capabilities and ready
/// pipelines. It is what sessions, the repository and the renderer use.
///
/// ```dart
/// final snapshot = registry.freeze();
/// final session = TramaSession(
///   document: document,
///   functions: snapshot.functions,
///   actions: snapshot.actions,
///   extensions: snapshot.extensions,
/// );
/// final issues = snapshot.validate(document);
/// ```
final class RegistrySnapshot<B> {
  RegistrySnapshot._({
    required this.components,
    required this.functions,
    required this.actions,
    required this.services,
    required this.catalog,
    required this.icons,
    required this.presenters,
    required this.feedPlaceholder,
    required this.extensions,
    required this.codec,
    required this.validators,
    required this.observers,
    required this.redactor,
    required this.documents,
    required List<SourceMiddleware> sourceMiddlewares,
    required _NavigationPipelines navigation,
  }) : capabilities = Capabilities.of(catalog),
       _sourceMiddlewares = sourceMiddlewares,
       _navigation = navigation;

  /// The components by name, with the builders of the renderer.
  final Map<String, ComponentDefinition<B>> components;

  /// The function implementations by name, for `TramaSession.functions`.
  final Map<String, TramaFunction> functions;

  /// The actions by name (spec and handler), for `TramaSession.actions`.
  final Map<String, ActionDefinition> actions;

  /// The services by name. A service with middlewares or observers is
  /// already wrapped by its pipeline: global middlewares, then its own, then
  /// the service; the request reaches them with `service` filled in.
  final Map<String, TramaService> services;

  /// The contracts of everything registered.
  final TramaCatalog catalog;

  /// The icons of the registered [IconSet]s by full name (`refresh`,
  /// `brand.logo`); the renderer gives the `icon` props their values from
  /// here.
  final Map<String, Object> icons;

  /// The presenters of overlays by type, as registered with
  /// `TramaRegistry.presenter`; the navigator of the renderer shows each
  /// `Present` with the one of its type.
  final Map<String, Object> presenters;

  /// What a scrollable bound to a feed shows where its node has no slot,
  /// as registered with `TramaRegistry.feedPlaceholder`; `null` when none
  /// was.
  final Object? feedPlaceholder;

  /// The capabilities computed from [catalog]: what a manifest candidate
  /// may require for this app to open it.
  final Capabilities capabilities;

  /// What every session of this registry gets: action and state pipelines,
  /// observers, session hooks and the ports (services and navigation).
  /// Pass it to `TramaSession(extensions:)`.
  final TramaExtensions extensions;

  /// The codec of documents, manifests, cache and persisted state.
  final TramaCodec codec;

  /// The extra validation rules, in registration order.
  final List<TramaValidator> validators;

  /// The observers, in registration order.
  final List<TramaObserver> observers;

  /// What hides personal data and secrets from the [observers], as set
  /// with `TramaRegistry.redactKeys`.
  final TramaRedactor redactor;

  /// Decodes documents through the `DocumentMiddleware`s and the [codec];
  /// the repository uses it for every screen file.
  ///
  /// ```dart
  /// final document = await snapshot.documents(
  ///   DocumentRequest('shop/home.json', bytes: bytes),
  /// );
  /// ```
  final Pipeline<DocumentRequest, TramaDocument> documents;

  final List<SourceMiddleware> _sourceMiddlewares;
  final _NavigationPipelines _navigation;

  /// `tramaValidate` against [catalog] followed by every validator; with
  /// [screens], the `params` of each navigation to a screen are checked
  /// too. Use it to check a document the app built or received before
  /// opening it.
  ///
  /// ```dart
  /// final errors = snapshot
  ///     .validate(document, screens: manifest.screenParams)
  ///     .where((issue) => issue.severity == Severity.error);
  /// ```
  List<TramaIssue> validate(
    TramaDocument document, {
    Map<String, Map<String, Prop>> screens = const {},
  }) => tramaValidate(
    document,
    catalog,
    validators: validators,
    screens: screens,
  );

  /// The `SourceMiddleware`s composed around [source]. Build it once per
  /// source and keep it.
  Pipeline<SourceRequest, SourceResponse> source(TramaSource source) =>
      Pipeline(_sourceMiddlewares, source.read);

  /// The `NavigationMiddleware`s composed around [navigator], with the
  /// [Navigated] observation outside them. Composed once per navigator and
  /// kept while the navigator lives; every navigation action uses the
  /// same one.
  Pipeline<NavigationRequest, Object?> navigation(TramaNavigator navigator) =>
      _navigation.of(navigator);
}

final class _NavigationPipelines {
  _NavigationPipelines(this._middlewares, this._observers, this._redactor);

  final List<NavigationMiddleware> _middlewares;
  final List<TramaObserver> _observers;
  final TramaRedactor _redactor;
  final Expando<Pipeline<NavigationRequest, Object?>> _built = Expando();

  Pipeline<NavigationRequest, Object?> of(TramaNavigator navigator) =>
      _built[navigator] ??= Pipeline([
        if (_observers.isNotEmpty || TramaTools.available)
          _ObserveNavigation(_observers, _redactor),
        ..._middlewares,
      ], (request) => request.applyTo(navigator));
}

final class _ComposedService implements TramaService {
  _ComposedService(
    this._spec,
    this._pipeline,
    this._observers,
    this._redactor,
  );

  final ServiceSpec _spec;
  final Pipeline<TramaRequest, TramaResponse> _pipeline;
  final List<TramaObserver> _observers;
  final TramaRedactor _redactor;

  @override
  Future<TramaResponse> send(TramaRequest request) async {
    final name = _spec.name;
    final named = request.service == name
        ? request
        : request.copyWith(service: name);
    final observers = TramaTools.observersWith(_observers);
    if (observers == null) return _pipeline(named);
    final sensitive = _spec.sensitive;
    final shown = sensitive
        ? TramaRequest(
            method: named.method,
            path: named.path,
            service: name,
            cancellation: named.cancellation,
          )
        : named;
    final fail = observerFallback(observers, _redactor);
    final invocation = currentInvocation();
    notifyObservers(
      observers,
      ServiceRequested(
        service: name,
        request: shown,
        sensitive: sensitive,
        invocation: invocation,
      ),
      fail,
      redactor: _redactor,
    );
    final watch = Stopwatch()..start();
    try {
      final response = await _pipeline(named);
      notifyObservers(
        observers,
        ServiceResponded(
          service: name,
          request: shown,
          duration: watch.elapsed,
          response: sensitive ? TramaResponse(response.status) : response,
          sensitive: sensitive,
          invocation: invocation,
        ),
        fail,
        redactor: _redactor,
      );
      return response;
    } catch (error) {
      notifyObservers(
        observers,
        ServiceResponded(
          service: name,
          request: shown,
          duration: watch.elapsed,
          error: sensitive ? null : error,
          sensitive: sensitive,
          invocation: invocation,
        ),
        fail,
        redactor: _redactor,
      );
      rethrow;
    }
  }
}

final class _ObserveNavigation implements NavigationMiddleware {
  _ObserveNavigation(this._observers, this._redactor);

  final List<TramaObserver> _observers;
  final TramaRedactor _redactor;

  @override
  Future<Object?> handle(
    NavigationRequest input,
    Next<NavigationRequest, Object?> next,
  ) async {
    final observers = TramaTools.observersWith(_observers);
    if (observers == null) return next(input);
    final fail = observerFallback(observers, _redactor);
    final invocation = currentInvocation();
    final watch = Stopwatch()..start();
    try {
      final result = await next(input);
      notifyObservers(
        observers,
        Navigated(
          request: input,
          duration: watch.elapsed,
          result: result,
          invocation: invocation,
        ),
        fail,
        redactor: _redactor,
      );
      return result;
    } catch (error) {
      notifyObservers(
        observers,
        Navigated(
          request: input,
          duration: watch.elapsed,
          error: error,
          invocation: invocation,
        ),
        fail,
        redactor: _redactor,
      );
      rethrow;
    }
  }
}
