import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama_core/export.dart' show sha256;
import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';

import 'support/core_functions.dart';

const _r = TramaRedactor.marker;

const _jwt = 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.c2lnbmF0dXJh';
const _jwe = 'eyJhbGciOiJkaXIiLCJlbmMiOiJBMjU2R0NNIn0..aXZpdg.Y2lmcmE.dGFn';

final class _Recorder implements TramaObserver {
  final List<TramaObservation> events = [];

  @override
  void observe(TramaObservation event) => events.add(event);

  List<T> of<T extends TramaObservation>() => events.whereType<T>().toList();
}

final class _Opaque {
  @override
  String toString() => 'falhou com Bearer abc.def.ghi';
}

final class _Broken {
  @override
  String toString() => throw StateError('toString quebrado');
}

final class _Source implements TramaSource {
  _Source(this.error);

  final Object error;

  @override
  Future<SourceResponse> read(SourceRequest request) => Future.error(error);
}

/// Opens [json] with a registry prepared by [setup] and one recorder.
({
  TramaSession session,
  _Recorder recorder,
  List<TramaError> errors,
  List<TramaEvent> events,
})
_open(
  Map<String, Object?> json, {
  void Function(TramaRegistry<void> registry)? setup,
  Map<String, Object?> params = const {},
  Map<String, Object?> env = const {},
}) {
  final recorder = _Recorder();
  final registry = TramaRegistry<void>()..observer(recorder);
  setup?.call(registry);
  final snapshot = registry.freeze();
  final errors = <TramaError>[];
  final events = <TramaEvent>[];
  final session = TramaSession(
    document: TramaDocument.parse(<String, Object?>{
      'sdui': 1,
      'id': 'ns/segredos',
      'root': <String, Object?>{'type': 'box'},
      ...json,
    }),
    params: params,
    env: env,
    functions: coreFunctionMap,
    actions: snapshot.actions,
    extensions: snapshot.extensions,
    onError: errors.add,
    onEvent: events.add,
  );
  return (session: session, recorder: recorder, errors: errors, events: events);
}

ActionDefinition _action(String name, ActionHandler handler) =>
    ActionDefinition(ActionSpec(name), handler);

