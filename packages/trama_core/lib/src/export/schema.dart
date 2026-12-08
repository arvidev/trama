import 'dart:convert';

import '../domain/contract/catalog.dart';
import '../domain/contract/prop_type.dart';
import '../domain/contract/specs.dart';
import '../domain/protocol/protocol.dart';

const _schemaDialect = 'https://json-schema.org/draft/2020-12/schema';

const _colorPattern =
    r'^(#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})|@[a-z][a-zA-Z0-9_]*(\.[a-z][a-zA-Z0-9_]*)*)$';

/// Generates a JSON Schema (Draft 2020-12) for trama `"sdui": 1` documents
/// validated against [catalog].
///
/// Use it for editor autocompletion, CI validation of raw JSON documents, or
/// generating typed SDKs for server backends in other languages (Go, TypeScript,
/// Python, etc.).
///
/// ```dart
/// final schema = generateCatalogSchema(
///   TramaCatalog.merge([basicCatalog, myCatalog]),
///   title: 'Shop SDUI Document',
/// );
/// ```
Map<String, Object?> generateCatalogSchema(
  TramaCatalog catalog, {
  String? title,
  String? id,
}) {
  final componentNames = catalog.components.keys.toList()..sort();
  final actionNames = catalog.actions.keys.toList()..sort();
  final serviceNames = catalog.services.keys.toList()..sort();

  return <String, Object?>{
    r'$schema': _schemaDialect,
    if (id != null) r'$id': id,
    'title': title ?? 'trama SDUI document',
    'description':
        'JSON Schema for a trama Server-Driven UI document (protocol version '
        '${Protocol.maxVersion}).',
    'type': 'object',
    'required': const ['sdui', 'root'],
    'additionalProperties': false,
    'patternProperties': const <String, Object?>{r'^\$': <String, Object?>{}},
    'properties': <String, Object?>{
      'sdui': const <String, Object?>{'const': Protocol.maxVersion},
      'id': const <String, Object?>{
        'type': 'string',
        'pattern': r'^[a-z][a-z0-9_]*(\/[a-z0-9][a-z0-9_]*)+$',
      },
      'state': const <String, Object?>{'type': 'object'},
      'params': const <String, Object?>{
        'type': 'object',
        'additionalProperties': <String, Object?>{
          r'$ref': r'#/$defs/propDeclaration',
        },
      },
      'functions': const <String, Object?>{
        'type': 'object',
        'additionalProperties': <String, Object?>{'type': 'string'},
      },
      'actions': const <String, Object?>{
        'type': 'object',
        'additionalProperties': <String, Object?>{
          'type': 'array',
          'items': <String, Object?>{r'$ref': r'#/$defs/actionStep'},
        },
      },
      'templates': const <String, Object?>{
        'type': 'object',
        'additionalProperties': <String, Object?>{r'$ref': r'#/$defs/node'},
      },
      'canPop': const <String, Object?>{
        'oneOf': <Object?>[
          <String, Object?>{'type': 'boolean'},
          <String, Object?>{r'$ref': r'#/$defs/expr'},
        ],
      },
      'shared': const <String, Object?>{
        'type': 'array',
        'uniqueItems': true,
        'items': <String, Object?>{'type': 'string', 'minLength': 1},
      },
      'sensitive': const <String, Object?>{
        'type': 'array',
        'uniqueItems': true,
        'items': <String, Object?>{'type': 'string', 'minLength': 1},
      },
      'feeds': const <String, Object?>{
        'type': 'object',
        'additionalProperties': <String, Object?>{
          'type': 'object',
          'required': ['load', 'by'],
          'additionalProperties': false,
          'patternProperties': <String, Object?>{r'^\$': <String, Object?>{}},
          'properties': <String, Object?>{
            'load': <String, Object?>{'type': 'string', 'minLength': 1},
            'by': <String, Object?>{
              'enum': ['cursor', 'page', 'offset'],
            },
            'pageSize': <String, Object?>{'type': 'integer', 'minimum': 1},
            'key': <String, Object?>{'type': 'string'},
            'args': <String, Object?>{'type': 'object'},
            'firstPage': <String, Object?>{'type': 'integer', 'minimum': 0},
            'autoload': <String, Object?>{'type': 'boolean'},
          },
        },
      },
      'on': const <String, Object?>{
        'type': 'object',
        'additionalProperties': <String, Object?>{
          r'$ref': r'#/$defs/eventHandler',
        },
      },
      'root': const <String, Object?>{r'$ref': r'#/$defs/node'},
    },
    r'$defs': <String, Object?>{
      'expr': const <String, Object?>{
        'type': 'object',
        'required': [r'$'],
        'additionalProperties': false,
        'properties': <String, Object?>{
          r'$': <String, Object?>{'type': 'string'},
        },
      },
      'forLoop': const <String, Object?>{
        'oneOf': <Object?>[
          <String, Object?>{'type': 'string'},
          <String, Object?>{
            'type': 'object',
            'required': ['each'],
            'additionalProperties': false,
            'properties': <String, Object?>{
              'each': <String, Object?>{'type': 'string'},
              'as': <String, Object?>{'type': 'string'},
              'index': <String, Object?>{'type': 'string'},
              'key': <String, Object?>{'type': 'string'},
            },
          },
        ],
      },
      'propType': <String, Object?>{
        'oneOf': <Object?>[
          <String, Object?>{'enum': PropType.named.keys.toList()},
          <String, Object?>{
            'type': 'object',
            'required': ['oneOf'],
            'additionalProperties': false,
            'properties': <String, Object?>{
              'oneOf': <String, Object?>{'type': 'array', 'minItems': 1},
            },
          },
          <String, Object?>{
            'type': 'object',
            'required': ['states'],
            'additionalProperties': false,
            'properties': <String, Object?>{
              'states': <String, Object?>{r'$ref': r'#/$defs/propType'},
            },
          },
        ],
      },
      'propDeclaration': const <String, Object?>{
        'type': 'object',
        'required': ['type'],
        'additionalProperties': false,
        'properties': <String, Object?>{
          'type': <String, Object?>{r'$ref': r'#/$defs/propType'},
          'required': <String, Object?>{'type': 'boolean'},
          'sensitive': <String, Object?>{'type': 'boolean'},
        },
      },
      'eventHandler': const <String, Object?>{
        'oneOf': <Object?>[
          <String, Object?>{
            'type': 'array',
            'items': <String, Object?>{r'$ref': r'#/$defs/actionStep'},
          },
          <String, Object?>{
            'type': 'object',
            'required': ['do'],
            'additionalProperties': false,
            'properties': <String, Object?>{
              'do': <String, Object?>{
                'type': 'array',
                'items': <String, Object?>{r'$ref': r'#/$defs/actionStep'},
              },
              'policy': <String, Object?>{
                'enum': ['drop', 'restart', 'queue'],
              },
              'debounce': <String, Object?>{'type': 'integer', 'minimum': 0},
            },
          },
        ],
      },
      'actionStep': <String, Object?>{
        'oneOf': <Object?>[
          ..._builtinActionSchemas(),
          _methodStepSchema(),
          for (final name in actionNames)
            _actionSchema(catalog.actions[name]!, serviceNames),
        ],
      },
      'node': <String, Object?>{
        'oneOf': <Object?>[
          _templateNodeSchema(),
          for (final name in componentNames)
            _componentSchema(catalog.components[name]!),
        ],
      },
    },
  };
}

