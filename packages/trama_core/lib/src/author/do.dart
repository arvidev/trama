part of 'author.dart';

/// The actions of the DSL written as code: each member returns an
/// [Action], and actions compose with [Action.then], [Action.onError],
/// [Action.whenComplete] and [Action.into].
///
/// Everything becomes the same JSON of the protocol that `fetch(...)`,
/// [If] and the other forms write; `Do` only makes it shorter and typed:
///
/// | `Do` | JSON |
/// |---|---|
/// | `Do.all([a, b])` | the steps of `a` and `b`, in order |
/// | `Do.nothing` | no step |
/// | `Do.set(count, count + .literal(1))` | `{"do": "set", "path": "count", "value": {"$": "count + 1"}}` |
/// | `Do.when(c, then: a, orElse: b)` | `{"do": "if", "when": ..., "then": [...], "else": [...]}` |
/// | `Do.run(load, {'id': .literal(1)}, r)` | `{"do": "run", "name": "load", "args": {"id": 1}, "as": "r"}` |
/// | `Do.returns(v)` | `{"do": "return", "value": ...}` |
/// | `Do.get(api, '/orders', into: r)` | `{"do": "fetch", "service": "api", "path": "/orders", "as": "r"}` |
/// | `Do.post(api, '/orders', body: b)` | `{"do": "fetch", ..., "method": "POST", "body": ...}` |
/// | `Do.push(s, params: p, into: r)` | `{"do": "push", "screen": ..., "params": ..., "as": "r"}` |
/// | `Do.pushNamed('/profile')` | `{"do": "push", "route": "/profile"}` |
/// | `Do.pop(v)` | `{"do": "pop", "result": ...}` |
/// | `Do.popUntil(const .first())` | `{"do": "popUntil", "until": "first"}` |
/// | `Do.showGeneralDialog(child: w, into: r)` | `{"do": "showGeneralDialog", "child": {...}, "as": "r"}` |
/// | `Do.emit('viewed', d)` | `{"do": "emit", "name": "viewed", "data": ...}` |
/// | `ShowToast(message: m)`, an app action ([TramaAction]) | `{"do": "shop.toast", "message": ...}` |
///
/// Values are typed: a value written to a `Ref<T>` is a `Value<T>` (an
/// expression, or a constant as `.literal(x)`), a condition a
/// `Value<bool?>`, a path, a route name and the id of a screen are texts.
/// Arguments of named actions, screen parameters, request bodies and event
/// data are JSON chosen by the screen, so they take `Value<Object?>`.
///
/// ```dart
/// final order = local<HttpResult>('order');
///
/// FilledButton(
///   child: const Text('Load'),
///   onPressed: Do.set(loading, .literal(true))
///       .then(Do.get(api, '/orders/$id', into: order))
///       .onError((e) => Do.set(failure,
///           when(e.isHttp, .literal('Server said ${e.status}'), e.message)))
///       .whenComplete(Do.set(loading, .literal(false)))
///       .then(Do.set(details, order.body)),
/// )
/// ```
///
/// `Do` is the constant instance of [DoActions], so a package adds its own
/// actions to it with an extension on [DoActions]: `package:trama` adds
/// `Do.showDialog`, `Do.showModalBottomSheet` and `Do.showSnackBar` this
/// way.
const Do = DoActions._();

/// The type of [Do]; see [Do] for the actions. Extend it to add the
/// actions of a design system, each a [TramaAction] class:
///
/// ```dart
/// extension SideSheetActions on DoActions {
///   Action showSideSheet({Widget? child, double? width, Ref<Object?>? into}) {
///     final action = ShowSideSheet(child: child, width: width);
///     return into == null ? action : action.into(into);
///   }
/// }
///
/// FilledButton(onPressed: Do.showSideSheet(child: filters), ...)
/// ```
final class DoActions {
  const DoActions._();

  /// Runs [steps] in order, as one action: the list of the protocol.
  ///
  /// [Action.onError], [Action.whenComplete] on the result apply to the
  /// whole group: `Do.all([a, b]).onError(h)` catches a failure of `a` or of
  /// `b` (it becomes `{"do": "if", "when": true, "then": [a, b],
  /// "onError": h}`); locals produced inside the group are then only
  /// visible inside it. Without them, the steps go straight into the
  /// enclosing sequence.
  ///
  /// ```dart
  /// FilledButton(
  ///   child: const Text('Reset'),
  ///   onPressed: Do.all([
  ///     Do.set(query, .literal('')),
  ///     Do.set(results, .literal(const [])),
  ///   ]),
  /// )
  /// ```
  Action all(List<Action> steps) {
    final block = _Block(List.unmodifiable(steps));
    _wrote(block);
    return block;
  }