void main() {
  group('RedactKey', () {
    test('igual, ignorando caixa por padrão', () {
      const key = RedactKey('cpf');
      expect(key.matches('cpf'), isTrue);
      expect(key.matches('CPF'), isTrue);
      expect(key.matches('userCpf'), isFalse);
      expect(const RedactKey('Cpf', ignoreCase: false).matches('cpf'), isFalse);
      expect(const RedactKey('Cpf', ignoreCase: false).matches('Cpf'), isTrue);
    });

    test('contains, startsWith e endsWith', () {
      expect(const RedactKey.contains('email').matches('userEmail'), isTrue);
      expect(const RedactKey.contains('email').matches('emails'), isTrue);
      expect(const RedactKey.contains('email').matches('mail'), isFalse);
      expect(
        const RedactKey.contains('Email', ignoreCase: false).matches('email'),
        isFalse,
      );
      expect(const RedactKey.startsWith('card').matches('cardNumber'), isTrue);
      expect(const RedactKey.startsWith('card').matches('myCard'), isFalse);
      expect(const RedactKey.endsWith('token').matches('accessToken'), isTrue);
      expect(const RedactKey.endsWith('token').matches('tokenType'), isFalse);
      expect(
        const RedactKey.endsWith('Token', ignoreCase: false).matches('token'),
        isFalse,
      );
    });

    test('regex acha em qualquer ponto; inválida escolhe toda chave', () {
      const key = RedactKey.regex(r'^(cpf|cnpj)$');
      expect(key.matches('CNPJ'), isTrue);
      expect(key.matches('cpfs'), isFalse);
      expect(
        const RedactKey.regex('^cpf', ignoreCase: false).matches('CPF'),
        isFalse,
      );
      expect(const RedactKey.regex('(').matches('qualquer'), isTrue);
    });

    test('where; um teste que lança escolhe a chave', () {
      final key = RedactKey.where((key) => key.length == 11);
      expect(key.matches('abcdefghijk'), isTrue);
      expect(key.matches('abc'), isFalse);
      expect(
        RedactKey.where((_) => throw StateError('x')).matches('a'),
        isTrue,
      );
    });

    test('word acha a palavra inteira em qualquer estilo de nome', () {
      final pin = RedactKey.word('pin');
      for (final key in [
        'pin',
        'PIN',
        'pins',
        'pinCode',
        'pin_code',
        'pin-code',
        'userPin',
        'UserPin',
        'user_pin',
        'USER_PIN',
        'userPIN',
        'pin2',
      ]) {
        expect(pin.matches(key), isTrue, reason: key);
      }
      final card = RedactKey.word('card number');
      for (final key in [
        'cardNumber',
        'CardNumber',
        'card_number',
        'card-number',
        'CARD_NUMBER',
        'cardnumber',
        'cardNumbers',
      ]) {
        expect(card.matches(key), isTrue, reason: key);
      }
      expect(card.matches('discardNumber'), isFalse);
      expect(card.matches('cardHolder'), isFalse);
    });

    test('igualdade e toString', () {
      expect(const RedactKey('a'), const RedactKey('a'));
      expect(const RedactKey('a'), isNot(const RedactKey.contains('a')));
      expect(
        const RedactKey('a').hashCode,
        const RedactKey('a').hashCode,
      );
      expect(
        const RedactKey.endsWith('x', ignoreCase: false).toString(),
        'RedactKey.endsWith("x", ignoreCase: false)',
      );
      expect(RedactKey.where((_) => true).toString(), 'RedactKey.where');
    });

    test('defaults escolhem segredos e dados pessoais', () {
      final redactor = TramaRedactor(RedactKey.defaults);
      for (final key in [
        'password',
        'newPassword',
        'user_passwd',
        'secret',
        'clientSecret',
        'client_secret',
        'SECRET_KEY',
        'token',
        'accessToken',
        'refresh_token',
        'X-CSRF-Token',
        'tokens',
        'authorization',
        'Authorization',
        'Proxy-Authorization',
        'cookie',
        'Set-Cookie',
        'cookies',
        'session',
        'sessionId',
        'session_id',
        'pin',
        'pinCode',
        'userPin',
        'cvv',
        'CVV2',
        'cardCvv',
        'cvc',
        'cardNumber',
        'card_number',
        'cpf',
        'userCpf',
        'CPF',
        'cnpj',
        'empresaCnpj',
        'otp',
        'otpCode',
        'smsOtp',
        'OTP',
      ]) {
        expect(redactor.picks(key), isTrue, reason: key);
      }
    });

    test('defaults deixam os falsos positivos óbvios', () {
      final redactor = TramaRedactor(RedactKey.defaults);
      for (final key in [
        'shipping',
        'shippingAddress',
        'spinner',
        'pinned',
        'isPinned',
        'PINNED',
        'opinion',
        'footprint',
        'carbonFootprint',
        'secretary',
        'tokenizer',
        'possession',
        'obsession',
        'discardNumber',
        'authorizationStatus',
        'cookieless',
        'name',
        'email',
        'total',
        'cpfValido',
      ]) {
        expect(redactor.picks(key), key == 'cpfValido', reason: key);
      }
    });

    test('fromDefine lê * como qualquer texto', () {
      expect(RedactKey.fromDefine('cpf,*email*,card*,*token, ,*,**'), [
        const RedactKey('cpf'),
        const RedactKey.contains('email'),
        const RedactKey.startsWith('card'),
        const RedactKey.endsWith('token'),
      ]);
      expect(RedactKey.fromDefine(''), isEmpty);
    });

    test('sem a define, initial são os defaults', () {
      expect(RedactKey.initial, same(RedactKey.defaults));
      expect(TramaRedactor.standard.keys, RedactKey.defaults);
    });

    test(
      '--dart-define=trama.redactKeys substitui os defaults',
      () async {
        final script = File(
          '${Directory.systemTemp.createTempSync('trama_redact').path}'
          '/main.dart',
        );
        final library = Directory.current.uri
            .resolve('lib/trama.dart')
            .toFilePath();
        script.writeAsStringSync('''
import 'file://$library';

void main() {
  print(RedactKey.initial.join('|'));
  print(TramaRedactor.standard.picks('password'));
  print(TramaRedactor.standard.picks('userEmail'));
}
''');
        final result = await Process.run(Platform.resolvedExecutable, [
          '--packages=${Directory.current.uri.resolve('../../.dart_tool/package_config.json').toFilePath()}',
          '-Dtrama.redactKeys=cpf,*email*,card*,*token',
          script.path,
        ]);
        expect(result.exitCode, 0, reason: '${result.stderr}');
        expect(LineSplitter.split('${result.stdout}').toList(), [
          'RedactKey("cpf")|RedactKey.contains("email")|'
              'RedactKey.startsWith("card")|RedactKey.endsWith("token")',
          'false',
          'true',
        ]);
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  });

  group('TramaRedactor', () {
    final redactor = TramaRedactor(RedactKey.defaults);

    test('esconde chaves em qualquer profundidade', () {
      final value = {
        'user': {
          'name': 'Ada',
          'password': 'x',
          'cards': [
            {'cardNumber': '4111', 'brand': 'visa'},
          ],
        },
        'token': null,
      };
      expect(redactor.value(value), {
        'user': {
          'name': 'Ada',
          'password': _r,
          'cards': [
            {'cardNumber': _r, 'brand': 'visa'},
          ],
        },
        'token': null,
      });
      expect(value['user'], containsPair('password', 'x'));
    });

    test('devolve o mesmo objeto quando nada muda', () {
      final value = {
        'a': [1, 2, 'três'],
        'b': {'c': true},
      };
      expect(redactor.value(value), same(value));
      expect(redactor.text('nada aqui'), same('nada aqui'));
    });

    test('qualquer Map e Iterable', () {
      final keyed = <Object?, Object?>{1: 'um', 'pin': '1234', null: 'x'};
      expect(redactor.value(keyed), {1: 'um', 'pin': _r, null: 'x'});
      final strings = <String, String>{'cvv': '123', 'ok': 'sim'};
      expect(redactor.value(strings), {'cvv': _r, 'ok': 'sim'});
      final set = {'a', 'Bearer xyz123'};
      final shownSet = redactor.value(set);
      expect(shownSet, isA<Set<Object?>>());
      expect(shownSet, {'a', _r});
      final lazy = [1, 2].map((n) => {'otp': '$n'});
      expect(redactor.value(lazy), [
        {'otp': _r},
        {'otp': _r},
      ]);
      expect(redactor.value({'otp': '1'}), isA<Map<String, Object?>>());
    });

    test('ciclos e profundidade viram [REDACTED]', () {
      final map = <String, Object?>{'name': 'a'};
      map['self'] = map;
      map['password'] = 'x';
      final shown = redactor.value(map)! as Map<String, Object?>;
      expect(shown['self'], _r);
      expect(shown['password'], _r);
      final list = <Object?>['Bearer abcdefgh'];
      list.add(list);
      expect(redactor.value(list), [_r, _r]);

      Object? deep = 'fundo';
      for (var i = 0; i < 40; i++) {
        deep = {'n': deep};
      }
      var shownDeep = redactor.value(deep);
      var depth = 0;
      while (shownDeep is Map) {
        shownDeep = shownDeep['n'];
        depth++;
      }
      expect(shownDeep, _r);
      expect(depth, 32);
      expect(
        TramaRedactor(const [], maxDepth: 2).value({
          'a': {'b': <String, Object?>{}},
        }),
        {
          'a': {'b': _r},
        },
      );
    });

    test('nunca lança: o que não se lê vira [REDACTED]', () {
      expect(redactor.value(_Broken()), _r);
      expect(redactor.value({'a': _Broken(), 'b': 1}), {'a': _r, 'b': 1});
      final throwing = TramaRedactor([
        RedactKey.where((key) => throw StateError('x')),
      ]);
      expect(throwing.value({'a': 1}), {'a': _r});
    });

    test('JWT, JWE e Bearer em qualquer texto', () {
      expect(redactor.text('token $_jwt fim'), 'token $_r fim');
      expect(redactor.text(_jwe), _r);
      expect(redactor.text('veja: $_jwt.'), 'veja: $_r.');
      expect(redactor.text('($_jwe)'), '($_r)');
      expect(
        redactor.text('Authorization: Bearer abc.def-123'),
        'Authorization: $_r',
      );
      expect(redactor.text('bearer   xyz'), _r);
      expect(redactor.text('"Bearer abc", outro'), '"$_r", outro');
      expect(redactor.text('Bearer'), 'Bearer');
      expect(redactor.text('eyJ sozinho'), 'eyJ sozinho');
      expect(redactor.text('eyJabc.semtres'), 'eyJabc.semtres');
      expect(redactor.value({'nota': 'veja $_jwt'}), {'nota': 'veja $_r'});
      expect(
        redactor.value(Uri.parse('https://x.test/cb?t=$_jwt')),
        'https://x.test/cb?t=$_r',
      );
      expect(redactor.value(_Opaque()), 'falhou com $_r');
      final opaque = Object();
      expect(redactor.value(opaque), same(opaque));
    });

    test('erros: mensagem, fonte, causa e dados', () {
      final error = TramaError(
        kind: ErrorKind.action,
        message: 'falhou: Bearer abcdef',
        source: 'x $_jwt',
        nodeId: 'n',
        cause: ActionException('negado $_jwt', data: {'cvv': '123'}),
      );
      final shown = redactor.error(error);
      expect(shown.message, 'falhou: $_r');
      expect(shown.source, 'x $_r');
      expect(shown.nodeId, 'n');
      final cause = shown.cause! as ActionException;
      expect(cause.message, 'negado $_r');
      expect(cause.data, {'cvv': _r});
      const plain = TramaError(kind: ErrorKind.build, message: 'ok');
      expect(redactor.error(plain), same(plain));
    });

    test('TramaLoadError continua TramaLoadError', () {
      final error = TramaLoadError(
        kind: ErrorKind.load,
        message: 'falhou Bearer abcdef',
        screen: ScreenId.parse('ns/a'),
        attempts: [
          const LoadAttempt(ScreenOrigin.remote, 'ns/a.json', 'Bearer abcdef'),
        ],
      );
      final shown = redactor.error(error) as TramaLoadError;
      expect(shown.message, 'falhou $_r');
      expect(shown.screen, error.screen);
      expect(shown.attempts.single.error, _r);
      expect(shown.cause, shown.attempts);
    });

    test('map esconde também as chaves marcadas', () {
      expect(
        redactor.map({'senha': '1', 'nome': 'a'}, sensitive: {'senha'}),
        {'senha': _r, 'nome': 'a'},
      );
    });

    test('hidesPath olha cada chave do caminho', () {
      expect(redactor.hidesPath('user.password', const {}), isTrue);
      expect(redactor.hidesPath('items[0].pin', const {}), isTrue);
      expect(redactor.hidesPath('senha', {'senha'}), isTrue);
      expect(redactor.hidesPath('senha.x', {'senha'}), isTrue);
      expect(redactor.hidesPath('user.senha', {'senha'}), isFalse);
      expect(redactor.hidesPath('user.name', const {}), isFalse);
      expect(redactor.hidesPath('', {'senha'}), isFalse);
    });

    test('observação que não conhece passa igual', () {
      const event = ScreenClosed(screen: 'a');
      expect(redactor.observation(event), same(event));
    });

    test('StateChanged do estado inteiro e FeedDuplicated', () {
      final whole = redactor.observation(
        const StateChanged(
          path: '',
          old: {'senha': '1', 'n': 0},
          value: {'senha': '2', 'n': 1, 'token': 't'},
        ),
        sensitiveState: {'senha'},
      ) as StateChanged;
      expect(whole.old, {'senha': _r, 'n': 0});
      expect(whole.value, {'senha': _r, 'n': 1, 'token': _r});
      final feed = redactor.observation(
        const FeedDuplicated(feed: 'f', keys: [1, _jwt]),
      ) as FeedDuplicated;
      expect(feed.keys, [1, _r]);
    });
  });

  group('observações chegam redigidas', () {
    test('ScreenOpened: parâmetros marcados e chaves escolhidas', () {
      final open = _open(
        {
          'params': {
            'pin': {'type': 'string', 'sensitive': true},
            'documento': {'type': 'string', 'sensitive': true},
            'cpf': {'type': 'string'},
            'nome': {'type': 'string'},
          },
        },
        params: {'pin': '1234', 'documento': '9', 'cpf': '1', 'nome': 'Ada'},
      );
      final opened = open.recorder.of<ScreenOpened>().single;
      expect(opened.params, {
        'pin': _r,
        'documento': _r,
        'cpf': _r,
        'nome': 'Ada',
      });
      expect(open.session.params['documento'], '9');
      expect(open.session.redactedParams, opened.params);
    });

    test('ações: argumentos, resultado e erro', () async {
      final open = _open(
        {
          'actions': {
            'ok': [
              {'do': 'app.ok', 'password': 'p', 'note': 'Bearer abcdefg'},
            ],
            'falha': [
              {
                'do': 'app.falha',
                'onError': [
                  {'do': 'set', 'path': 'x', 'value': 1},
                ],
              },
            ],
          },
          'state': {'x': 0},
        },
        setup: (registry) => registry
          ..action(_action('app.ok', (call) => {'accessToken': 't', 'ok': 1}))
          ..action(
            _action(
              'app.falha',
              (_) => throw ActionException(
                'negado $_jwt',
                data: {'cvv': '123'},
              ),
            ),
          ),
      );
      await open.session.run('ok');
      await open.session.run('falha');
      expect(open.recorder.of<ActionStarted>().first.args, {
        'password': _r,
        'note': _r,
      });
      expect(open.recorder.of<ActionCompleted>().single.result, {
        'accessToken': _r,
        'ok': 1,
      });
      final failed = open.recorder.of<ActionFailed>().single;
      final error = failed.error! as ActionException;
      expect(error.message, 'negado $_r');
      expect(error.data, {'cvv': _r});
    });

    test('ação sensitive segue sem args, resultado e erro', () async {
      final open = _open(
        {
          'actions': {
            'pagar': [
              {'do': 'app.pagar', 'valor': 10},
            ],
          },
        },
        setup: (registry) => registry.action(
          ActionDefinition(
            const ActionSpec('app.pagar', sensitive: true),
            (_) => 'recibo',
          ),
        ),
      );
      await open.session.run('pagar');
      final started = open.recorder.of<ActionStarted>().single;
      expect((started.sensitive, started.args), (true, null));
      expect(open.recorder.of<ActionCompleted>().single.result, isNull);
    });

    test('StateChanged: estado marcado, chave no caminho e no valor', () {
      final open = _open({
        'state': {
          'senha': '',
          'user': <String, Object?>{},
          'nome': '',
        },
        'sensitive': ['senha'],
      });
      open.session
        ..write('senha', 'segredo')
        ..write('user', {'name': 'Ada', 'password': 'x'})
        ..write('user.password', 'y')
        ..write('nome', 'Bearer abcdefgh');
      final changes = open.recorder.of<StateChanged>();
      expect(
        [
          for (final c in changes) [c.path, c.old, c.value],
        ],
        [
          ['senha', _r, _r],
          [
            'user',
            <String, Object?>{},
            {'name': 'Ada', 'password': _r},
          ],
          ['user.password', _r, _r],
          ['nome', '', _r],
        ],
      );
      expect(open.session.read('senha'), 'segredo');
      expect(open.session.redactedState, {
        'senha': _r,
        'user': {'name': 'Ada', 'password': _r},
        'nome': _r,
      });
    });

    test('estado vazio continua vazio, não [REDACTED]', () {
      final open = _open({
        'state': {'senha': null},
        'sensitive': ['senha'],
      });
      open.session.write('senha', 'x');
      final change = open.recorder.of<StateChanged>().single;
      expect((change.old, change.value), (null, _r));
    });

    test('EventEmitted: emit sensitive e chaves escolhidas', () async {
      final open = _open({
        'actions': {
          'ir': [
            {
              'do': 'emit',
              'name': 'entrou',
              'data': {'cpf': '1', 'nome': 'Ada'},
            },
            {
              'do': 'emit',
              'name': 'documento',
              'data': '123.456',
              'sensitive': true,
            },
            {'do': 'emit', 'name': 'vazio', 'sensitive': true},
          ],
        },
      });
      await open.session.run('ir');
      final emitted = open.recorder.of<EventEmitted>();
      expect(
        [
          for (final e in emitted) [e.name, e.data, e.sensitive],
        ],
        [
          [
            'entrou',
            {'cpf': _r, 'nome': 'Ada'},
            false,
          ],
          ['documento', _r, true],
          ['vazio', null, true],
        ],
      );
      expect(open.events[1].data, '123.456');
    });

    test('Navigated: parâmetros, argumentos, resultado e opções', () async {
      final recorder = _Recorder();
      final snapshot = (TramaRegistry<void>()..observer(recorder)).freeze();
      final navigator = FakeNavigator({
        'ns/b': {'token': 't'},
        '/rota': 'ok',
        'generalDialog': 'Bearer abcdefgh',
      });
      final pipeline = snapshot.navigation(navigator);
      await pipeline(
        Push(ScreenTarget(ScreenId.parse('ns/b'), params: {'cpf': '1'})),
      );
      await pipeline(
        const Push(RouteTarget('/rota', arguments: {'senha': 's'})),
      );
      await pipeline(const Pop({'otp': '1'}));
      await pipeline(
        Present(
          Presentation(
            'generalDialog',
            ScreenTarget(ScreenId.parse('ns/c'), params: {'pin': '1'}),
            options: {'secret': 'x', 'ok': true},
          ),
        ),
      );
      final navigated = recorder.of<Navigated>();
      final first = navigated[0].request as Push;
      expect((first.target as ScreenTarget).params, {'cpf': _r});
      expect(navigated[0].result, {'token': _r});
      final second = navigated[1].request as Push;
      expect((second.target as RouteTarget).arguments, {'senha': 's'});
      expect((navigated[2].request as Pop).result, {'otp': _r});
      final present = (navigated[3].request as Present).presentation;
      expect((present.content as ScreenTarget).params, {'pin': _r});
      expect(present.options, {'secret': _r, 'ok': true});
      expect(navigated[3].result, _r);
      expect(navigator.requests.first, isA<Push>());
      expect(
        ((navigator.requests.first as Push).target as ScreenTarget).params,
        {'cpf': '1'},
      );
    });

    test('ServiceRequested e ServiceResponded', () async {
      final recorder = _Recorder();
      final api = FakeService()
        ..replyJson(
          'POST',
          '/login',
          200,
          {
            'accessToken': 'a',
            'user': 'Ada',
          },
          {'set-cookie': 'sid=1', 'content-type': 'json'},
        )
        ..fail('GET', '/cai', StateError('caiu com Bearer abcdefgh'));
      final snapshot =
          (TramaRegistry<void>()
                ..service(const ServiceSpec('app.api'), api)
                ..observer(recorder))
              .freeze();
      final service = snapshot.services['app.api']!;
      const request = TramaRequest(
        method: 'POST',
        path: '/login',
        query: {'token': 't', 'page': '1'},
        headers: {'Authorization': 'Bearer abcdefgh', 'accept': 'json'},
        body: {'password': 'p', 'user': 'Ada'},
      );
      final response = await service.send(request);
      expect(response.body, {'accessToken': 'a', 'user': 'Ada'});
      expect(api.requests.single.headers['Authorization'], 'Bearer abcdefgh');
      await expectLater(
        service.send(const TramaRequest(method: 'GET', path: '/cai')),
        throwsStateError,
      );
      final requested = recorder.of<ServiceRequested>().first.request;
      expect(requested.query, {'token': _r, 'page': '1'});
      expect(requested.headers, {'Authorization': _r, 'accept': 'json'});
      expect(requested.body, {'password': _r, 'user': 'Ada'});
      expect(requested.service, 'app.api');
      final responded = recorder.of<ServiceResponded>();
      expect(responded[0].request.headers['Authorization'], _r);
      expect(responded[0].response!.body, {'accessToken': _r, 'user': 'Ada'});
      expect(responded[0].response!.headers, {
        'set-cookie': _r,
        'content-type': 'json',
      });
      expect(responded[1].error, 'Bad state: caiu com $_r');
    });

    test('ScreenLoaded e ScreenLoadFailed', () async {
      final recorder = _Recorder();
      final snapshot = (TramaRegistry<void>()..observer(recorder)).freeze();
      final file = utf8.encode(
        jsonEncode({
          'sdui': 1,
          'id': 'ns/a',
          'root': {'type': 'box'},
        }),
      );
      final manifest = {
        'manifest': 1,
        'namespace': 'ns',
        'package': 'ns_screens',
        'screens': [
          {
            'candidates': [
              {
                'bytes': file.length,
                'file': 'a.json',
                'hash': sha256(file),
                'requires': {
                  'actions': <String, Object?>{},
                  'components': <String, Object?>{},
                  'expr': 1,
                  'functions': <String, Object?>{},
                  'sdui': 1,
                  'services': <String, Object?>{},
                },
              },
            ],
            'id': 'ns/a',
            'source': 'lib/ns/a.dart',
          },
        ],
      };
      final loaded = TramaRepository(
        registry: snapshot,
        remote: _Source(StateError('caiu Bearer abcdefgh')),
        bundled: MapSource({
          'ns/manifest.json': utf8.encode(jsonEncode(manifest)),
          'ns/a.json': file,
        }),
      );
      await loaded.load(ScreenId.parse('ns/a'));
      final ok = recorder.of<ScreenLoaded>().single;
      expect(ok.attempts.single.error, 'Bad state: caiu $_r');

      final failing = TramaRepository(
        registry: snapshot,
        remote: _Source(StateError('caiu $_jwt')),
      );
      await expectLater(
        failing.load(ScreenId.parse('ns/a')),
        throwsA(isA<TramaLoadError>()),
      );
      final failed = recorder.of<ScreenLoadFailed>().single;
      expect(failed.error, isA<TramaLoadError>());
      expect(failed.error.message, isNot(contains('eyJ')));
      expect(failed.error.message, contains(_r));
    });

    test('ErrorReported e onError recebem o erro redigido', () {
      final open = _open({});
      const error = TramaError(
        kind: ErrorKind.build,
        message: 'falhou Bearer abcdefgh',
      );
      open.session.report(error);
      expect(open.errors.single.message, 'falhou $_r');
      expect(
        open.recorder.of<ErrorReported>().single.error.message,
        'falhou $_r',
      );
      const plain = TramaError(kind: ErrorKind.build, message: 'ok');
      open.session.report(plain);
      expect(open.errors.last.message, 'ok');
      expect(open.errors.last.cause, isNull);
    });

    test('todos os observadores recebem a mesma cópia', () {
      final second = _Recorder();
      final open = _open(
        {
          'state': {'user': <String, Object?>{}},
        },
        setup: (registry) => registry.observer(second),
      );
      open.session.write('user', {'password': 'x'});
      expect(
        open.recorder.of<StateChanged>().single,
        same(second.of<StateChanged>().single),
      );
    });

    test('LoggingObserver não escreve o segredo', () {
      final lines = <String>[];
      final open = _open(
        {
          'state': {'user': <String, Object?>{}},
        },
        setup: (registry) => registry.observer(LoggingObserver(lines.add)),
      );
      open.session.write('user', {'password': 'abc123', 'nome': 'Ada'});
      expect(lines.join('\n'), isNot(contains('abc123')));
      expect(lines.join('\n'), contains('Ada'));
    });

    test('sem observadores, nada é redigido', () {
      var calls = 0;
      final registry = TramaRegistry<void>()
        ..redactKeys([
          RedactKey.where((key) {
            calls++;
            return false;
          }),
        ]);
      final snapshot = registry.freeze();
      final session = TramaSession(
        document: TramaDocument.parse({
          'sdui': 1,
          'state': {'a': <String, Object?>{}},
          'root': {'type': 'box'},
        }),
        extensions: snapshot.extensions,
      );
      session.write('a', {'b': 1});
      expect(calls, 0);
      final observed = TramaRegistry<void>()
        ..observer(_Recorder())
        ..redactKeys([
          RedactKey.where((key) {
            calls++;
            return false;
          }),
        ]);
      TramaSession(
        document: TramaDocument.parse({
          'sdui': 1,
          'state': {'a': <String, Object?>{}},
          'root': {'type': 'box'},
        }),
        extensions: observed.freeze().extensions,
      ).write('a', {'b': 1});
      expect(calls, greaterThan(0));
    });

    test('redactKeys substitui os defaults; espalhar os defaults estende', () {
      final only = _open(
        {
          'state': {'user': <String, Object?>{}},
        },
        setup: (registry) => registry.redactKeys([const RedactKey('nome')]),
      );
      only.session.write('user', {'nome': 'Ada', 'password': 'x'});
      expect(only.recorder.of<StateChanged>().single.value, {
        'nome': _r,
        'password': 'x',
      });
      final both = _open(
        {
          'state': {'user': <String, Object?>{}},
        },
        setup: (registry) => registry.redactKeys([
          ...RedactKey.defaults,
          const RedactKey('nome'),
        ]),
      );
      both.session.write('user', {'nome': 'Ada', 'password': 'x'});
      expect(both.recorder.of<StateChanged>().single.value, {
        'nome': _r,
        'password': _r,
      });
      expect(
        (TramaRegistry<void>()..redactKeys(const [])).freeze().redactor.keys,
        isEmpty,
      );
    });

    test('env redigido para o inspetor', () {
      final open = _open({}, env: {'sessionToken': 't', 'locale': 'pt'});
      expect(open.session.redactedEnv, {'sessionToken': _r, 'locale': 'pt'});
      expect(open.session.envSnapshot['sessionToken'], 't');
    });

    test('um observador que lança não recebe nem relata o valor cru', () {
      final open = _open(
        {
          'state': {'user': <String, Object?>{}},
        },
        setup: (registry) => registry.observer(_Thrower()),
      );
      open.session.write('user', {'password': 'abc123'});
      expect(open.errors.single.message, isNot(contains('abc123')));
    });
  });

  group('documento', () {
    test('sensitive, params e emit são lidos', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'state': {'senha': ''},
        'sensitive': ['senha'],
        'params': {
          'pin': {'type': 'string', 'sensitive': true},
        },
        'actions': {
          'a': [
            {'do': 'emit', 'name': 'x', 'data': 1, 'sensitive': true},
          ],
        },
        'root': {'type': 'box'},
      });
      expect(document.sensitive, ['senha']);
      expect(document.params['pin']!.sensitive, isTrue);
      expect((document.actions['a']!.single as EmitStep).sensitive, isTrue);
      expect(document.params['pin']!.toJson(), {
        'sensitive': true,
        'type': 'string',
      });
    });

    test('documentos antigos seguem válidos', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'state': {'a': 1},
        'params': {
          'id': {'type': 'string'},
        },
        'actions': {
          'a': [
            {'do': 'emit', 'name': 'x'},
          ],
        },
        'root': {'type': 'box'},
      });
      expect(document.sensitive, isEmpty);
      expect(document.params['id']!.sensitive, isFalse);
      expect((document.actions['a']!.single as EmitStep).sensitive, isFalse);
    });

    test('formas inválidas são erros de formato', () {
      Matcher at(String path) => throwsA(
        isA<TramaFormatException>().having((e) => e.path, 'path', path),
      );
      Map<String, Object?> doc(Map<String, Object?> extra) => {
        'sdui': 1,
        'state': {'a': 1},
        'root': {'type': 'box'},
        ...extra,
      };
      expect(
        () => TramaDocument.parse(doc({'sensitive': 'a'})),
        at('sensitive'),
      );
      expect(
        () => TramaDocument.parse(
          doc({
            'sensitive': ['a', 'a'],
          }),
        ),
        at('sensitive[1]'),
      );
      expect(
        () => TramaDocument.parse(
          doc({
            'sensitive': [1],
          }),
        ),
        at('sensitive[0]'),
      );
      expect(
        () => TramaDocument.parse(
          doc({
            'params': {
              'p': {'type': 'string', 'sensitive': 'sim'},
            },
          }),
        ),
        at('params.p.sensitive'),
      );
      expect(
        () => TramaDocument.parse(
          doc({
            'actions': {
              'a': [
                {'do': 'emit', 'name': 'x', 'sensitive': 1},
              ],
            },
          }),
        ),
        at('actions.a[0].sensitive'),
      );
    });

    test('chave sensitive fora do state é sensitive-unknown', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'state': {'a': 1},
        'sensitive': ['a', 'b'],
        'root': {'type': 'box'},
      });
      final issues = tramaValidate(document, coreCatalog);
      expect(
        [
          for (final issue in issues)
            if (issue.code == 'sensitive-unknown') issue.path,
        ],
        ['sensitive[1]'],
      );
    });
  });
}

final class _Thrower implements TramaObserver {
  @override
  void observe(TramaObservation event) {
    if (event is StateChanged) throw StateError('falhou em ${event.value}');
  }
}