/// Formats [generateCatalogSchema] as indented JSON with a trailing newline.
String formatCatalogSchema(
  TramaCatalog catalog, {
  String? title,
  String? id,
}) =>
    '${const JsonEncoder.withIndent('  ').convert(generateCatalogSchema(catalog, title: title, id: id))}\n';

Map<String, Object?> _commonNodeProperties() => <String, Object?>{
  'id': const <String, Object?>{
    'type': 'string',
    'minLength': 1,
    'pattern': r'^[^@]',
  },
  'if': const <String, Object?>{'type': 'string'},
  'for': const <String, Object?>{r'$ref': r'#/$defs/forLoop'},
  'fallback': const <String, Object?>{r'$ref': r'#/$defs/node'},
};

Map<String, Object?> _templateNodeSchema() => <String, Object?>{
  'type': 'object',
  'required': const ['use'],
  'additionalProperties': false,
  'patternProperties': const <String, Object?>{r'^\$': <String, Object?>{}},
  'properties': <String, Object?>{
    'use': const <String, Object?>{'type': 'string'},
    'with': const <String, Object?>{'type': 'object'},
    ..._commonNodeProperties(),
  },
};

Map<String, Object?> _methodStepSchema() => <String, Object?>{
  'type': 'object',
  'required': const ['do', 'target'],
  'properties': <String, Object?>{
    'do': const <String, Object?>{'type': 'string'},
    'target': const <String, Object?>{'type': 'string', 'minLength': 1},
    ..._commonStepProperties(withAs: true),
  },
};