  /// Starts every action of [branches] at once and goes on when all of
  /// them have ended: `{"do": "parallel", "branches": [...]}`.
  ///
  /// Each branch can be a chain (`a.then(b)`), run in order. The results
  /// a branch keeps with `into:` are visible after the group, not in the
  /// other branches. When a branch fails without its own `onError`, the
  /// others still run to the end; then the group fails with the first
  /// failure, which [Action.onError] on the group receives. A branch cannot
  /// `Return`.
  ///
  /// ```dart
  /// final profile = local<HttpResult>('profile');
  /// final orders = local<HttpResult>('orders');
  /// Do.all([
  ///   Do.parallel([
  ///     Do.get(api, '/profile', into: profile),
  ///     Do.get(api, '/orders', into: orders),
  ///   ]).onError((e) => Do.set(failure, e.message)),
  ///   Do.set(name, profile.body.field<String?>('name')),
  /// ])
  /// ```
  Action parallel(List<Action> branches) =>
      _Parallel(List.unmodifiable(branches));

  /// Starts [action] and goes on right away, without waiting for it:
  /// `{"do": "unawaited", "steps": [...]}`.
  ///
  /// [Action.onError] and [Action.whenComplete] on the result belong to
  /// the background work: `Do.unawaited(a).onErrorDo(Do.nothing)` ignores
  /// a failure of `a`. A failure without `onError` is reported and does not
  /// stop the sequence. The results `action` keeps with `into:` are only
  /// visible inside it. The work is cancelled when the screen is disposed,
  /// not by the policy of the event, which does not wait for it.
  ///
  /// ```dart
  /// Do.all([
  ///   Do.unawaited(Track(name: 'checkout_opened')).onErrorDo(Do.nothing),
  ///   Do.push(.id('shop/checkout')),
  /// ])
  /// ```
  Action unawaited(Action action) => _Unawaited(action);

  /// No step. An event with `Do.nothing` gets no handler; as the action of
  /// [Action.onErrorDo] it ignores the failure.
  ///
  /// ```dart
  /// Track(name: 'opened').onErrorDo(Do.nothing)
  /// ```
  Action get nothing => const _Block([]);

  /// `{"do": "set", "path": ..., "value": ...}`: writes [value] (a constant
  /// as `.literal(x)`, or an expression evaluated when the step runs) at
  /// [target], a state, a field of it or the item of a `ForEach`. The same
  /// as `target.set(value)`, which checks [value] against the type of
  /// [target] exactly (here Dart may widen [T] to fit both).
  ///
  /// ```dart
  /// FilledButton(onPressed: Do.set(count, count + .literal(1)), child: const Text('+'))
  /// ```
  Action set<T extends Object?>(Ref<T> target, Value<T> value) =>
      _SetAction(target, value);

  /// `{"do": "if", "when": ..., "then": [...], "else": [...]}`: runs [then]
  /// when [condition] is true (not `null` nor `false`), else [orElse]. The
  /// same as [If].
  ///
  /// ```dart
  /// Do.when(quantity > .literal(0),
  ///     then: Do.set(cart, cart + quantity),
  ///     orElse: ShowToast(message: 'Nothing added'))
  /// ```
  Action when(
    Value<bool?> condition, {
    required Action then,
    Action? orElse,
  }) => If(condition, then: then, orElse: orElse);

