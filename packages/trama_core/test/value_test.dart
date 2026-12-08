// The typed props: each form of Value, the texts and the configuration
// write the same JSON the untyped props wrote (`old` below is written as
// the old `w.value(name, Object?)` wrote it: the JSON of the raw value).

import 'package:test/test.dart';
import 'package:trama/widgets.dart' show Column;
import 'package:trama_core/renderer.dart' as rt;
import 'package:trama_core/widgets.dart';

import 'support/inline_screen.dart';

/// A component with a prop of each kind, written twice: typed and as the
/// untyped props wrote it.
final class _Probe extends TramaWidget {
  const _Probe({this.value, this.text, this.config, this.old});

  factory _Probe.fromJson(NodeReader r) => _Probe(
    value: r.value<Object?>('value', PropType.any),
    text: r.text('text'),
    config: r.config.integer('config'),
  );

  final Value<Object?>? value;
  final String? text;
  final int? config;
  final Object? old;

  @override
  String get type => 'test.probe';

  @override
  void encode(NodeWriter w) => w
    ..value('value', value)
    ..text('text', text)
    ..config('config', config)
    ..value('old', _untyped(old));
}

/// [value] written as the untyped props wrote it: a literal holding the
/// raw value has the same JSON.
Value<Object?>? _untyped(Object? value) => switch (value) {
  null => null,
  final Value<Object?> typed => typed,
  final raw => Value.literal(raw),
};

final _count = state('count', 0);
final _status = state('status', 'idle');
final _name = state('name', 'Ana');
final _spacing = state<Object?>('spacing', 8);

Map<String, Object?> _root(Widget Function() build) =>
    InlineScreen(id: 'test/value', build: build).toJson()['root']!
        as Map<String, Object?>;

/// The JSON of [value] written as a variable prop, and of [old] written
/// as the untyped prop wrote it.
(Object?, Object?) _both(Value<Object?> value, Object old) {
  final root = _root(() => _Probe(value: value, old: old));
  return (root['value'], root['old']);
}