Map<String, Object?> _componentSchema(ComponentSpec spec) {
  final all = <String, Prop>{
    for (final props in spec.variants.values) ...props,
    ...spec.props,
  };
  final propNames = all.keys.toList()..sort();
  final requiredProps = <String>[
    'type',
    if (spec.variants.isEmpty)
      for (final name in propNames)
        if (spec.props[name]?.required ?? false) name,
  ];
  final properties = <String, Object?>{
    'type': <String, Object?>{'const': spec.name},
    ..._commonNodeProperties(),
    if (spec.variants.isNotEmpty)
      'variant': <String, Object?>{
        'enum': spec.variants.keys.toList()..sort(),
      },
    for (final name in propNames) name: _valueSchema(all[name]!.type),
  };

  if (spec.events.isNotEmpty) {
    final events = spec.events.toList()..sort();
    properties['on'] = <String, Object?>{
      'type': 'object',
      'additionalProperties': false,
      'properties': <String, Object?>{
        for (final event in events)
          event: const <String, Object?>{r'$ref': r'#/$defs/eventHandler'},
      },
    };
  }

  if (spec.slots.isNotEmpty || spec.listSlots.isNotEmpty) {
    final slots = spec.slots.toList()..sort();
    final lists = spec.listSlots.toList()..sort();
    properties['slots'] = <String, Object?>{
      'type': 'object',
      'additionalProperties': false,
      'properties': <String, Object?>{
        for (final slot in slots)
          slot: const <String, Object?>{r'$ref': r'#/$defs/node'},
        for (final slot in lists)
          slot: const <String, Object?>{
            'type': 'array',
            'items': <String, Object?>{r'$ref': r'#/$defs/node'},
          },
      },
    };
  }

  switch (spec.children) {
    case ChildPolicy.none:
      break;
    case ChildPolicy.one:
      properties['children'] = const <String, Object?>{
        'type': 'array',
        'maxItems': 1,
        'items': <String, Object?>{r'$ref': r'#/$defs/node'},
      };
    case ChildPolicy.many:
      properties['children'] = const <String, Object?>{
        'type': 'array',
        'items': <String, Object?>{r'$ref': r'#/$defs/node'},
      };
  }

  if (spec.bind != null) {
    properties['bind'] = const <String, Object?>{'type': 'string'};
  }

  return <String, Object?>{
    'type': 'object',
    'required': requiredProps,
    'additionalProperties': false,
    'patternProperties': const <String, Object?>{r'^\$': <String, Object?>{}},
    'properties': properties,
  };
}

Map<String, Object?> _commonStepProperties({bool withAs = false}) =>
    <String, Object?>{
      if (withAs) 'as': const <String, Object?>{'type': 'string'},
      'onError': const <String, Object?>{
        'type': 'array',
        'items': <String, Object?>{r'$ref': r'#/$defs/actionStep'},
      },
      'finally': const <String, Object?>{
        'type': 'array',
        'items': <String, Object?>{r'$ref': r'#/$defs/actionStep'},
      },
    };

