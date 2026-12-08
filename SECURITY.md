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
- **Service isolation & path traversal protection**: screens never see base
  URLs, tokens or secrets. `fetch` accepts only relative paths validated by
  `SdkActionSpecs.fetchPathProblem` (rejecting `..`, `%2e%2e`, backslashes,
  query/fragment injection and scheme-relative URLs).
- **Resource & DoS limits**:
  - Document nesting depth capped at `Protocol.maxDocumentDepth` (256).
  - Expression nesting & interpolation depth capped at `ExprParser.maxNesting`.
  - Action `run` recursion capped at `Protocol.maxRunDepth` (64), yielding to
    the event loop on long sequences.
  - Expression evaluation step/allocation budget enforced via
    `EvaluationLimits` (`registry.evaluationLimits(...)`).
- **Integrity verification**: `TramaRepository` verifies SHA-256 content hashes
  of downloaded screen files against the manifest before decoding.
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

## Reporting a vulnerability

Please **do not** open public GitHub issues for security vulnerabilities.
Instead, report them privately by emailing **contact@arvidev.com** (or using
GitHub Private Vulnerability Reporting on this repository) with:

- Affected package(s) and version(s)
- Minimal reproduction JSON/code or proof of concept
- Potential impact and any suggested mitigation

We aim to acknowledge reports within 72 hours and coordinate a fix before
public disclosure.
