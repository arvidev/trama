import 'package:yaml/yaml.dart';

import 'names.dart';

/// What a request may read in a namespace.
enum Access {
  /// The whole namespace.
  full,

  /// Only the public screens: the manifest lists only them, and only their
  /// files are served.
  publicScreens,

  /// Nothing without a valid token (`401`).
  needsToken,

  /// Nothing with this token (`403`).
  denied,
}

/// A claim the token must have: the value at [path] equal to one of
/// [values] (or, when the claim is a list, holding one of them).
final class ClaimCondition {
  /// A condition on [path].
  const ClaimCondition(this.path, this.values);

  /// The claim name, a dotted path (`app_metadata.roles`); a top-level
  /// claim with that exact name wins (`https://example.com/roles`).
  final String path;

  /// The accepted values.
  final Set<Object> values;

  /// Whether [claims] satisfy the condition.
  bool matches(Map<String, Object?> claims) {
    final value = _lookup(claims);
    final found = switch (value) {
      final List<Object?> list => list,
      // OAuth scopes are one string separated by spaces.
      final String scopes when path == 'scope' || path == 'scp' => scopes.split(
        ' ',
      ),
      _ => [value],
    };
    return found.any((item) => item != null && values.contains(item));
  }

  Object? _lookup(Map<String, Object?> claims) {
    if (claims.containsKey(path)) return claims[path];
    Object? current = claims;
    for (final segment in path.split('.')) {
      if (current is! Map || !current.containsKey(segment)) return null;
      current = current[segment];
    }
    return current;
  }
}

/// The rule of one namespace.
final class NamespaceRule {
  /// A rule.
  const NamespaceRule({
    this.public = false,
    this.publicScreens = const {},
    this.anyToken = false,
    this.grants = const [],
  });

  /// Readable by anyone, without a token (`public: true`).
  final bool public;

  /// Screens readable without a token (`public_screens:`).
  final Set<String> publicScreens;

  /// Readable with any valid token (`allow: authenticated`).
  final bool anyToken;

  /// Readable with a token that satisfies every condition of one of the
  /// grants (`allow:` as a list).
  final List<List<ClaimCondition>> grants;

  /// Whether a token with [claims] reads the whole namespace.
  bool admits(Map<String, Object?> claims) =>
      anyToken || grants.any((grant) => grant.every((c) => c.matches(claims)));
}

/// What is wrong with the access rules file; the server does not start.
final class AccessRulesException implements Exception {
  /// The [message].
  const AccessRulesException(this.message);

  /// What is wrong, and where.
  final String message;

  @override
  String toString() => 'invalid access rules: $message';
}

/// Who may read each namespace, from the access rules file:
///
/// ```yaml
/// # Namespaces not listed: deny (the default) or authenticated.
/// default: deny
/// namespaces:
///   login:
///     public: true                 # anyone, without a token
///   shop:
///     public_screens: [shop/welcome]
///     allow: authenticated         # any valid token
///   backoffice:
///     allow:                       # one of these is enough
///       - role: admin              # claim role equal to admin
///       - app_metadata.roles: [editor, admin]
///         email_verified: true     # and this one too
/// ```
///
/// Without a file ([AccessRules.authenticated]) every namespace needs a
/// valid token, any valid token reads every namespace and nothing is
/// public.
final class AccessRules {
  /// Rules for [namespaces], with [defaultRule] for the others.
  const AccessRules({
    this.namespaces = const {},
    this.defaultRule = const NamespaceRule(),
  });

  /// The rules without a file: any valid token, every namespace.
  static const authenticated = AccessRules(
    defaultRule: NamespaceRule(anyToken: true),
  );