Matcher _authorError(String fragment) => throwsA(
  isA<AuthorException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

void main() {
  group('Value.literal', () {
    test('writes the constant as the untyped prop did', () {
      for (final (value, old) in <(Value<Object?>, Object)>[
        (const Value<Object?>.literal(true), true),
        (const Value<Object?>.literal(3), 3),
        (const Value<Object?>.literal(2.5), 2.5),
        (const Value<Object?>.literal('Hi'), 'Hi'),
        (const Value<Object?>.literal(['a', 1]), ['a', 1]),
        (const Value<Object?>.literal({'q': 'a'}), {'q': 'a'}),
        (
          const Value<Object?>.literal(Duration(seconds: 2)),
          const Duration(seconds: 2),
        ),
      ]) {
        final (typed, untyped) = _both(value, old);
        expect(typed, untyped, reason: '$value');
      }
    });

    test('a map with expressions inside writes them as before', () {
      final (typed, untyped) = _both(
        Value.literal({'n': _count, 'fixed': 1}),
        {'n': _count, 'fixed': 1},
      );
      expect(typed, untyped);
      expect(typed, {
        'n': {r'$': 'count'},
        'fixed': 1,
      });
    });

    test('value gives the constant back', () {
      expect(const Value<int>.literal(3).value, 3);
      expect(const Value<String?>.literal(null).value, isNull);
      expect(() => Value<String>.literal('Hi $_name').value, throwsStateError);
    });
  });

  group('Value.when', () {
    test('is the conditional expression, as when() wrote it', () {
      final (typed, untyped) = _both(
        Value<String>.when(
          _count > const .literal(3),
          then: const .literal('many'),
          orElse: const .literal('few'),
        ),
        when(
          _count > const .literal(3),
          const .literal('many'),
          const .literal('few'),
        ),
      );
      expect(typed, untyped);
      expect(typed, {r'$': "count > 3 ? 'many' : 'few'"});
    });

    test('takes expressions and value classes in the branches', () {
      final (typed, untyped) = _both(
        Value<Color>.when(
          _status.eq(const .literal('error')),
          then: const Color(0xFFC62828),
          orElse: const Color.token('primary'),
        ),
        when(
          _status.eq(const .literal('error')),
          const .literal('#C62828'),
          const .literal('@primary'),
        ),
      );
      expect(typed, untyped);
      final (fromState, old) = _both(
        Value<int>.when(
          _count > const .literal(0),
          then: _count,
          orElse: const .literal(0),
        ),
        when(_count > const .literal(0), _count, const .literal(0)),
      );
      expect(fromState, old);
      expect(fromState, {r'$': 'count > 0 ? count : 0'});
    });
  });

  group('Value.match', () {
    test('is a chain of conditionals, as nested when() wrote it', () {
      final (typed, untyped) = _both(
        Value.match<String, int>(_status, {
          'idle': const .literal(0),
          'busy': const .literal(1),
        }, orElse: const .literal(2)),
        when(
          _status.eq(const .literal('idle')),
          const .literal(0),
          when(
            _status.eq(const .literal('busy')),
            const .literal(1),
            const .literal(2),
          ),
        ),
      );
      expect(typed, untyped);
      expect(typed, {
        r'$': "status == 'idle' ? 0 : status == 'busy' ? 1 : 2",
      });
    });

    test('without orElse ends in null', () {
      final (typed, untyped) = _both(
        Value.match<String, String>(_status, {'idle': _name}),
        when(_status.eq(const .literal('idle')), _name, const .literal(null)),
      );
      expect(typed, untyped);
      expect(typed, {r'$': "status == 'idle' ? name : null"});
    });

    test('works as a dot shorthand in a typed prop', () {
      Value<Color> pick() => .match(_status, {
        'error': const Color(0xFFC62828),
      }, orElse: const Color.token('primary'));
      final (typed, untyped) = _both(
        pick(),
        when(
          _status.eq(const .literal('error')),
          const .literal('#C62828'),
          const .literal('@primary'),
        ),
      );
      expect(typed, untyped);
    });
  });

  group('Expr is a Value', () {
    test('a state passes as it is', () {
      final Value<int> value = _count;
      final (typed, untyped) = _both(value, _count);
      expect(typed, untyped);
      expect(typed, {r'$': 'count'});
    });

    test('an expression passes as it is', () {
      final (typed, untyped) = _both(
        _count + const .literal(1),
        _count + const .literal(1),
      );
      expect(typed, untyped);
      expect(typed, {r'$': 'count + 1'});
    });

    test('value throws for an expression of the DSL', () {
      expect(() => _count.value, throwsStateError);
    });
  });

  group('value classes of the DSL', () {
    test('are their own Value, written as before', () {
      for (final (value, old) in <(Value<Object?>, Object)>[
        (const Color(0xFF2E7D32), '#2E7D32'),
        (const EdgeInsets.all(8), 8),
        (const EdgeInsets.symmetric(horizontal: 16, vertical: 8), [16, 8]),
        (Alignment.center, 'center'),
        (const BorderRadius.circular(12), 12),
        (const TextStyle(fontSize: 14), {'fontSize': 14}),
      ]) {
        final (typed, untyped) = _both(value, old);
        expect(typed, untyped, reason: '$old');
      }
    });

    test('.of binds them to the state as the expression itself', () {
      for (final (value, old) in <(Value<Object?>, Object)>[
        (Color.of(env['brand'].cast()), env['brand']),
        (EdgeInsets.of(_spacing.cast()), _spacing),
        (Alignment.of(env['align'].cast()), env['align']),
        (BorderRadius.of(env['radius'].cast()), env['radius']),
        (TextStyle.of(env['title'].cast()), env['title']),
      ]) {
        final (typed, untyped) = _both(value, old);
        expect(typed, untyped);
        expect(typed, isA<Map<String, Object?>>());
        expect((typed! as Map)[r'$'], isA<String>());
      }
    });

    test('value gives a constant class back', () {
      const color = Color(0xFF2E7D32);
      expect(color.value, same(color));
      expect(() => Color.of(env['brand'].cast()).value, throwsStateError);
    });
  });

  group('texts', () {
    test('a constant and an interpolation write as before', () {
      final root = _root(
        () => Column(
          children: [
            const _Probe(text: 'Hi', old: 'Hi'),
            _Probe(text: 'Hi $_name', old: 'Hi $_name'),
          ],
        ),
      );
      final children = (root['children']! as List).cast<Map<String, Object?>>();
      for (final child in children) {
        expect(child['text'], child['old']);
      }
      expect(children[1]['text'], {r'$': r"'Hi ${name}'"});
    });

    test('asText writes the expression itself, as Text(expr) did', () {
      final root = _root(() => _Probe(text: _name.asText, old: _name));
      expect(root['text'], root['old']);
      expect(root['text'], {r'$': 'name'});
    });

    test('asText inside a longer text is an interpolation', () {
      final root = _root(
        () => _Probe(text: 'Hi ${_name.asText}', old: 'Hi $_name'),
      );
      expect(root['text'], root['old']);
      expect(root['text'], {r'$': r"'Hi ${name}'"});
    });

    test('a Visibility keeps or drops the child with a literal', () {
      final kept = _root(
        () => const Column(
          children: [
            Visibility(
              visible: .literal(true),
              child: _Probe(text: 'kept'),
            ),
            Visibility(
              visible: .literal(false),
              child: _Probe(text: 'dropped'),
            ),
          ],
        ),
      );
      expect(kept['children'], [
        {'type': 'test.probe', 'text': 'kept'},
      ]);
    });
  });

  group('configuration', () {
    test('writes the constant', () {
      expect(_root(() => const _Probe(config: 3))['config'], 3);
    });

    test('an expression in it is an AuthorException', () {
      expect(
        () => InlineScreen(
          id: 'test/value',
          build: () => const _ConfigText(),
        ).toJson(),
        _authorError('is configuration and takes a constant'),
      );
    });
  });

  group('decode', () {
    rt.TramaNode node(Map<String, Object?> json) =>
        rt.DocumentCodec.node(json, 'root');

    test('a constant text and configuration come back as they are', () {
      final probe = rt.decodeNode(
        _Probe.fromJson,
        node({
          'type': 'test.probe',
          'value': 1,
          'text': 'Hi',
          'config': 3,
        }),
      );
      expect(probe.text, 'Hi');
      expect(probe.config, 3);
      expect(probe.value!.value, 1);
    });

    test('a text with an expression comes back as a decoded marker', () {
      final probe = rt.decodeNode(
        _Probe.fromJson,
        node({
          'type': 'test.probe',
          'text': {r'$': "'Hi ' + name"},
        }),
      );
      final prop = rt.compiledPropOf(probe.text);
      expect(prop, isNotNull);
      expect(prop!.type, PropType.string);
      expect(prop.value, isNot(isA<rt.TramaConstant>()));
    });

    test('configuration with an expression reads as null', () {
      final probe = rt.decodeNode(
        _Probe.fromJson,
        node({
          'type': 'test.probe',
          'config': {r'$': 'n'},
        }),
      );
      expect(probe.config, isNull);
    });

    test('the contract has the same types', () {
      final spec = specOf(_Probe.fromJson);
      expect(spec.props['value']!.type, PropType.any);
      expect(spec.props['text']!.type, PropType.string);
      expect(spec.props['config']!.type, PropType.integer);
    });
  });
}

/// Writes a text with an expression into a configuration prop.
final class _ConfigText extends TramaWidget {
  const _ConfigText();

  @override
  String get type => 'test.configText';

  @override
  void encode(NodeWriter w) => w.config('locale', 'pt-$_name');
}