  /// `{"do": "run", "name": ..., "args": {...}, "as": ...}`: runs the named
  /// [action] with [args] (exactly its declared params); [into], created
  /// with [local], receives what it hands to [Do.returns]. The same as
  /// calling `action(args, result: into)`.
  ///
  /// ```dart
  /// final load = NamedAction<Object?>('load', params: ['id'], build: (p) {
  ///   final response = local<HttpResult>('response');
  ///   return Do.get(api, '/items/${p('id')}', into: response)
  ///       .then(Do.returns(response.body));
  /// });
  /// final r = local<Object?>('r');
  ///
  /// Do.run(load, {'id': .literal(1)}, r).then(Do.set(item, r))
  /// ```
  ///
  /// generates `{"do": "run", "name": "load", "args": {"id": 1}, "as": "r"}`
  /// followed by `{"do": "set", "path": "item", "value": {"$": "r"}}`.
  /// The arguments are `Value<Object?>`: the parameters of a named action
  /// are untyped JSON in the document.
  Action run<T extends Object?>(
    NamedAction<T> action, [
    Map<String, Value<Object?>> args = const {},
    Ref<T?>? into,
  ]) => _Run(action, args, into, null, null);

  /// `{"do": "return", "value": ...}`: ends the [NamedAction] it is in and
  /// hands [value] to the caller's `into:`. In `Screen.onPopRequest`,
  /// `Do.returns(true)` lets the screen close. The same as [Return].
  ///
  /// ```dart
  /// final countDone = NamedAction<int>('countDone', build: (_) =>
  ///     Do.returns(tasks.where((task) => task['done'].cast()).length));
  /// ```
  Action returns([Value<Object?>? value]) => Return(value);

  /// `{"do": "fetch", ...}` with any [method] (`GET` when omitted): a
  /// request to the named [service] of the app; [path] is a text relative
  /// to the service that starts with `/` (it may interpolate expressions,
  /// `'/orders/$id'`, or be one, `path.asText`). On 2xx, [into] receives the
  /// [HttpResult]; any other status or a network failure goes to
  /// [Action.onError]. The same as `fetch(...)`; the verbs [get], [post], [put],
  /// [patch] and [delete] are shorter.
  ///
  /// ```dart
  /// Do.fetch(api, '/orders/$id', method: .head, into: probe)
  /// ```
  Action fetch(
    ServiceSpec service,
    String path, {
    HttpMethod? method,
    Map<String, Value<Object?>>? query,
    Map<String, Value<Object?>>? headers,
    Value<Object?>? body,
    Ref<HttpResult?>? into,
  }) => _Fetch(service, method, path, query, headers, body, into, null, null);

  /// `{"do": "fetch", "service": ..., "path": ...}`: a `GET` (the default
  /// method, so the JSON has no `method`). [query] and [headers] become
  /// maps of texts on the device (`null` values are dropped); [into]
  /// receives the [HttpResult] on 2xx.
  ///
  /// ```dart
  /// final page = local<HttpResult>('page');
  /// Do.get(api, '/products', query: {'q': query}, into: page)
  ///     .then(Do.set(products, page.body))
  /// ```
  Action get(
    ServiceSpec service,
    String path, {
    Map<String, Value<Object?>>? query,
    Map<String, Value<Object?>>? headers,
    Ref<HttpResult?>? into,
  }) => _Fetch(service, null, path, query, headers, null, into, null, null);

  /// `{"do": "fetch", ..., "method": "POST", "body": ...}`: [body] is any
  /// JSON and may hold expressions.
  ///
  /// ```dart
  /// Do.post(api, '/orders', body: .literal({'items': cart}))
  ///     .onError((e) => Do.set(failure, e.message))
  /// ```
  Action post(
    ServiceSpec service,
    String path, {
    Value<Object?>? body,
    Map<String, Value<Object?>>? query,
    Map<String, Value<Object?>>? headers,
    Ref<HttpResult?>? into,
  }) => _Fetch(
    service,
    HttpMethod.post,
    path,
    query,
    headers,
    body,
    into,
    null,
    null,
  );

  /// `{"do": "fetch", ..., "method": "PUT", "body": ...}`.
  ///
  /// ```dart
  /// Do.put(api, '/profile', body: profile)
  /// ```
  Action put(
    ServiceSpec service,
    String path, {
    Value<Object?>? body,
    Map<String, Value<Object?>>? query,
    Map<String, Value<Object?>>? headers,
    Ref<HttpResult?>? into,
  }) => _Fetch(
    service,
    HttpMethod.put,
    path,
    query,
    headers,
    body,
    into,
    null,
    null,
  );