  /// Reads the rules [source] (YAML or JSON).
  factory AccessRules.parse(String source) {
    final Object? yaml;
    try {
      yaml = loadYaml(source);
    } on YamlException catch (error) {
      throw AccessRulesException(error.message);
    }
    final root = _map(yaml, 'the file');
    _keys(root, {'default', 'namespaces'}, 'the file');
    final defaultRule = switch (root['default']) {
      null || 'deny' => const NamespaceRule(),
      'authenticated' => const NamespaceRule(anyToken: true),
      final other => throw AccessRulesException(
        'default must be deny or authenticated, not "$other"',
      ),
    };
    final namespaces = <String, NamespaceRule>{};
    final listed = root['namespaces'];
    if (listed != null) {
      for (final MapEntry(:key, :value) in _map(
        listed,
        'namespaces',
      ).entries) {
        final name = '$key';
        if (!Names.isNamespace(name)) {
          throw AccessRulesException('"$name" is not a namespace');
        }
        namespaces[name] = _rule(name, value);
      }
    }
    return AccessRules(namespaces: namespaces, defaultRule: defaultRule);
  }

  static NamespaceRule _rule(String namespace, Object? value) {
    final where = 'namespaces.$namespace';
    final map = _map(value ?? const <String, Object?>{}, where);
    _keys(map, {'public', 'public_screens', 'allow'}, where);
    final public = map['public'] ?? false;
    if (public is! bool) {
      throw AccessRulesException('$where.public must be true or false');
    }
    final screens = <String>{};
    final listedScreens = map['public_screens'];
    if (listedScreens != null) {
      if (listedScreens is! List) {
        throw AccessRulesException('$where.public_screens must be a list');
      }
      for (final screen in listedScreens) {
        if (screen is! String ||
            !Names.isScreenId(screen) ||
            !screen.startsWith('$namespace/')) {
          throw AccessRulesException(
            '$where.public_screens: "$screen" is not a screen of $namespace',
          );
        }
        screens.add(screen);
      }
    }
    final allow = map['allow'];
    var anyToken = false;
    final grants = <List<ClaimCondition>>[];
    switch (allow) {
      case null:
        break;
      case 'authenticated':
        anyToken = true;
      case final List<Object?> list:
        for (var i = 0; i < list.length; i++) {
          final grant = _map(list[i], '$where.allow[$i]');
          if (grant.isEmpty) {
            throw AccessRulesException(
              '$where.allow[$i] is empty; use allow: authenticated for any '
              'valid token',
            );
          }
          grants.add([
            for (final MapEntry(:key, :value) in grant.entries)
              ClaimCondition('$key', _values(value, '$where.allow[$i].$key')),
          ]);
        }
      default:
        throw AccessRulesException(
          '$where.allow must be authenticated or a list of claims',
        );
    }
    return NamespaceRule(
      public: public,
      publicScreens: screens,
      anyToken: anyToken,
      grants: grants,
    );
  }

  static Set<Object> _values(Object? value, String where) {
    final list = value is List ? value : [value];
    final values = <Object>{};
    for (final item in list) {
      if (item is! String && item is! num && item is! bool) {
        throw AccessRulesException(
          '$where must be a string, number or boolean (or a list of them)',
        );
      }
      values.add(item!);
    }
    if (values.isEmpty) throw AccessRulesException('$where has no value');
    return values;
  }

  static Map<Object?, Object?> _map(Object? value, String where) {
    if (value is Map) return value;
    throw AccessRulesException('$where must be a map');
  }

  static void _keys(Map<Object?, Object?> map, Set<String> known, String at) {
    for (final key in map.keys) {
      if (!known.contains('$key')) {
        throw AccessRulesException('$at: unknown key "$key"');
      }
    }
  }

  /// The listed namespaces.
  final Map<String, NamespaceRule> namespaces;

  /// The rule of the namespaces not listed.
  final NamespaceRule defaultRule;

  /// The rule of [namespace].
  NamespaceRule ruleFor(String namespace) =>
      namespaces[namespace] ?? defaultRule;

  /// What a request with [claims] (`null` without a token) may read in
  /// [namespace].
  Access decide(String namespace, Map<String, Object?>? claims) {
    final rule = ruleFor(namespace);
    if (rule.public) return Access.full;
    if (claims == null) {
      return rule.publicScreens.isEmpty
          ? Access.needsToken
          : Access.publicScreens;
    }
    if (rule.admits(claims)) return Access.full;
    return rule.publicScreens.isEmpty ? Access.denied : Access.publicScreens;
  }
}
