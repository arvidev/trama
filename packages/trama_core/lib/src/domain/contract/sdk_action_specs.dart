import 'prop_type.dart';
import 'specs.dart';

/// Contracts of the SDK effects: actions with reserved names (no dot) that
/// any app gets with the `sdkActions` module (`trama_flutter`'s
/// `coreWidgets` includes it).
///
/// ```json
/// {"do": "fetch", "service": "cards", "method": "GET", "path": "/bills/1", "as": "r"}
/// {"do": "push", "screen": "ns/detail", "params": {"id": 1}, "as": "r"}
/// {"do": "pushReplacement", "route": "/profile", "arguments": {"tab": 2}}
/// {"do": "pop", "result": {"ok": true}}
/// {"do": "refresh", "feed": "orders"}
/// ```
abstract final class SdkActionSpecs {
  /// The HTTP methods `fetch` accepts; `GET` when absent.
  static const methods = ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'HEAD'];

  /// Sends a request to a named service of the app.
  ///
  /// `service` is a constant name; `path` is relative to the service (see
  /// [fetchPathProblem]); `query` and `headers` become text maps (`null` values are
  /// dropped); `body` is any JSON. A 2xx answer goes to `as` as
  /// `{status, body, headers}`; another status fails with `error.type`
  /// `http` and `error.data = {status, body, headers}`; a failure of the
  /// service is `network` and the `ServiceSpec.timeout` is `timeout`.
  ///
  /// ```json
  /// {"do": "fetch", "service": "shop.orders", "method": "POST",
  ///  "path": {"$": "'/orders/${params.id}/cancel'"}, "body": {"reason": "late"},
  ///  "as": "r", "onError": [...], "finally": [...]}
  /// ```
  static const fetch = ActionSpec(
    'fetch',
    args: {
      'service': Prop(PropType.string, required: true),
      'method': Prop(PropType.oneOf(methods)),
      'path': Prop(PropType.string, required: true),
      'query': Prop(PropType.map),
      'headers': Prop(PropType.map),
      'body': Prop(PropType.any),
    },
  );

  /// Why [path] is not a valid `fetch` path, or `null` when it is.
  ///
  /// A path is relative to the base of the service, so a screen never picks
  /// the host nor leaves the base path: it starts with `/` (not `//`), has
  /// no `://`, `\`, `?` or `#` (the query goes in `query`), and no `.` or
  /// `..` segment, even percent-encoded (`%2e%2e`). The runtime, the
  /// validation (`fetch-path`) and the DSL apply the same rule.
  ///
  /// ```dart
  /// SdkActionSpecs.fetchPathProblem('/orders/1'); // null
  /// SdkActionSpecs.fetchPathProblem('/../admin'); // 'has a "." or ".." segment'
  /// ```
  static String? fetchPathProblem(String path) {
    if (!path.startsWith('/') || path.startsWith('//')) {
      return 'does not start with a single "/"';
    }
    if (path.contains('://')) return 'names a host';
    for (final char in const [r'\', '?', '#']) {
      if (path.contains(char)) {
        return char == '?'
            ? 'has "?"; the query goes in "query"'
            : 'has "$char"';
      }
    }
    final String decoded;
    try {
      decoded = Uri.decodeComponent(path);
    } on ArgumentError {
      return 'has an invalid percent-encoding';
    }
    if (decoded.startsWith('//') || decoded.contains(r'\')) {
      return 'has an encoded "/" or "\\" that names a host';
    }
    for (final segment in decoded.split('/')) {
      if (segment == '.' || segment == '..') {
        return 'has a "." or ".." segment';
      }
    }
    return null;
  }

  /// The request headers a screen never sets in `fetch`: they frame the
  /// message or the connection (`host`, `content-length`,
  /// `transfer-encoding`...) or authenticate to a proxy, so only the
  /// service decides them.
  static const reservedHeaders = {
    'connection',
    'content-length',
    'expect',
    'host',
    'keep-alive',
    'proxy-authorization',
    'proxy-connection',
    'te',
    'trailer',
    'transfer-encoding',
    'upgrade',
  };

  static final _token = RegExp(r"^[!#$%&'*+\-.^_`|~0-9A-Za-z]+$");

  /// Why the header [name] with [value] cannot go in the `headers` of a
  /// `fetch`, or `null` when it can.
  ///
  /// The name is an HTTP token (letters, digits and ``!#$%&'*+-.^_`|~``)
  /// outside [reservedHeaders] (in any case); the value has no line break
  /// (CR or LF) nor NUL, so a header never smuggles another one.
  ///
  /// ```dart
  /// SdkActionSpecs.fetchHeaderProblem('x-trace', 'a1'); // null
  /// SdkActionSpecs.fetchHeaderProblem('Host', 'evil.example');
  /// // 'is reserved to the service'
  /// ```
  static String? fetchHeaderProblem(String name, String value) {
    if (!_token.hasMatch(name)) return 'is not a valid header name';
    if (reservedHeaders.contains(name.toLowerCase())) {
      return 'is reserved to the service';
    }
    for (final unit in value.codeUnits) {
      if (unit == 0x0a || unit == 0x0d || unit == 0x00) {
        return 'has a line break or a NUL in its value';
      }
    }
    return null;
  }

  /// The arguments that name what a navigation opens, exactly one of
  /// them: a trama screen (`screen`, with `params`) or a route of the app
  /// (`route`, with `arguments`).
  static const targetArgs = <String, Prop>{
    'screen': Prop(PropType.string),
    'params': Prop(PropType.map),
    'route': Prop(PropType.string),
    'arguments': Prop(PropType.any),
  };

  /// The arguments of what a dialog or a sheet shows, exactly one of them:
  /// [targetArgs] or `child`, a node of the calling screen that runs with
  /// its session. The `show*` actions of a design system use them.
  static const contentArgs = <String, Prop>{
    'child': Prop(PropType.node),
    ...targetArgs,
  };

  /// `Navigator.push` and `pushNamed`: opens a trama screen or a route of
  /// the app and waits, without a deadline, until it pops; `as` receives
  /// the value of its `pop`, normalized to JSON.
  ///
  /// ```json
  /// {"do": "push", "screen": "shop/product", "params": {"id": 7}, "as": "qty"}
  /// {"do": "push", "route": "/profile", "arguments": {"tab": 2}}
  /// ```
  static const push = ActionSpec('push', args: targetArgs);

  /// `Navigator.pushReplacement`: replaces the current route; whoever
  /// pushed it receives `result`.
  ///
  /// ```json
  /// {"do": "pushReplacement", "screen": "shop/done", "result": {"paid": true}}
  /// ```
  static const pushReplacement = ActionSpec(
    'pushReplacement',
    args: {...targetArgs, 'result': Prop(PropType.any)},
  );

  /// `Navigator.pushAndRemoveUntil`: pushes and removes the routes below
  /// until `until`, `"first"` or a route name (a screen id or a route).
  ///
  /// ```json
  /// {"do": "pushAndRemoveUntil", "screen": "auth/login", "until": "first"}
  /// ```
  static const pushAndRemoveUntil = ActionSpec(
    'pushAndRemoveUntil',
    args: {...targetArgs, 'until': Prop(PropType.string, required: true)},
  );

  /// `Navigator.popAndPushNamed`: pops the current route with `result` and
  /// pushes the target.
  ///
  /// ```json
  /// {"do": "popAndPush", "route": "/receipt", "result": true}
  /// ```
  static const popAndPush = ActionSpec(
    'popAndPush',
    args: {...targetArgs, 'result': Prop(PropType.any)},
  );

  /// `Navigator.pop`: closes the route where the node that fired is (the
  /// screen, or the dialog that shows the node) and hands `result` to whoever
  /// pushed it.
  ///
  /// ```json
  /// {"do": "pop", "result": {"paid": true}}
  /// ```
  static const pop = ActionSpec('pop', args: {'result': Prop(PropType.any)});

  /// `Navigator.maybePop`: like `pop`, but respects `popScope` and the
  /// `canPop` and `on.popRequest` of the document; `as` receives what the
  /// navigator answers: `true` when the request was handled (the route
  /// closed, or a guard took it), `false` when there is no route to go
  /// back to.
  ///
  /// ```json
  /// {"do": "maybePop", "as": "handled"}
  /// ```
  static const maybePop = ActionSpec(
    'maybePop',
    args: {'result': Prop(PropType.any)},
  );

  /// `Navigator.popUntil`: pops until the route `until`, `"first"` or a
  /// route name. When no route matches it fails with `error.type`
  /// `route-match`; the Flutter navigator stops at the first route.
  ///
  /// ```json
  /// {"do": "popUntil", "until": "shop/home"}
  /// ```
  static const popUntil = ActionSpec(
    'popUntil',
    args: {'until': Prop(PropType.string, required: true)},
  );

  /// `Navigator.canPop`: `as` receives whether there is a route to go back
  /// to.
  ///
  /// ```json
  /// {"do": "canPop", "as": "back"}
  /// ```
  static const canPop = ActionSpec('canPop');

  /// `showGeneralDialog`: shows [contentArgs] over the screen without a
  /// design of its own; `as` receives the value of the `pop` inside it.
  ///
  /// ```json
  /// {"do": "showGeneralDialog", "child": {"type": "center", "children": [...]},
  ///  "barrierDismissible": true, "barrierLabel": "Close", "as": "choice"}
  /// ```
  static const showGeneralDialog = ActionSpec(
    'showGeneralDialog',
    args: {
      ...contentArgs,
      'barrierDismissible': Prop(PropType.boolean),
      'barrierLabel': Prop(PropType.string),
      'barrierColor': Prop(PropType.color),
      'transitionDuration': Prop(PropType.duration),
    },
  );

  /// Loads the next page of a feed of the document (the first one, while
  /// nothing came or the first page failed). Ignored while a page is on
  /// its way and after the end; ends when the page comes or fails, and a
  /// failure goes to the `error` of the feed, not to `onError`.
  ///
  /// ```json
  /// {"do": "loadMore", "feed": "orders"}
  /// ```
  static const loadMore = ActionSpec(
    'loadMore',
    args: {'feed': Prop(PropType.string, required: true)},
  );

  /// Loads a feed again from the first page, cancelling the page on its
  /// way; the items on screen stay until the new first page comes. A
  /// `refresh` while another one runs waits for it. Ends when the page
  /// comes or fails; a failure keeps the items and goes to the `error` of
  /// the feed.
  ///
  /// ```json
  /// {"do": "refresh", "feed": "orders"}
  /// ```
  static const refresh = ActionSpec(
    'refresh',
    args: {'feed': Prop(PropType.string, required: true)},
  );

  /// The actions of the feeds, in the order of [sdkActionSpecs].
  static const feeds = <ActionSpec>[loadMore, refresh];

  /// The navigation actions, in the order of [sdkActionSpecs].
  static const navigation = <ActionSpec>[
    push,
    pushReplacement,
    pushAndRemoveUntil,
    popAndPush,
    pop,
    maybePop,
    popUntil,
    canPop,
    showGeneralDialog,
  ];
}

/// `fetch`, the navigation actions ([SdkActionSpecs.navigation]) and the
/// actions of the feeds ([SdkActionSpecs.feeds]), in this order.
const sdkActionSpecs = <ActionSpec>[
  SdkActionSpecs.fetch,
  ...SdkActionSpecs.navigation,
  ...SdkActionSpecs.feeds,
];
