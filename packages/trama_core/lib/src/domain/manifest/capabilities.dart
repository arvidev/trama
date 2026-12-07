import 'dart:convert';

import '../contract/catalog.dart';
import '../errors.dart';
import '../protocol/protocol.dart';
import '../support/sha256.dart';

/// What an app can open: the protocol range, the expression grammar and the
/// version of each registered component, action, function and service.
///
/// The app gets its own from `registry.capabilities`; the repository picks
/// the first manifest candidate whose `requires` these satisfy. A server
/// (BFF) or the export can compute them without Flutter, and every released
/// app version can publish its JSON so `trama export
/// --capabilities` reports what each version opens.
///
/// ```dart
/// final capabilities = registry.capabilities;
/// File('capabilities/app-2.0.json')
///     .writeAsStringSync(jsonEncode(capabilities.toJson()));
///
/// final old = Capabilities.fromJson(
///   jsonDecode(File('capabilities/app-1.0.json').readAsStringSync())
///       as Map<String, Object?>,
/// );
/// manifest.entry('shop/home')!.select(old); // the candidate 1.0 opens
/// ```
final class Capabilities {
  /// Creates capabilities; the protocol and grammar default to this SDK.
  Capabilities({
    this.protocol = (min: Protocol.minVersion, max: Protocol.maxVersion),
    this.grammar = Protocol.grammarVersion,
    Map<String, int> components = const {},
    Map<String, int> actions = const {},
    Map<String, int> functions = const {},
    Map<String, int> services = const {},
  }) : components = _sorted(components),
       actions = _sorted(actions),
       functions = _sorted(functions),
       services = _sorted(services);

  /// The capabilities of an app that registered exactly the specs of
  /// [catalog], each at its `version`.
  factory Capabilities.of(TramaCatalog catalog) => Capabilities(
    components: {
      for (final spec in catalog.components.values) spec.name: spec.version,
    },
    actions: {
      for (final spec in catalog.actions.values) spec.name: spec.version,
    },
    functions: {
      for (final spec in catalog.functions.values) spec.name: spec.version,
    },
    services: {
      for (final spec in catalog.services.values) spec.name: spec.version,
    },
  );

  /// Reads the form written by [toJson]; an invalid shape is a
  /// [TramaFormatException]. A missing name map is empty.
  factory Capabilities.fromJson(Map<String, Object?> json) {
    final range = json['sdui'];
    final protocol = switch (range) {
      [final int min, final int max] => (min: min, max: max),
      final int only => (min: only, max: only),
      _ => throw TramaFormatException(
        'expected [min, max] or an integer',
        path: 'sdui',
      ),
    };
    final grammar = json['expr'];
    if (grammar is! int) {
      throw TramaFormatException('expected an integer', path: 'expr');
    }
    return Capabilities(
      protocol: protocol,
      grammar: grammar,
      components: _versions(json['components'], 'components'),
      actions: _versions(json['actions'], 'actions'),
      functions: _versions(json['functions'], 'functions'),
      services: _versions(json['services'], 'services'),
    );
  }

  /// The protocol versions (`sdui`) the app opens.
  final ({int min, int max}) protocol;

  /// The expression grammar version (`expr`).
  final int grammar;

  /// Component versions by name.
  final Map<String, int> components;

  /// Action versions by name.
  final Map<String, int> actions;

  /// Function versions by name.
  final Map<String, int> functions;

  /// Service versions by name.
  final Map<String, int> services;

  /// The SHA-256, in lowercase hex, of [toJson] encoded without spaces
  /// (keys sorted, as [toJson] writes them): the same capabilities always
  /// give the same hash, in any language.
  ///
  /// It is what `CapabilitiesHeader` sends, so a server that keeps the
  /// capabilities of each released version indexed by hash knows what the
  /// app opens without receiving the whole list.
  String get hash => _hash ??= sha256(utf8.encode(jsonEncode(toJson())));

  String? _hash;

  /// The JSON form, with `sdui` as `[min, max]`:
  ///
  /// ```json
  /// {"actions": {"fetch": 1}, "components": {"text": 1}, "expr": 1,
  ///  "functions": {"upper": 1}, "sdui": [1, 1], "services": {"shop.orders": 1}}
  /// ```
  Map<String, Object?> toJson() => {
    'actions': actions,
    'components': components,
    'expr': grammar,
    'functions': functions,
    'sdui': [protocol.min, protocol.max],
    'services': services,
  };

  static Map<String, int> _sorted(Map<String, int> versions) =>
      Map.unmodifiable({
        for (final name in versions.keys.toList()..sort()) name: versions[name],
      });
}

/// A name → version map from JSON. A missing one is empty.
Map<String, int> _versions(Object? json, String path) {
  if (json == null) return const {};
  if (json is! Map) {
    throw TramaFormatException('expected a name → version object', path: path);
  }
  return {
    for (final MapEntry(:key, :value) in json.entries)
      '$key': value is int
          ? value
          : throw TramaFormatException(
              'expected an integer',
              path: '$path.$key',
            ),
  };
}
