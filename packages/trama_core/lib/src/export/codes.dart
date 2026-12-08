/// What a problem code of `trama export` and `trama check` means and how
/// to fix it: one entry of [diagnosticCodes].
///
/// ```dart
/// final code = explainDiagnostic('unknown-identifier')!;
/// print('${code.code} (${code.severity}): ${code.meaning}');
/// print(code.fix);
/// ```
final class DiagnosticCode {
  /// The explanation of [code].
  const DiagnosticCode(
    this.code, {
    required this.severity,
    required this.source,
    required this.meaning,
    required this.fix,
  });

  /// The stable code, as `unknown-identifier`.
  final String code;

  /// `error`, `warning`, or when it depends, which one and when.
  final String severity;

  /// What reports it: `validation` (the contracts and the protocol, also
  /// run by an app on the documents it receives), `package` (checks that
  /// need every screen of the package), `export` (the export of a screen)
  /// or `command` (the command line: files, app versions, compilation).
  final String source;

  /// What is wrong.
  final String meaning;

  /// How to fix it.
  final String fix;

  /// `{"code", "severity", "source", "meaning", "fix"}`.
  Map<String, Object?> toJson() => {
    'code': code,
    'severity': severity,
    'source': source,
    'meaning': meaning,
    'fix': fix,
  };
}

/// The explanation of [code], or `null` when it is not a code of trama (a
/// `TramaValidator` of the project reports codes of its own).
DiagnosticCode? explainDiagnostic(String code) {
  for (final entry in diagnosticCodes) {
    if (entry.code == code) return entry;
  }
  return null;
}

const _validation = 'validation';
const _package = 'package';
const _export = 'export';
const _command = 'command';

