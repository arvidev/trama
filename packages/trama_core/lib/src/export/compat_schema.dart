import 'dart:convert';

import '../domain/manifest/manifest.dart';

const _dialect = 'https://json-schema.org/draft/2020-12/schema';

const _versions = <String, Object?>{
  'type': 'object',
  'additionalProperties': <String, Object?>{'type': 'integer', 'minimum': 1},
};

/// A JSON Schema (Draft 2020-12) of `manifest.json`, the format
/// [Manifest.format]: for a server written in another language that reads
/// the manifest and selects the candidate of each app itself.
///
/// The selection rule is the one of `ManifestEntry.select`: the first
/// candidate (they go from newest to oldest) whose `requires` the app
/// satisfies. A candidate satisfies an app when `requires.sdui` is in its
/// `sdui` range, `requires.expr` is at most its `expr`, every component,
/// action, function and service of `requires` is in the app with at least
/// that version, and `requires` has no other key: a key the reader does
/// not know means the candidate does not open.
///
/// ```dart
/// File('manifest.schema.json').writeAsStringSync(
///   formatJsonSchema(manifestJsonSchema()),
/// );
/// ```
Map<String, Object?> manifestJsonSchema() => <String, Object?>{
  r'$schema': _dialect,
  'title': 'trama manifest',
  'description':
      'The index of the screens of a namespace, as trama export '
      'writes it to <out>/<namespace>/manifest.json.',
  'type': 'object',
  'required': const ['manifest', 'namespace', 'package', 'screens'],
  'properties': <String, Object?>{
    'manifest': const <String, Object?>{'const': Manifest.format},
    'namespace': const <String, Object?>{'type': 'string', 'minLength': 1},
    'package': const <String, Object?>{'type': 'string', 'minLength': 1},
    'screens': const <String, Object?>{
      'type': 'array',
      'items': <String, Object?>{r'$ref': r'#/$defs/screen'},
    },
  },
  r'$defs': <String, Object?>{
    'screen': const <String, Object?>{
      'type': 'object',
      'required': ['id', 'source', 'candidates'],
      'properties': <String, Object?>{
        'id': <String, Object?>{'type': 'string', 'minLength': 1},
        'source': <String, Object?>{'type': 'string', 'minLength': 1},
        'params': <String, Object?>{
          'type': 'object',
          'additionalProperties': <String, Object?>{'type': 'object'},
        },
        'candidates': <String, Object?>{
          'description': 'From newest to oldest.',
          'type': 'array',
          'minItems': 1,
          'items': <String, Object?>{r'$ref': r'#/$defs/candidate'},
        },
      },
    },
    'candidate': const <String, Object?>{
      'type': 'object',
      'required': ['file', 'hash', 'bytes', 'requires'],
      'properties': <String, Object?>{
        'file': <String, Object?>{
          'description': 'Relative to the manifest folder.',
          'type': 'string',
          'minLength': 1,
        },
        'hash': <String, Object?>{
          'description': 'SHA-256 of the file, in lowercase hex.',
          'type': 'string',
          'pattern': r'^[0-9a-f]{64}$',
        },
        'bytes': <String, Object?>{'type': 'integer', 'minimum': 0},
        'requires': <String, Object?>{r'$ref': r'#/$defs/requires'},
      },
    },
    'requires': const <String, Object?>{
      'description':
          'What the app needs to open the candidate. A key not listed here '
          'means the candidate does not open.',
      'type': 'object',
      'required': ['sdui', 'expr', 'components', 'actions', 'functions'],
      'properties': <String, Object?>{
        'sdui': <String, Object?>{'type': 'integer', 'minimum': 1},
        'expr': <String, Object?>{'type': 'integer', 'minimum': 1},
        'components': _versions,
        'actions': _versions,
        'functions': _versions,
        'services': _versions,
      },
    },
  },
};

/// A JSON Schema (Draft 2020-12) of a capabilities file, the
/// `Capabilities.toJson` of a released app version: what `--capabilities`
/// and `--keep-for` read and what a server indexes by `Capabilities.hash`
/// (the SHA-256 of the file encoded with sorted keys and no spaces).
///
/// ```dart
/// File('capabilities.schema.json').writeAsStringSync(
///   formatJsonSchema(capabilitiesJsonSchema()),
/// );
/// ```
Map<String, Object?> capabilitiesJsonSchema() => <String, Object?>{
  r'$schema': _dialect,
  'title': 'trama capabilities',
  'description':
      'What one version of an app opens: the protocol range, the expression '
      'grammar and the version of each component, action, function and '
      'service it registers.',
  'type': 'object',
  'required': const ['sdui', 'expr'],
  'properties': <String, Object?>{
    'sdui': const <String, Object?>{
      'description': '[min, max] of the protocol versions, or a single one.',
      'oneOf': <Object?>[
        <String, Object?>{'type': 'integer', 'minimum': 1},
        <String, Object?>{
          'type': 'array',
          'prefixItems': <Object?>[
            <String, Object?>{'type': 'integer', 'minimum': 1},
            <String, Object?>{'type': 'integer', 'minimum': 1},
          ],
          'items': false,
          'minItems': 2,
        },
      ],
    },
    'expr': const <String, Object?>{'type': 'integer', 'minimum': 1},
    'components': _versions,
    'actions': _versions,
    'functions': _versions,
    'services': _versions,
  },
};

/// Formats a JSON Schema as indented JSON with a trailing newline.
String formatJsonSchema(Map<String, Object?> schema) =>
    '${const JsonEncoder.withIndent('  ').convert(schema)}\n';