  /// `{"do": "fetch", ..., "method": "PATCH", "body": ...}`.
  ///
  /// ```dart
  /// Do.patch(api, '/tasks/${task['id']}', body: .literal({'done': true}))
  /// ```
  Action patch(
    ServiceSpec service,
    String path, {
    Value<Object?>? body,
    Map<String, Value<Object?>>? query,
    Map<String, Value<Object?>>? headers,
    Ref<HttpResult?>? into,
  }) => _Fetch(
    service,
    HttpMethod.patch,
    path,
    query,
    headers,
    body,
    into,
    null,
    null,
  );

  /// `{"do": "fetch", ..., "method": "DELETE"}`.
  ///
  /// ```dart
  /// Do.delete(api, '/cart/items/${item['id']}')
  /// ```
  Action delete(
    ServiceSpec service,
    String path, {
    Value<Object?>? body,
    Map<String, Value<Object?>>? query,
    Map<String, Value<Object?>>? headers,
    Ref<HttpResult?>? into,
  }) => _Fetch(
    service,
    HttpMethod.delete,
    path,
    query,
    headers,
    body,
    into,
    null,
    null,
  );

  /// `{"do": "push", "screen": ..., "params": {...}}`, as
  /// `Navigator.push`: opens a trama screen and waits until it pops;
  /// [into] receives the value the screen hands to [Do.pop] (`null` when the
  /// user just goes back). [screen] is an instance of a [Screen] class of
  /// the same package (its `params` are checked here) or
  /// `.id('shop/product')`, the id of a screen of another package or one
  /// chosen at run time ([ScreenTarget.id]).
  ///
  /// ```dart
  /// final choice = local<Map<String, Object?>?>('choice');
  /// Do.push(ProductScreen(), params: {'id': item['id']}, into: choice)
  ///     .then(Do.when(choice.isNotNull, then: Do.set(cart, choice)))
  /// Do.push(.id('shop/picker'))
  /// ```
  Action push<T extends Object?>(
    ScreenTarget screen, {
    Map<String, Value<Object?>>? params,
    Ref<T>? into,
  }) => _Navigate(
    SdkActionSpecs.push,
    screen: screen,
    params: params,
    result: into,
  );

  /// `{"do": "push", "route": ..., "arguments": ...}`, as
  /// `Navigator.pushNamed`: opens a route of the app (not a trama screen)
  /// and waits for it; [into] receives what the route pops.
  ///
  /// ```dart
  /// Do.pushNamed('/profile', arguments: .literal({'tab': 2}))
  /// ```
  Action pushNamed<T extends Object?>(
    String routeName, {
    Value<Object?>? arguments,
    Ref<T>? into,
  }) => _Navigate(
    SdkActionSpecs.push,
    route: routeName,
    arguments: arguments,
    result: into,
  );

  /// `{"do": "pushReplacement", "screen": ...}`, as
  /// `Navigator.pushReplacement`: the screen takes the place of the current
  /// route, whose opener receives [result].
  ///
  /// ```dart
  /// Do.pushReplacement(.id('shop/receipt'), params: {'order': order['id']})
  /// ```
  Action pushReplacement<T extends Object?>(
    ScreenTarget screen, {
    Map<String, Value<Object?>>? params,
    Value<Object?>? result,
    Ref<T>? into,
  }) => _Navigate(
    SdkActionSpecs.pushReplacement,
    screen: screen,
    params: params,
    extra: {'result': result},
    result: into,
  );

  /// `{"do": "pushReplacement", "route": ...}`, as
  /// `Navigator.pushReplacementNamed`.
  ///
  /// ```dart
  /// Do.pushReplacementNamed('/home')
  /// ```
  Action pushReplacementNamed<T extends Object?>(
    String routeName, {
    Value<Object?>? arguments,
    Value<Object?>? result,
    Ref<T>? into,
  }) => _Navigate(
    SdkActionSpecs.pushReplacement,
    route: routeName,
    arguments: arguments,
    extra: {'result': result},
    result: into,
  );

  /// `{"do": "pushAndRemoveUntil", "screen": ..., "until": ...}`, as
  /// `Navigator.pushAndRemoveUntil`: pushes the screen and removes the
  /// routes below it until [until]: `const .first()`, or a route by its
  /// name (`.named('/home')`; the name of the route of a trama screen is
  /// its id, `.named(HomeScreen().id)`).
  ///
  /// ```dart
  /// Do.pushAndRemoveUntil(.id('auth/login'), const .first())
  /// ```
  Action pushAndRemoveUntil<T extends Object?>(
    ScreenTarget screen,
    RouteMatch until, {
    Map<String, Value<Object?>>? params,
    Ref<T>? into,
  }) => _Navigate(
    SdkActionSpecs.pushAndRemoveUntil,
    screen: screen,
    params: params,
    extra: {'until': until},
    result: into,
  );

