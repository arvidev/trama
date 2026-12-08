# Security Policy

## Threat model for Server-Driven UI

Because **trama** parses and executes JSON documents downloaded from a server
or CDN, untrusted or compromised payloads are treated as a first-class security
boundary. The SDK enforces the following defenses by default:

- **No dynamic code execution**: there is no `eval`, no arbitrary Dart
  reflection, and no runtime code generation. Expressions run in a small,
  side-effect-free evaluator over an explicit allowlist of functions.
- **Explicit capability boundary**: screens can only invoke components,
  actions, functions and named services explicitly registered by the host app
  in `TramaRegistry`.
- **Service isolation & path traversal protection**: screens name a service,
  never its base URL, and the SDK adds no credential of its own; the
  service decides host and authentication. `fetch` accepts only relative
  paths validated by `SdkActionSpecs.fetchPathProblem` (rejecting `..`,
  `%2e%2e`, backslashes, query/fragment injection and scheme-relative
  URLs), and only headers validated by `SdkActionSpecs.fetchHeaderProblem`:
  HTTP token names, no CR, LF or NUL in values, and none of
  `SdkActionSpecs.reservedHeaders` (`host`, `content-length`,
  `transfer-encoding`, `connection`, `proxy-authorization`...). Whatever the
  service answers (status, body, headers) reaches the screen.
- **`HttpTramaService` keeps the credentials of the app**: a header of its
  `headers` named in `protectedHeaders` (`authorization`, `cookie`,
  `proxy-authorization` by default) is never replaced by a header of the
  request, so a screen cannot swap the token of the app; a screen may
  still send one when the app set none. `set-cookie` is left out of the
  response headers (`forwardSetCookie: true` lets it through).
- **`HttpTramaSource` stays inside its base**: a path with a `.` or `..`
  segment (even percent-encoded), `\`, `?`, `#` or a host is refused
  before any request (the repository already checks the `file` of every
  candidate). It follows at most `maxRedirects` (3) redirects itself, only
  inside the origin of its base unless `allowCrossOriginRedirects` is
  `true`, and then without `authorization` and `cookie` on the hop that
  leaves it.
- **Resource & DoS limits**:
  - Document nesting depth capped at `Protocol.maxDocumentDepth` (256).
  - Expression nesting & interpolation depth capped at `ExprParser.maxNesting`.
  - Action `run` recursion capped at `Protocol.maxRunDepth` (64).
  - Expression evaluation step/allocation budget enforced via
    `EvaluationLimits.maxSteps` (`registry.evaluationLimits(...)`): every
    node costs a step, and every text, list or map built by a function, by
    `+` or by a `${...}` text costs its length.
  - Size of every value an evaluation builds capped by
    `EvaluationLimits.maxValueSize` (2^23 by default), counting shared
    sub-values once per copy, so a list that holds itself (`[a, a]`, again
    and again) fails before it is stored, encoded or shown; `replace` and
    `join` check the size of their result before building it.
  - Action steps of one firing (an event or a `run` of the app, with its
    `run`s, `parallel` branches, `unawaited` work, `onError` and `finally`)
    capped by `EvaluationLimits.maxActionSteps` (100,000 by default); the
    branches of a firing yield to the event loop together every
    `ActionInterpreter.yieldEvery` steps.
  - `pattern`s of the `inputFormatters` of a text field must pass
    `PropType.formatterPatternProblem`: at most 256 characters, no
    backreference, and no repeated group that repeats or alternates inside
    (`(a+)+`, `(a|ab)*`); the Flutter renderer skips the other ones. This is
    a heuristic against catastrophic backtracking, not a proof: a pattern
    with several adjacent unbounded quantifiers can still be slow on long
    input.
  - Response bodies capped by `maxResponseBytes`: 4 MiB in
    `HttpTramaSource`, 8 MiB in `HttpTramaService` (`null` lifts the
    limit). A larger one fails with an `HttpException` from its
    `Content-Length`, or as soon as the bytes read pass the limit, and
    the rest is not downloaded.
- **Integrity verification**: `TramaRepository` verifies the SHA-256 of
  every screen file it decodes against the hash in the manifest, whatever
  the origin (remote, cache or bundled), and drops a cached file that does
  not match. Before reading anything it requires the `hash` of the
  candidate to be 64 hex digits (it is also the cache key) and its `file`
  to stay inside the folder of the manifest. The manifest itself is **not**
  authenticated by the SDK: whoever can change the manifest can change the
  screens, so authenticate it (HTTPS, or a signature checked in a
  `SourceMiddleware`).
- **Sensitive data redaction**: an app action class that overrides
  `bool get sensitive => true` (a `TramaAction`; its derived `ActionSpec` is
  sensitive) and `ServiceSpec(sensitive: true)` omit arguments, headers,
  bodies, results and raw errors from `TramaError` reports and
  `TramaObserver` events.

## Hardening recommendations for host apps

- Serve manifests and screen bundles exclusively over HTTPS (or sign/verify
  manifests via a `SourceMiddleware`).
- Mark payment, authentication and PII actions (`bool get sensitive => true`
  in the `TramaAction` class) and services (`sensitive: true`) as sensitive,
  and set explicit `timeout` values.
- Keep `TramaInspectorOverlay(enabled: kDebugMode)` disabled in release builds.
- Know what a screen can still reach, and narrow it in the app where it
  matters:
  - **Routes**: a `route` target goes to `TramaFlutter.onRoute`, then
    `TramaFlutter.pages`, then `Navigator.pushNamed`, so by default a
    screen can open any named route of the app. Give
    `TramaFlutter(allowNamedRoute: const {'/help', ...}.contains)` to list
    the names that may reach `pushNamed` (a refused one fails the action
    and opens nothing), or resolve only the routes meant for screens in
    `onRoute`, or give a `TramaNavigator` that refuses the others.
  - **Images**: the `image` components load any URL the document gives
    (with the `headers` it gives), so a screen can make the device contact
    any host, and send it data of its state in the URL. Restrict the hosts
    in the app (a custom `image` builder, or an `HttpOverrides`/client
    policy) when screens can read personal data.
  - **Sizes**: `HttpTramaSource` and `HttpTramaService` read whole
    responses into memory, up to `maxResponseBytes`; lower it when the
    server is not trusted, and give a source or service of your own the
    same limit.
  - **Logout**: `StorageCache.clear()`, `repository.expire()` and
    `HttpTramaSource.clearEtags()` (the bytes it keeps for `304`s) drop
    what the last user read.

## Reporting a vulnerability

Please **do not** open public GitHub issues for security vulnerabilities.
Instead, report them privately by emailing **contact@arvidev.com** (or using
GitHub Private Vulnerability Reporting on this repository) with:

- Affected package(s) and version(s)
- Minimal reproduction JSON/code or proof of concept
- Potential impact and any suggested mitigation

We aim to acknowledge reports within 72 hours and coordinate a fix before
public disclosure.