/// Every problem code `trama export` and `trama check` report, in the
/// order of their sources: validation, package, export and command.
/// Codes never change; messages may.
const diagnosticCodes = <DiagnosticCode>[
  DiagnosticCode(
    'unknown-component',
    severity: 'error (warning when the node has a fallback)',
    source: _validation,
    meaning: 'the `type` of a node is not in the catalog.',
    fix:
        'declare the ComponentSpec in the catalog of the module (its '
        '`catalog` getter), use a component of the basic catalog, or give '
        'the node a `fallback` for apps that do not know it.',
  ),
  DiagnosticCode(
    'unknown-prop',
    severity: 'warning',
    source: _validation,
    meaning: 'a prop the component does not declare; the app ignores it.',
    fix: 'fix the name or add the prop to the spec of the component.',
  ),
  DiagnosticCode(
    'unknown-variant',
    severity: 'error',
    source: _validation,
    meaning: 'the `variant` (named constructor) is not declared.',
    fix: 'use a variant of the spec, as `tonal` for FilledButton.tonal.',
  ),
  DiagnosticCode(
    'variant-prop',
    severity: 'warning',
    source: _validation,
    meaning: 'a prop of another constructor than the chosen `variant`.',
    fix: 'move the prop to the constructor that declares it.',
  ),
  DiagnosticCode(
    'slot-shape',
    severity: 'error',
    source: _validation,
    meaning: 'a list in a single slot, or a single node in a list slot.',
    fix: 'pass one widget to a single slot and a list to a list slot.',
  ),
  DiagnosticCode(
    'child-type',
    severity: 'error',
    source: _validation,
    meaning: 'a child of a type the component does not accept.',
    fix: 'use one of the child types the spec lists (`childTypes`).',
  ),
  DiagnosticCode(
    'parent',
    severity: 'error',
    source: _validation,
    meaning: 'a node inside a parent its component does not accept.',
    fix: 'put the node directly under one of the parents of its spec.',
  ),
  DiagnosticCode(
    'ancestor',
    severity: 'error',
    source: _validation,
    meaning: 'a node outside the ancestor its component requires.',
    fix:
        'wrap it in the required ancestor, as a Radio inside a RadioGroup or '
        'a form field inside a Form.',
  ),
  DiagnosticCode(
    'node-arg',
    severity: 'error',
    source: _validation,
    meaning: 'an argument of type `node` that is not a valid node.',
    fix: 'pass a widget of the DSL (a node) to that argument.',
  ),
  DiagnosticCode(
    'target-unknown',
    severity: 'error',
    source: _validation,
    meaning: 'the `target` of a method step is not the id of a node.',
    fix:
        'give the node a Key and call Do.method with the same Key, as '
        "`const signup = Key('signup')`.",
  ),
  DiagnosticCode(
    'method-unknown',
    severity: 'error',
    source: _validation,
    meaning: 'a method the component of the target does not declare.',
    fix: 'call a method of the spec, as `validate` of a Form.',
  ),
  DiagnosticCode(
    'missing-prop',
    severity: 'error',
    source: _validation,
    meaning: 'a required prop is missing.',
    fix: 'pass the prop the spec marks as required.',
  ),
  DiagnosticCode(
    'prop-type',
    severity: 'error',
    source: _validation,
    meaning:
        'a constant prop of the wrong type, or an expression in a '
        'configuration prop.',
    fix:
        'pass a value of the type of the spec (trama_catalog shows it); a '
        'configuration prop (maxLines, clipBehavior...) takes a constant.',
  ),
  DiagnosticCode(
    'unknown-event',
    severity: 'error',
    source: _validation,
    meaning: 'an event the component does not fire.',
    fix: 'use an event of the spec, as `pressed` for onPressed.',
  ),
  DiagnosticCode(
    'unknown-slot',
    severity: 'error',
    source: _validation,
    meaning: 'a slot the component does not declare.',
    fix: 'use a slot of the spec or add it to the spec.',
  ),
  DiagnosticCode(
    'children',
    severity: 'error',
    source: _validation,
    meaning: 'more children than the component accepts.',
    fix: 'wrap the children in a Column or Row, or use the right component.',
  ),
  DiagnosticCode(
    'bind-unsupported',
    severity: 'error',
    source: _validation,
    meaning: '`bind` on a component that has no bind.',
    fix: 'bind an input component, or set the state with an action.',
  ),
  DiagnosticCode(
    'unknown-action',
    severity: 'error',
    source: _validation,
    meaning: 'the `do` of a step is not an action of the catalog.',
    fix:
        'declare the ActionSpec in the catalog (and register it in the app) '
        'or fix the name.',
  ),
  DiagnosticCode(
    'unknown-arg',
    severity: 'warning',
    source: _validation,
    meaning: 'an argument the action does not declare; the app ignores it.',
    fix: 'fix the name or add the argument to the ActionSpec.',
  ),
  DiagnosticCode(
    'missing-arg',
    severity: 'error',
    source: _validation,
    meaning: 'a required argument of an action or method is missing.',
    fix: 'pass every argument the spec marks as required.',
  ),
  DiagnosticCode(
    'arg-type',
    severity: 'error',
    source: _validation,
    meaning:
        'a constant argument of the wrong type, or an expression in a '
        'configuration argument.',
    fix:
        'pass a value of the type of the spec; a configuration argument '
        'takes a constant.',
  ),
  DiagnosticCode(
    'unknown-function',
    severity: 'error',
    source: _validation,
    meaning:
        'a function of an expression is neither in the catalog nor in the '
        '`functions` of the document.',
    fix: 'declare the FunctionSpec in the catalog or fix the name.',
  ),
  DiagnosticCode(
    'function-arity',
    severity: 'error',
    source: _validation,
    meaning: 'a function called with the wrong number of arguments.',
    fix: 'pass as many arguments as its FunctionSpec allows.',
  ),
  DiagnosticCode(
    'shadowed-function',
    severity: 'warning',
    source: _validation,
    meaning: 'a document function hides a built-in one of the same name.',
    fix: 'rename the document function.',
  ),
  DiagnosticCode(
    'unknown-identifier',
    severity: 'error',
    source: _validation,
    meaning: 'a name in an expression that is neither state nor a local.',
    fix:
        'declare it with state(...) (or local(...) for the result of a '
        'step), or use a field of env or params.',
  ),
  DiagnosticCode(
    'unknown-param',
    severity: 'error',
    source: _validation,
    meaning: '`params.x` is not declared in the `params` of the screen.',
    fix: 'declare the parameter with param(...) in the screen.',
  ),
  DiagnosticCode(
    'read-only',
    severity: 'error',
    source: _validation,
    meaning: 'a write (`set` or `bind`) to `env` or `params`.',
    fix: 'copy the value into a state and write the state.',
  ),
  DiagnosticCode(
    'undeclared-state',
    severity: 'warning',
    source: _validation,
    meaning: 'a write to a state key the document `state` does not declare.',
    fix: 'declare the key with state(...) and its initial value.',
  ),
  DiagnosticCode(
    'recursive-action',
    severity:
        'error when the action always runs itself, warning when only a '
        'branch does',
    source: _validation,
    meaning: 'a named action reaches itself through `run`.',
    fix: 'make a condition end the recursion, or remove it.',
  ),
  DiagnosticCode(
    'return-outside-action',
    severity: 'error',
    source: _validation,
    meaning:
        '`return` outside the named actions, `popRequest` and the events of '
        'a component that answer.',
    fix: 'move Do.returns into a named action or a feed load.',
  ),
  DiagnosticCode(
    'reserved-key',
    severity: 'warning',
    source: _validation,
    meaning: 'an unknown `\$...` key; it is ignored.',
    fix: 'remove the key; keys starting with \$ are reserved.',
  ),
  DiagnosticCode(
    'service-not-constant',
    severity: 'error',
    source: _validation,
    meaning: 'the `service` of a fetch is an expression.',
    fix:
        'use the ServiceSpec constant: the manifest lists the services of '
        'each screen.',
  ),
  DiagnosticCode(
    'unknown-service',
    severity: 'error',
    source: _validation,
    meaning: 'the service of a fetch is not in the catalog.',
    fix: 'declare the ServiceSpec in the services of the catalog.',
  ),
  DiagnosticCode(
    'fetch-path',
    severity: 'error',
    source: _validation,
    meaning:
        'the `path` of a fetch is not relative to the service (a host, a '
        'scheme or `..`).',
    fix: "write the path from the base of the service, as '/orders/1'.",
  ),
  DiagnosticCode(
    'navigation-target',
    severity: 'error',
    source: _validation,
    meaning:
        'a navigation without exactly one of `screen` and `route` (and '
        '`child` in dialogs and sheets), or with the arguments of another '
        'target.',
    fix: 'pass a screen id, an app route or a child, only one of them.',
  ),
  DiagnosticCode(
    'invalid-screen',
    severity: 'error',
    source: _validation,
    meaning: 'the `screen` of a navigation is not a screen id.',
    fix: 'use "namespace/name", as "shop/home".',
  ),
  DiagnosticCode(
    'route-match',
    severity: 'error',
    source: _validation,
    meaning: 'a constant `until` that is empty.',
    fix: 'use "first" or a route name.',
  ),
  DiagnosticCode(
    'screen-missing-param',
    severity: 'error',
    source: _validation,
    meaning: 'a required parameter of the target screen is missing.',
    fix: 'pass every required parameter of the target in `params`.',
  ),
  DiagnosticCode(
    'screen-param-type',
    severity: 'error',
    source: _validation,
    meaning: 'a constant parameter of the wrong type for the target screen.',
    fix: 'pass a value of the type the target declares.',
  ),
  DiagnosticCode(
    'screen-unknown-param',
    severity: 'warning',
    source: _validation,
    meaning: 'a parameter the target screen does not declare.',
    fix: 'fix the name or declare the parameter in the target.',
  ),
  DiagnosticCode(
    'feed-unknown',
    severity: 'error',
    source: _validation,
    meaning:
        'a constant `feed` of a node, `loadMore` or `refresh` that is no '
        'feed of the document.',
    fix: 'declare the feed with feed(...) in the screen.',
  ),
  DiagnosticCode(
    'feed-readonly',
    severity: 'error',
    source: _validation,
    meaning: '`set` or `bind` on the state of a feed; only its pages write it.',
    fix: 'use loadMore or refresh, or keep the value in another state.',
  ),
  DiagnosticCode(
    'shared-unknown',
    severity: 'error',
    source: _validation,
    meaning: 'a key of `shared` that `state` does not declare.',
    fix: 'declare the state, or remove it from shared.',
  ),
  DiagnosticCode(
    'sensitive-unknown',
    severity: 'error',
    source: _validation,
    meaning: 'a key of `sensitive` that `state` does not declare.',
    fix: 'declare the state, or remove it from sensitive.',
  ),
  DiagnosticCode(
    'duplicate-node-id',
    severity:
        'error when two nodes of the JSON have the same id, warning when the '
        'runtime repeats it (for, templates)',
    source: _package,
    meaning:
        'two nodes with the same id: the same Key twice, or a Key inside a '
        'list or a template used more than once.',
    fix: 'give each node its own Key, or none inside lists.',
  ),
  DiagnosticCode(
    'duplicate-item-key',
    severity:
        'warning (error when the list is a constant of two or more items)',
    source: _package,
    meaning:
        'the `key` of a ForEach reads neither the item nor the index, so '
        'every item gets the same key.',
    fix: "key the items by an id of the item, as `(item) => item['id']`.",
  ),
  DiagnosticCode(
    'unknown-screen',
    severity: 'error for `screen`, warning for `until`',
    source: _package,
    meaning:
        'navigation to a screen of the namespace of the package that the '
        'export does not produce.',
    fix: 'create the screen in the package or fix the id.',
  ),
  DiagnosticCode(
    'requires-grew',
    severity: 'warning',
    source: _package,
    meaning:
        'the newest candidate of a screen needs more than the published one, '
        'and no kept candidate covers the app versions that opened it.',
    fix:
        'keep the older candidate with --previous and --keep-for, or release '
        'an app version that has the new requirement first.',
  ),
  DiagnosticCode(
    'dsl',
    severity: 'error',
    source: _export,
    meaning:
        'the DSL threw while building the screen, or while the module '
        'created its screens (an invalid id in a constructor).',
    fix: 'read the message: it names the call of the DSL that is wrong.',
  ),
  DiagnosticCode(
    'load',
    severity: 'error',
    source: _export,
    meaning: 'the `namespace` or the `screens` of a module threw.',
    fix:
        'check the module and the constructors and fields of its screens; '
        'the message says what was thrown.',
  ),
  DiagnosticCode(
    'id',
    severity: 'error',
    source: _export,
    meaning: 'an invalid screen id.',
    fix: 'use "namespace/name", as "shop/home".',
  ),
  DiagnosticCode(
    'duplicate-id',
    severity: 'error',
    source: _export,
    meaning: 'two screens of a module have the same id.',
    fix: 'give each screen a unique id.',
  ),
  DiagnosticCode(
    'namespace',
    severity: 'error',
    source: _export,
    meaning:
        'the namespace of a module is invalid, or a screen id does not start '
        'with the namespace of the module that lists it.',
    fix:
        'use a namespace of lowercase letters, digits and "_"; start the id '
        'with "<namespace>/", or list the screen in the module of its '
        'namespace.',
  ),
  DiagnosticCode(
    'duplicate-namespace',
    severity: 'error',
    source: _export,
    meaning: 'two modules of the package have the same namespace.',
    fix:
        'give each module its own namespace, or join their screens in one '
        'module.',
  ),
  DiagnosticCode(
    'no-screens',
    severity: 'error',
    source: _export,
    meaning: 'a module lists no screen.',
    fix: 'return its screens from `screens`, as `[HomeScreen()]`.',
  ),
  DiagnosticCode(
    'unlisted-screen',
    severity: 'error',
    source: _export,
    meaning:
        'a class of lib/ extends Screen and no module lists it in `screens`.',
    fix:
        'add an instance of it to the `screens` of the module of its '
        'namespace, or make the class abstract.',
  ),
  DiagnosticCode(
    'non-deterministic',
    severity: 'error',
    source: _export,
    meaning: 'two generations of the screen gave different JSON.',
    fix:
        'do not read the clock, random numbers or mutable globals while '
        'building the screen; read them at runtime through state or env.',
  ),
  DiagnosticCode(
    'format',
    severity: 'error',
    source: _export,
    meaning: 'the generated JSON does not follow the protocol.',
    fix: 'read the path in the message; usually a value the DSL cannot encode.',
  ),
  DiagnosticCode(
    'validator',
    severity: 'error',
    source: _export,
    meaning: 'a TramaValidator of the module threw.',
    fix: 'fix the validator in the `validators` of the module.',
  ),
  DiagnosticCode(
    'size',
    severity: 'warning',
    source: _export,
    meaning: 'the screen JSON is over 64 KiB.',
    fix: 'load parts with Defer, or move big lists to a service or env.',
  ),
  DiagnosticCode(
    'repeated-subtree',
    severity: 'warning',
    source: _export,
    meaning: 'a subtree of at least 300 bytes repeats in the screen.',
    fix:
        'write it once: a StatelessWidget used as a template, a ForEach or a '
        'named action.',
  ),
  DiagnosticCode(
    'out-of-date',
    severity: 'error',
    source: _command,
    meaning: 'an exported file differs from what the screens produce now.',
    fix: 'run trama export with the same --out and commit the result.',
  ),
  DiagnosticCode(
    'lost-screen',
    severity: 'error',
    source: _command,
    meaning:
        'an app version of --capabilities or --keep-for opened a screen of '
        'the published manifest and opens no candidate of it now '
        '(--require-compatible).',
    fix:
        'keep the older candidates with --previous and --keep-for, keep the '
        'screen in the package, or stop serving that app version.',
  ),
  DiagnosticCode(
    'usage',
    severity: 'error',
    source: _command,
    meaning: 'the command line or the files it reads are wrong (exit code 64).',
    fix: 'read the message; trama export --help lists the options.',
  ),
  DiagnosticCode(
    'compile-error',
    severity: 'error',
    source: _command,
    meaning:
        'the generated export script did not compile (exit code 70): a Dart '
        'error in a screen, the catalog or a contract.',
    fix: 'run dart analyze in the screens package and fix the error.',
  ),
  DiagnosticCode(
    'export-failed',
    severity: 'error',
    source: _command,
    meaning: 'the export failed and printed no problem that explains it.',
    fix: 'read the message; run trama export to see the whole output.',
  ),
];