  /// `{"do": "pushAndRemoveUntil", "route": ..., "until": ...}`, as
  /// `Navigator.pushNamedAndRemoveUntil`.
  ///
  /// ```dart
  /// Do.pushNamedAndRemoveUntil('/home', const .first())
  /// ```
  Action pushNamedAndRemoveUntil<T extends Object?>(
    String routeName,
    RouteMatch until, {
    Value<Object?>? arguments,
    Ref<T>? into,
  }) => _Navigate(
    SdkActionSpecs.pushAndRemoveUntil,
    route: routeName,
    arguments: arguments,
    extra: {'until': until},
    result: into,
  );

  /// `{"do": "popAndPush", "screen": ...}`: pops the current route with
  /// [result] and pushes the screen.
  ///
  /// ```dart
  /// Do.popAndPush(.id('shop/receipt'), result: .literal(true))
  /// ```
  Action popAndPush<T extends Object?>(
    ScreenTarget screen, {
    Map<String, Value<Object?>>? params,
    Value<Object?>? result,
    Ref<T>? into,
  }) => _Navigate(
    SdkActionSpecs.popAndPush,
    screen: screen,
    params: params,
    extra: {'result': result},
    result: into,
  );

  /// `{"do": "popAndPush", "route": ...}`, as `Navigator.popAndPushNamed`.
  ///
  /// ```dart
  /// Do.popAndPushNamed('/receipt', result: .literal(true))
  /// ```
  Action popAndPushNamed<T extends Object?>(
    String routeName, {
    Value<Object?>? arguments,
    Value<Object?>? result,
    Ref<T>? into,
  }) => _Navigate(
    SdkActionSpecs.popAndPush,
    route: routeName,
    arguments: arguments,
    extra: {'result': result},
    result: into,
  );

  /// `{"do": "pop", "result": ...}`, as `Navigator.pop`: closes the route
  /// of the node that fired (the screen, or the dialog that shows the node)
  /// and hands [result] to the `into:` of whoever opened it. It does not
  /// pass through the exit guard (`Screen.canPop`); [maybePop] does.
  ///
  /// ```dart
  /// FilledButton(onPressed: Do.pop(.literal({'quantity': quantity})), child: const Text('Add'))
  /// ```
  Action pop([Value<Object?>? result]) =>
      _Navigate(SdkActionSpecs.pop, extra: {'result': result});

  /// `{"do": "maybePop", "result": ...}`, as `Navigator.maybePop`: closes
  /// the route only when its guards allow it (`popScope`, `Screen.canPop`
  /// and `onPopRequest`); `.into(handled)` receives whether the request was
  /// handled (the route closed, or a guard took it).
  ///
  /// ```dart
  /// IconButton(onPressed: Do.maybePop(), icon: const Icon(Icons.close))
  /// ```
  Action maybePop([Value<Object?>? result]) =>
      _Navigate(SdkActionSpecs.maybePop, extra: {'result': result});

  /// `{"do": "popUntil", "until": ...}`, as `Navigator.popUntil`: closes
  /// routes until [until]: `const .first()`, or a route by its name (the
  /// name of the route of a trama screen is its id). When no route matches
  /// it fails with `error.type` `route-match`.
  ///
  /// ```dart
  /// Do.popUntil(.named(HomeScreen().id)) // a trama screen
  /// Do.popUntil(const .first())
  /// ```
  Action popUntil(RouteMatch until) =>
      _Navigate(SdkActionSpecs.popUntil, extra: {'until': until});

  /// `{"do": "canPop", "as": ...}`, as `Navigator.canPop`: [into] receives
  /// whether there is a route to go back to.
  ///
  /// ```dart
  /// final back = local<bool?>('back');
  /// Do.canPop(back).then(Do.when(back, then: Do.pop()))
  /// ```
  Action canPop(Ref<bool?> into) =>
      _Navigate(SdkActionSpecs.canPop, result: into);