List<Map<String, Object?>> _builtinActionSchemas() => [
  <String, Object?>{
    'type': 'object',
    'required': const ['do', 'path'],
    'additionalProperties': false,
    'properties': <String, Object?>{
      'do': const <String, Object?>{'const': 'set'},
      'path': const <String, Object?>{'type': 'string'},
      'value': const <String, Object?>{},
      ..._commonStepProperties(),
    },
  },
  <String, Object?>{
    'type': 'object',
    'required': const ['do', 'when', 'then'],
    'additionalProperties': false,
    'properties': <String, Object?>{
      'do': const <String, Object?>{'const': 'if'},
      'when': const <String, Object?>{},
      'then': const <String, Object?>{
        'type': 'array',
        'items': <String, Object?>{r'$ref': r'#/$defs/actionStep'},
      },
      'else': const <String, Object?>{
        'type': 'array',
        'items': <String, Object?>{r'$ref': r'#/$defs/actionStep'},
      },
      ..._commonStepProperties(),
    },
  },
  <String, Object?>{
    'type': 'object',
    'required': const ['do', 'name'],
    'additionalProperties': false,
    'properties': <String, Object?>{
      'do': const <String, Object?>{'const': 'run'},
      'name': const <String, Object?>{'type': 'string'},
      'args': const <String, Object?>{'type': 'object'},
      ..._commonStepProperties(withAs: true),
    },
  },
  <String, Object?>{
    'type': 'object',
    'required': const ['do'],
    'additionalProperties': false,
    'properties': <String, Object?>{
      'do': const <String, Object?>{'const': 'return'},
      'value': const <String, Object?>{},
      ..._commonStepProperties(),
    },
  },
  <String, Object?>{
    'type': 'object',
    'required': const ['do', 'name'],
    'additionalProperties': false,
    'properties': <String, Object?>{
      'do': const <String, Object?>{'const': 'emit'},
      'name': const <String, Object?>{'type': 'string'},
      'data': const <String, Object?>{},
      'sensitive': const <String, Object?>{'type': 'boolean'},
      ..._commonStepProperties(),
    },
  },
  <String, Object?>{
    'type': 'object',
    'required': const ['do', 'branches'],
    'additionalProperties': false,
    'properties': <String, Object?>{
      'do': const <String, Object?>{'const': 'parallel'},
      'branches': const <String, Object?>{
        'type': 'array',
        'items': <String, Object?>{
          'type': 'array',
          'items': <String, Object?>{r'$ref': r'#/$defs/actionStep'},
        },
      },
      ..._commonStepProperties(),
    },
  },
  <String, Object?>{
    'type': 'object',
    'required': const ['do', 'steps'],
    'additionalProperties': false,
    'properties': <String, Object?>{
      'do': const <String, Object?>{'const': 'unawaited'},
      'steps': const <String, Object?>{
        'type': 'array',
        'items': <String, Object?>{r'$ref': r'#/$defs/actionStep'},
      },
      ..._commonStepProperties(),
    },
  },
];

Map<String, Object?> _actionSchema(ActionSpec spec, List<String> services) {
  final argNames = spec.args.keys.toList()..sort();
  final required = <String>[
    'do',
    for (final name in argNames)
      if (spec.args[name]!.required) name,
  ];
  final properties = <String, Object?>{
    'do': <String, Object?>{'const': spec.name},
    for (final name in argNames)
      name: spec.name == 'fetch' && name == 'service' && services.isNotEmpty
          ? <String, Object?>{
              'oneOf': <Object?>[
                <String, Object?>{'enum': services},
                const <String, Object?>{r'$ref': r'#/$defs/expr'},
              ],
            }
          : _valueSchema(spec.args[name]!.type),
    ..._commonStepProperties(withAs: true),
  };
  return <String, Object?>{
    'type': 'object',
    'required': required,
    'additionalProperties': false,
    'properties': properties,
  };
}

Map<String, Object?> _valueSchema(PropType type) {
  if (type is AnyType) return const <String, Object?>{};
  return <String, Object?>{
    'oneOf': <Object?>[
      _literalSchema(type),
      const <String, Object?>{'type': 'null'},
      const <String, Object?>{r'$ref': r'#/$defs/expr'},
    ],
  };
}

Map<String, Object?> _literalSchema(PropType type) {
  return switch (type) {
    StringType() => const <String, Object?>{'type': 'string'},
    NumberType() => const <String, Object?>{'type': 'number'},
    IntegerType() => const <String, Object?>{'type': 'integer'},
    BooleanType() => const <String, Object?>{'type': 'boolean'},
    ColorType() => const <String, Object?>{
      'type': 'string',
      'pattern': _colorPattern,
    },
    InsetsType() => const <String, Object?>{
      'oneOf': <Object?>[
        <String, Object?>{'type': 'number'},
        <String, Object?>{
          'type': 'array',
          'minItems': 2,
          'maxItems': 2,
          'items': <String, Object?>{'type': 'number'},
        },
        <String, Object?>{
          'type': 'array',
          'minItems': 4,
          'maxItems': 4,
          'items': <String, Object?>{'type': 'number'},
        },
      ],
    },
    ListType() => const <String, Object?>{'type': 'array'},
    MapType() => const <String, Object?>{'type': 'object'},
    OneOfType(:final values) => <String, Object?>{'enum': values},
    AnyType() => const <String, Object?>{},
    ValueType(:final jsonTypes) => <String, Object?>{
      'type': jsonTypes.length == 1 ? jsonTypes.single : jsonTypes,
    },
    StatesType(:final value) => <String, Object?>{
      'oneOf': <Object?>[
        _literalSchema(value),
        <String, Object?>{
          'type': 'object',
          'propertyNames': <String, Object?>{'enum': StatesType.states},
        },
      ],
    },
    NodeType() => const <String, Object?>{r'$ref': r'#/$defs/node'},
  };
}
