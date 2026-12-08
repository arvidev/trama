import 'package:test/test.dart';
import 'package:trama/export.dart' show generateCatalogSchema;
import 'package:trama/trama.dart' show basicCatalog;
import 'package:trama/widgets.dart';
import 'package:trama_core/renderer.dart'
    show
        EventEmitted,
        StateChanged,
        TramaDocument,
        TramaObservation,
        TramaObserver,
        TramaRedactor,
        TramaRegistry,
        TramaSession;

import 'support/inline_screen.dart';
import 'support/spec_node.dart';

const _r = TramaRedactor.marker;

const _passwordField = ComponentSpec(
  'app.password',
  bind: PropType.string,
  events: {'change', 'tap'},
  sensitive: true,
);

const _field = ComponentSpec(
  'app.field',
  bind: PropType.string,
  events: {'change'},
);

const _list = ComponentSpec('app.list', children: ChildPolicy.many);

final password = state('password', '', sensitive: true);
final typed = state('typed', '');
final draft = state('draft', '');
final dirty = state('dirty', false);
final name = state('name', '');
final accounts = state<List<Map<String, Object?>>>('accounts', [
  {'pin': ''},
]);
final pin = param<String>('pin', sensitive: true);
final id = param<String>('id');

final class _Recorder implements TramaObserver {
  final List<TramaObservation> events = [];

  @override
  void observe(TramaObservation event) => events.add(event);
}

Map<String, Object?> _screen(
  Widget Function() build, {
  List<StateRef> state = const [],
}) => InlineScreen(
  id: 'test/sensitive',
  params: [pin, id],
  state: state,
  build: build,
).toJson();

List<Object?> _steps(Map<String, Object?> node, String event) {
  final handler = (node['on']! as Map<String, Object?>)[event];
  return handler is List ? handler : [handler];
}

void main() {
  test('state and param with sensitive go into the document', () {
    final json = _screen(
      () => Text((password + name).asText),
      state: [password, name],
    );
    expect(json['sensitive'], ['password']);
    expect(json['params'], {
      'pin': {'required': true, 'sensitive': true, 'type': 'string'},
      'id': {'required': true, 'type': 'string'},
    });
  });

  test('with nothing sensitive, the document has no key', () {
    final json = _screen(() => Text(name.asText), state: [name]);
    expect(json.containsKey('sensitive'), isFalse);
  });

  test(
    'a sensitive component marks the bind, the set of event and the emit',
    () {
      final json = _screen(
        () => SpecNode(
          _list,
          children: [
            SpecNode(
              _passwordField,
              bind: typed,
              on: {
                'change': Do.all([
                  Do.set(draft, event),
                  Do.set(dirty, const .literal(true)),
                  Do.emit('typed', .literal({'text': event})),
                  Do.emit('changed'),
                ]),
                'tap': Do.emit('tapped', name),
              },
            ),
            SpecNode(
              _field,
              bind: name,
              on: {'change': Do.emit('name', event)},
            ),
            ForEach<Map<String, Object?>>(
              accounts,
              (account) =>
                  SpecNode(_passwordField, bind: account.field<String>('pin')),
              key: (account) => account.field<String>('pin'),
            ),
          ],
        ),
      );
      expect(json['sensitive'], ['typed', 'draft', 'accounts']);
      final root = json['root']! as Map<String, Object?>;
      final children = root['children']! as List<Object?>;
      final fieldNode = children[0]! as Map<String, Object?>;
      final steps = _steps(fieldNode, 'change');
      final emits = [
        for (final step in steps.cast<Map<String, Object?>>())
          if (step['do'] == 'emit') step,
      ];
      expect([for (final e in emits) e['sensitive']], [true, null]);
      expect(
        (_steps(fieldNode, 'tap').single! as Map<String, Object?>)['sensitive'],
        isNull,
      );
      final plain = children[1]! as Map<String, Object?>;
      expect(
        (_steps(plain, 'change').single! as Map<String, Object?>)['sensitive'],
        isNull,
      );
    },
  );

  test('Emit.sensitive and Do.emitSensitive', () {
    final json = _screen(
      () => SpecNode(
        _field,
        bind: name,
        on: {
          'change': Do.all([
            Emit.sensitive('a', name),
            Do.emitSensitive('b', name),
            Emit('c', const .literal(1)),
          ]),
        },
      ),
    );
    final steps = _steps(json['root']! as Map<String, Object?>, 'change');
    expect(
      [
        for (final step in steps.cast<Map<String, Object?>>())
          step['sensitive'],
      ],
      [true, true, null],
    );
  });

  test('the exported marks hold in the session', () async {
    final json = _screen(
      () => SpecNode(
        _passwordField,
        bind: typed,
        on: {
          'change': Do.all([
            Do.set(draft, event),
            Do.emit('typed', event),
          ]),
        },
      ),
      state: [password],
    );
    final document = TramaDocument.parse(json);
    final recorder = _Recorder();
    final snapshot = (TramaRegistry<void>()..observer(recorder)).freeze();
    final session = TramaSession(
      document: document,
      params: {'pin': '1234', 'id': 'a'},
      extensions: snapshot.extensions,
    );
    session
      ..write('password', 'x')
      ..write('typed', 'y');
    final node = document.root;
    await session.handle(
      node.on['change']!,
      TramaSession.rootScope.child({'event': 'abc'}),
    );
    final changes = recorder.events.whereType<StateChanged>().toList();
    expect(
      [for (final c in changes) '${c.path}=${c.value}'],
      [
        'password=$_r',
        'typed=$_r',
        'draft=$_r',
      ],
    );
    final emitted = recorder.events.whereType<EventEmitted>().single;
    expect(emitted.data, _r);
    expect(session.read('draft'), 'abc');
    expect(session.redactedParams, {'pin': _r, 'id': 'a'});
  });

  test('--schema accepts the marks', () {
    final schema = generateCatalogSchema(basicCatalog);
    final properties = schema['properties']! as Map<String, Object?>;
    expect(properties['sensitive'], {
      'type': 'array',
      'uniqueItems': true,
      'items': {'type': 'string', 'minLength': 1},
    });
    final defs = schema[r'$defs']! as Map<String, Object?>;
    final prop = defs['propDeclaration']! as Map<String, Object?>;
    expect(
      (prop['properties']! as Map<String, Object?>)['sensitive'],
      {'type': 'boolean'},
    );
    expect(schema.toString(), contains('do: {const: emit}'));
    final steps = defs['actionStep'].toString();
    expect(
      RegExp(
        r'\{const: emit\}, name: \{type: string\}, data: \{\}, '
        r'sensitive: \{type: boolean\}',
      ).hasMatch(steps),
      isTrue,
    );
  });
}