  /// `{"do": "showGeneralDialog", ...}`, as `showGeneralDialog`: shows
  /// [child] (a node of this screen, with its state), a trama [screen] with
  /// [params] or the route [routeName] of the app with [arguments], exactly
  /// one, over the screen; [into] receives the value of the [pop] inside it.
  /// [barrierDismissible] is configuration; [barrierLabel] is a text.
  ///
  /// ```dart
  /// final confirm = local<bool?>('confirm');
  /// Do.showGeneralDialog(
  ///   barrierDismissible: true,
  ///   barrierLabel: 'Close',
  ///   child: Center(child: Column(children: [
  ///     const Text('Delete the order?'),
  ///     FilledButton(onPressed: Do.pop(.literal(true)), child: const Text('Delete')),
  ///   ])),
  ///   into: confirm,
  /// )
  /// ```
  Action showGeneralDialog<T extends Object?>({
    Widget? child,
    ScreenTarget? screen,
    Map<String, Value<Object?>>? params,
    String? routeName,
    Value<Object?>? arguments,
    bool? barrierDismissible,
    String? barrierLabel,
    Color? barrierColor,
    Duration? transitionDuration,
    Ref<T>? into,
  }) => _Navigate(
    SdkActionSpecs.showGeneralDialog,
    child: child,
    screen: screen,
    params: params,
    route: routeName,
    arguments: arguments,
    extra: {
      'barrierDismissible': barrierDismissible,
      'barrierLabel': barrierLabel,
      'barrierColor': barrierColor,
      'transitionDuration': transitionDuration,
    },
    result: into,
  );

  /// `{"do": "emit", "name": ..., "data": ...}`: an event for the host app
  /// (`onEvent`), as analytics; it does not wait for an answer. The same as
  /// [Emit].
  ///
  /// ```dart
  /// Do.emit('order_viewed', .literal({'id': orderId}))
  /// ```
  Action emit(String name, [Value<Object?>? data]) => Emit(name, data);

  /// `{"do": "emit", "name": ..., "data": ..., "sensitive": true}`: like
  /// [emit], with [data] hidden from observers (they get `[REDACTED]`); the
  /// app (`onEvent`) still gets it. The same as [Emit.sensitive].
  ///
  /// ```dart
  /// Do.emitSensitive('signed_in', .literal({'document': cpf}))
  /// ```
  Action emitSensitive(String name, Value<Object?>? data) =>
      Emit.sensitive(name, data);

  /// `{"do": method, "target": <id>, ...args}`: calls the method of the node
  /// with the key [target], with the name of Flutter; the same as
  /// [CallMethod].
  ///
  /// ```dart
  /// const orders = Key('orders');
  /// FilledButton(
  ///   onPressed: Do.method(orders, 'animateTo', {
  ///     'offset': .literal(0),
  ///     'duration': .literal(const Duration(milliseconds: 300)),
  ///     'curve': Curves.easeOut,
  ///   }),
  ///   child: const Text('Top'),
  /// )
  /// ```
  Action method(
    Key target,
    String method, [
    Map<String, Value<Object?>> args = const {},
    Ref<Object?>? into,
  ]) => CallMethod(target, method, args: args, result: into);
}

/// The error caught by [Action.onError], typed: each member is an
/// expression over the `error` of the protocol (`{type, message, data}`).
///
/// It only exists inside the `onError` that received it; using it anywhere
/// else is an [AuthorException]. A cancelled sequence (the screen went away,
/// `restart` policy) never runs `onError`, so there is no "cancelled" error.
///
/// ```dart
/// Do.post(api, '/orders', body: draft).onError((e) => Do.when(
///   e.isHttp.and(e.status.eq(.literal(409))),
///   then: Do.set(failure, .literal('The order changed, reload it')),
///   orElse: Do.set(failure, e.message),
/// ))
/// ```
final class ActionError {
  const ActionError._();

  /// The whole error, `{type, message, data}`, to store or pass on.
  ///
  /// ```dart
  /// .onError((e) => Do.set(lastError, e.value))
  /// ```
  Expr<Map<String, Object?>> get value => error;

  /// `error.type`: `action` (default), `http`, `network`, `timeout`,
  /// `expression` or the type the app gives to its `ActionException`.
  ///
  /// ```dart
  /// .onError((e) => Do.emit('failed', .literal({'type': e.type})))
  /// ```
  Expr<String> get type => error.field<String>('type');

