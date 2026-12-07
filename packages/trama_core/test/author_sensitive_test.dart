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

const _r = TramaRedactor.marker;

const _senhaCampo = ComponentSpec(
  'app.senha',
  bind: PropType.string,
  events: {'change', 'tap'},
  sensitive: true,
);

const _campo = ComponentSpec(
  'app.campo',
  bind: PropType.string,
  events: {'change'},
);

const _lista = ComponentSpec('app.lista', children: ChildPolicy.many);

final senha = state('senha', '', sensitive: true);
final digitada = state('digitada', '');
final rascunho = state('rascunho', '');
final sujo = state('sujo', false);
final nome = state('nome', '');
final contas = state<List<Map<String, Object?>>>('contas', [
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
}) => Screen(
  id: 'teste/sensivel',
  params: [pin, id],
  state: state,
  build: build,
).toJson();

List<Object?> _steps(Map<String, Object?> node, String event) {
  final handler = (node['on']! as Map<String, Object?>)[event];
  return handler is List ? handler : [handler];
}

void main() {
  test('state e param com sensitive vão para o documento', () {
    final json = _screen(
      () => Text(senha + nome),
      state: [senha, nome],
    );
    expect(json['sensitive'], ['senha']);
    expect(json['params'], {
      'pin': {'required': true, 'sensitive': true, 'type': 'string'},
      'id': {'required': true, 'type': 'string'},
    });
  });

  test('sem nada sensível, o documento não tem a chave', () {
    final json = _screen(() => Text(nome), state: [nome]);
    expect(json.containsKey('sensitive'), isFalse);
  });

  test('componente sensitive marca o bind, o set de event e o emit', () {
    final json = _screen(
      () => Node(
        _lista,
        children: [
          Node(
            _senhaCampo,
            bind: digitada,
            on: {
              'change': Do.all([
                Do.set(rascunho, event),
                Do.set(sujo, true),
                Do.emit('digitou', {'texto': event}),
                Do.emit('mudou'),
              ]),
              'tap': Do.emit('tocou', nome),
            },
          ),
          Node(
            _campo,
            bind: nome,
            on: {'change': Do.emit('nome', event)},
          ),
          ForEach<Map<String, Object?>>(
            contas,
            (conta) => Node(_senhaCampo, bind: conta.field<String>('pin')),
            key: (conta) => conta.field<String>('pin'),
          ),
        ],
      ),
    );
    expect(json['sensitive'], ['digitada', 'rascunho', 'contas']);
    final root = json['root']! as Map<String, Object?>;
    final children = root['children']! as List<Object?>;
    final campo = children[0]! as Map<String, Object?>;
    final steps = _steps(campo, 'change');
    final emits = [
      for (final step in steps.cast<Map<String, Object?>>())
        if (step['do'] == 'emit') step,
    ];
    expect([for (final e in emits) e['sensitive']], [true, null]);
    expect(
      (_steps(campo, 'tap').single! as Map<String, Object?>)['sensitive'],
      isNull,
    );
    final comum = children[1]! as Map<String, Object?>;
    expect(
      (_steps(comum, 'change').single! as Map<String, Object?>)['sensitive'],
      isNull,
    );
  });

  test('Emit.sensitive e Do.emitSensitive', () {
    final json = _screen(
      () => Node(
        _campo,
        bind: nome,
        on: {
          'change': Do.all([
            Emit.sensitive('a', nome),
            Do.emitSensitive('b', nome),
            Emit('c', 1),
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

  test('as marcas exportadas valem na sessão', () async {
    final json = _screen(
      () => Node(
        _senhaCampo,
        bind: digitada,
        on: {
          'change': Do.all([
            Do.set(rascunho, event),
            Do.emit('digitou', event),
          ]),
        },
      ),
      state: [senha],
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
      ..write('senha', 'x')
      ..write('digitada', 'y');
    final node = document.root;
    await session.handle(
      node.on['change']!,
      TramaSession.rootScope.child({'event': 'abc'}),
    );
    final changes = recorder.events.whereType<StateChanged>().toList();
    expect(
      [for (final c in changes) '${c.path}=${c.value}'],
      [
        'senha=$_r',
        'digitada=$_r',
        'rascunho=$_r',
      ],
    );
    final emitted = recorder.events.whereType<EventEmitted>().single;
    expect(emitted.data, _r);
    expect(session.read('rascunho'), 'abc');
    expect(session.redactedParams, {'pin': _r, 'id': 'a'});
  });

  test('o --schema aceita as marcas', () {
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