  /// `error.message`: a human readable text.
  ///
  /// ```dart
  /// .onError((e) => Do.set(failure, e.message))
  /// ```
  Expr<String> get message => error.field<String>('message');

  /// `error.data`: the extra JSON of the action, or `null`. For `http` it
  /// is `{status, body, headers}`.
  ///
  /// ```dart
  /// .onError((e) => Do.set(details, e.data))
  /// ```
  Expr<Object?> get data => error['data'];

  /// `error.data.status`: the HTTP status when [isHttp]; usually `null`
  /// for other types.
  ///
  /// ```dart
  /// .onError((e) => Do.set(failure, .literal('Server said ${e.status}')))
  /// ```
  Expr<int?> get status => error['data'].field<int?>('status');

  /// `error.data.body`: the body the server answered when [isHttp].
  ///
  /// ```dart
  /// .onError((e) => Do.set(problems, e.body['errors'].cast()))
  /// ```
  Expr<Object?> get body => error['data']['body'];

  /// `error.data.headers`: the response headers when [isHttp].
  ///
  /// ```dart
  /// .onError((e) => Do.set(retryAfter, e.headers['retry-after'].cast()))
  /// ```
  Expr<Map<String, Object?>?> get headers =>
      error['data'].field<Map<String, Object?>?>('headers');

  /// `error.type == 'http'`: the server answered outside 2xx.
  ///
  /// ```dart
  /// .onError((e) => Do.set(failure,
  ///     when(e.isHttp, .literal('Server said ${e.status}'), e.message)))
  /// ```
  Expr<bool> get isHttp => type.eq(const .literal('http'));

  /// `error.type == 'network'`: the request did not reach the server.
  ///
  /// ```dart
  /// .onError((e) => Do.set(offline, e.isNetwork))
  /// ```
  Expr<bool> get isNetwork => type.eq(const .literal('network'));

  /// `error.type == 'timeout'`: the deadline of the [ServiceSpec] or of the
  /// [ActionSpec] passed.
  ///
  /// ```dart
  /// .onError((e) => Do.when(e.isTimeout, then: Do.set(slow, .literal(true))))
  /// ```
  Expr<bool> get isTimeout => type.eq(const .literal('timeout'));

  /// `error.type == name`, for the types the app gives to its
  /// `ActionException`.
  ///
  /// ```dart
  /// .onError((e) => Do.when(e.isType('payment_declined'),
  ///     then: Do.push(.id('shop/card'))))
  /// ```
  Expr<bool> isType(String name) =>
      type.eq(Value.literal(_plain(name, 'error type')));
}

/// The result of a request: `{status, body, headers}`, what the `into:` of
/// [Do.get], [Do.post] and the other verbs receives on 2xx.
///
/// It is only a type for [local]: `local<HttpResult>('r')` gives an
/// expression with typed fields through [HttpResultFields]. When the
/// request fails and `onError` handles it, the local is `null`.
///
/// ```dart
/// final page = local<HttpResult>('page');
/// Do.get(api, '/products', into: page)
///     .onErrorDo(Do.nothing)
///     .then(Do.when(page.ok, then: Do.set(products, page.body)))
/// ```
abstract final class HttpResult {}

/// The fields of an [HttpResult] local.
extension HttpResultFields on Expr<HttpResult?> {
  /// `r.status`: the HTTP status, from 200 to 299.
  ///
  /// ```dart
  /// Do.set(created, page.status.eq(.literal(201)))
  /// ```
  Expr<int> get status => field<int>('status');

  /// `r.body`: the decoded body.
  ///
  /// ```dart
  /// Do.set(products, page.body['items'].cast())
  /// ```
  Expr<Object?> get body => this['body'];

  /// `r.headers`: the response headers, as the service gave them.
  ///
  /// ```dart
  /// Do.set(etag, page.headers['etag'].cast())
  /// ```
  Expr<Map<String, Object?>> get headers =>
      field<Map<String, Object?>>('headers');

  /// `r != null`: the request answered 2xx (the local stays `null` when it
  /// failed and `onError` handled it).
  ///
  /// ```dart
  /// Do.when(page.ok, then: Do.set(products, page.body))
  /// ```
  Expr<bool> get ok => isNotNull;
}
