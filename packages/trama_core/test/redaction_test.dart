import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama_core/export.dart' show sha256;
import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';

import 'support/core_functions.dart';

const _r = TramaRedactor.marker;

const _jwt = 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.c2lnbmF0dXJl';
const _jwe = 'eyJhbGciOiJkaXIiLCJlbmMiOiJBMjU2R0NNIn0..aXZpdg.Y2lwaGVy.dGFn';

final class _Recorder implements TramaObserver {
  final List<TramaObservation> events = [];

  @override
  void observe(TramaObservation event) => events.add(event);

  List<T> of<T extends TramaObservation>() => events.whereType<T>().toList();
}

final class _Opaque {
  @override
  String toString() => 'failed with Bearer abc.def.ghi';
}

final class _Broken {
  @override
  String toString() => throw StateError('broken toString');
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
      'id': 'ns/secrets',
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
    test('equals, ignoring case by default', () {
      const key = RedactKey('cpf');
      expect(key.matches('cpf'), isTrue);
      expect(key.matches('CPF'), isTrue);
      expect(key.matches('userCpf'), isFalse);
      expect(const RedactKey('Cpf', ignoreCase: false).matches('cpf'), isFalse);
      expect(const RedactKey('Cpf', ignoreCase: false).matches('Cpf'), isTrue);
    });

    test('contains, startsWith and endsWith', () {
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

    test('regex finds anywhere; an invalid one picks every key', () {
      const key = RedactKey.regex(r'^(cpf|cnpj)$');
      expect(key.matches('CNPJ'), isTrue);
      expect(key.matches('cpfs'), isFalse);
      expect(
        const RedactKey.regex('^cpf', ignoreCase: false).matches('CPF'),
        isFalse,
      );
      expect(const RedactKey.regex('(').matches('anything'), isTrue);
    });

    test('where; a test that throws picks the key', () {
      final key = RedactKey.where((key) => key.length == 11);
      expect(key.matches('abcdefghijk'), isTrue);
      expect(key.matches('abc'), isFalse);
      expect(
        RedactKey.where((_) => throw StateError('x')).matches('a'),
        isTrue,
      );
    });

    test('word finds the whole word in any naming style', () {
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

    test('equality and toString', () {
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

    test('defaults pick secrets and personal data', () {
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
        'companyCnpj',
        'otp',
        'otpCode',
        'smsOtp',
        'OTP',
      ]) {
        expect(redactor.picks(key), isTrue, reason: key);
      }
    });

    test('defaults leave the obvious false positives alone', () {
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
        'cpfValid',
      ]) {
        expect(redactor.picks(key), key == 'cpfValid', reason: key);
      }
    });

    test('fromDefine reads * as any text', () {
      expect(RedactKey.fromDefine('cpf,*email*,card*,*token, ,*,**'), [
        const RedactKey('cpf'),
        const RedactKey.contains('email'),
        const RedactKey.startsWith('card'),
        const RedactKey.endsWith('token'),
      ]);
      expect(RedactKey.fromDefine(''), isEmpty);
    });

    test('without the define, initial is the defaults', () {
      expect(RedactKey.initial, same(RedactKey.defaults));
      expect(TramaRedactor.standard.keys, RedactKey.defaults);
    });

    test(
      '--dart-define=trama.redactKeys replaces the defaults',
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

    test('hides keys at any depth', () {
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

    test('returns the same object when nothing changes', () {
      final value = {
        'a': [1, 2, 'three'],
        'b': {'c': true},
      };
      expect(redactor.value(value), same(value));
      expect(redactor.text('nothing here'), same('nothing here'));
    });

    test('any Map and Iterable', () {
      final keyed = <Object?, Object?>{1: 'one', 'pin': '1234', null: 'x'};
      expect(redactor.value(keyed), {1: 'one', 'pin': _r, null: 'x'});
      final strings = <String, String>{'cvv': '123', 'ok': 'yes'};
      expect(redactor.value(strings), {'cvv': _r, 'ok': 'yes'});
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

    test('cycles and depth become [REDACTED]', () {
      final map = <String, Object?>{'name': 'a'};
      map['self'] = map;
      map['password'] = 'x';
      final shown = redactor.value(map)! as Map<String, Object?>;
      expect(shown['self'], _r);
      expect(shown['password'], _r);
      final list = <Object?>['Bearer abcdefgh'];
      list.add(list);
      expect(redactor.value(list), [_r, _r]);

      Object? deep = 'bottom';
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

    test('never throws: what cannot be read becomes [REDACTED]', () {
      expect(redactor.value(_Broken()), _r);
      expect(redactor.value({'a': _Broken(), 'b': 1}), {'a': _r, 'b': 1});
      final throwing = TramaRedactor([
        RedactKey.where((key) => throw StateError('x')),
      ]);
      expect(throwing.value({'a': 1}), {'a': _r});
    });

    test('JWT, JWE and Bearer in any text', () {
      expect(redactor.text('token $_jwt end'), 'token $_r end');
      expect(redactor.text(_jwe), _r);
      expect(redactor.text('see: $_jwt.'), 'see: $_r.');
      expect(redactor.text('($_jwe)'), '($_r)');
      expect(
        redactor.text('Authorization: Bearer abc.def-123'),
        'Authorization: $_r',
      );
      expect(redactor.text('bearer   xyz'), _r);
      expect(redactor.text('"Bearer abc", other'), '"$_r", other');
      expect(redactor.text('Bearer'), 'Bearer');
      expect(redactor.text('eyJ alone'), 'eyJ alone');
      expect(redactor.text('eyJabc.nothree'), 'eyJabc.nothree');
      expect(redactor.value({'note': 'see $_jwt'}), {'note': 'see $_r'});
      expect(
        redactor.value(Uri.parse('https://x.test/cb?t=$_jwt')),
        'https://x.test/cb?t=$_r',
      );
      expect(redactor.value(_Opaque()), 'failed with $_r');
      final opaque = Object();
      expect(redactor.value(opaque), same(opaque));
    });

    test('errors: message, source, cause and data', () {
      final error = TramaError(
        kind: ErrorKind.action,
        message: 'failed: Bearer abcdef',
        source: 'x $_jwt',
        nodeId: 'n',
        cause: ActionException('denied $_jwt', data: {'cvv': '123'}),
      );
      final shown = redactor.error(error);
      expect(shown.message, 'failed: $_r');
      expect(shown.source, 'x $_r');
      expect(shown.nodeId, 'n');
      final cause = shown.cause! as ActionException;
      expect(cause.message, 'denied $_r');
      expect(cause.data, {'cvv': _r});
      const plain = TramaError(kind: ErrorKind.build, message: 'ok');
      expect(redactor.error(plain), same(plain));
    });

    test('TramaLoadError stays a TramaLoadError', () {
      final error = TramaLoadError(
        kind: ErrorKind.load,
        message: 'failed Bearer abcdef',
        screen: ScreenId.parse('ns/a'),
        attempts: [
          const LoadAttempt(ScreenOrigin.remote, 'ns/a.json', 'Bearer abcdef'),
        ],
      );
      final shown = redactor.error(error) as TramaLoadError;
      expect(shown.message, 'failed $_r');
      expect(shown.screen, error.screen);
      expect(shown.attempts.single.error, _r);
      expect(shown.cause, shown.attempts);
    });

    test('map also hides the marked keys', () {
      expect(
        redactor.map({'vault': '1', 'name': 'a'}, sensitive: {'vault'}),
        {'vault': _r, 'name': 'a'},
      );
    });

    test('hidesPath looks at each key of the path', () {
      expect(redactor.hidesPath('user.password', const {}), isTrue);
      expect(redactor.hidesPath('items[0].pin', const {}), isTrue);
      expect(redactor.hidesPath('vault', {'vault'}), isTrue);
      expect(redactor.hidesPath('vault.x', {'vault'}), isTrue);
      expect(redactor.hidesPath('user.vault', {'vault'}), isFalse);
      expect(redactor.hidesPath('user.name', const {}), isFalse);
      expect(redactor.hidesPath('', {'vault'}), isFalse);
    });

    test('an observation it does not know passes unchanged', () {
      const event = ScreenClosed(screen: 'a');
      expect(redactor.observation(event), same(event));
    });

    test('StateChanged of the whole state and FeedDuplicated', () {
      final whole = redactor.observation(
        const StateChanged(
          path: '',
          old: {'vault': '1', 'n': 0},
          value: {'vault': '2', 'n': 1, 'token': 't'},
        ),
        sensitiveState: {'vault'},
      ) as StateChanged;
      expect(whole.old, {'vault': _r, 'n': 0});
      expect(whole.value, {'vault': _r, 'n': 1, 'token': _r});
      final feed = redactor.observation(
        const FeedDuplicated(feed: 'f', keys: [1, _jwt]),
      ) as FeedDuplicated;
      expect(feed.keys, [1, _r]);
    });
  });

  group('observations arrive redacted', () {
    test('ScreenOpened: marked params and picked keys', () {
      final open = _open(
        {
          'params': {
            'pin': {'type': 'string', 'sensitive': true},
            'document': {'type': 'string', 'sensitive': true},
            'cpf': {'type': 'string'},
            'name': {'type': 'string'},
          },
        },
        params: {'pin': '1234', 'document': '9', 'cpf': '1', 'name': 'Ada'},
      );
      final opened = open.recorder.of<ScreenOpened>().single;
      expect(opened.params, {
        'pin': _r,
        'document': _r,
        'cpf': _r,
        'name': 'Ada',
      });
      expect(open.session.params['document'], '9');
      expect(open.session.redactedParams, opened.params);
    });

    test('actions: arguments, result and error', () async {
      final open = _open(
        {
          'actions': {
            'ok': [
              {'do': 'app.ok', 'password': 'p', 'note': 'Bearer abcdefg'},
            ],
            'fail': [
              {
                'do': 'app.fail',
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
              'app.fail',
              (_) => throw ActionException(
                'denied $_jwt',
                data: {'cvv': '123'},
              ),
            ),
          ),
      );
      await open.session.run('ok');
      await open.session.run('fail');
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
      expect(error.message, 'denied $_r');
      expect(error.data, {'cvv': _r});
    });

    test('a sensitive action carries no args, result or error', () async {
      final open = _open(
        {
          'actions': {
            'pay': [
              {'do': 'app.pay', 'amount': 10},
            ],
          },
        },
        setup: (registry) => registry.action(
          ActionDefinition(
            const ActionSpec('app.pay', sensitive: true),
            (_) => 'receipt',
          ),
        ),
      );
      await open.session.run('pay');
      final started = open.recorder.of<ActionStarted>().single;
      expect((started.sensitive, started.args), (true, null));
      expect(open.recorder.of<ActionCompleted>().single.result, isNull);
    });

    test('StateChanged: marked state, key in the path and in the value', () {
      final open = _open({
        'state': {
          'vault': '',
          'user': <String, Object?>{},
          'name': '',
        },
        'sensitive': ['vault'],
      });
      open.session
        ..write('vault', 'hidden')
        ..write('user', {'name': 'Ada', 'password': 'x'})
        ..write('user.password', 'y')
        ..write('name', 'Bearer abcdefgh');
      final changes = open.recorder.of<StateChanged>();
      expect(
        [
          for (final c in changes) [c.path, c.old, c.value],
        ],
        [
          ['vault', _r, _r],
          [
            'user',
            <String, Object?>{},
            {'name': 'Ada', 'password': _r},
          ],
          ['user.password', _r, _r],
          ['name', '', _r],
        ],
      );
      expect(open.session.read('vault'), 'hidden');
      expect(open.session.redactedState, {
        'vault': _r,
        'user': {'name': 'Ada', 'password': _r},
        'name': _r,
      });
    });

    test('an empty state stays empty, not [REDACTED]', () {
      final open = _open({
        'state': {'vault': null},
        'sensitive': ['vault'],
      });
      open.session.write('vault', 'x');
      final change = open.recorder.of<StateChanged>().single;
      expect((change.old, change.value), (null, _r));
    });

    test('EventEmitted: sensitive emit and picked keys', () async {
      final open = _open({
        'actions': {
          'go': [
            {
              'do': 'emit',
              'name': 'entered',
              'data': {'cpf': '1', 'name': 'Ada'},
            },
            {
              'do': 'emit',
              'name': 'document',
              'data': '123.456',
              'sensitive': true,
            },
            {'do': 'emit', 'name': 'blank', 'sensitive': true},
          ],
        },
      });
      await open.session.run('go');
      final emitted = open.recorder.of<EventEmitted>();
      expect(
        [
          for (final e in emitted) [e.name, e.data, e.sensitive],
        ],
        [
          [
            'entered',
            {'cpf': _r, 'name': 'Ada'},
            false,
          ],
          ['document', _r, true],
          ['blank', null, true],
        ],
      );
      expect(open.events[1].data, '123.456');
    });

    test('Navigated: params, arguments, result and options', () async {
      final recorder = _Recorder();
      final snapshot = (TramaRegistry<void>()..observer(recorder)).freeze();
      final navigator = FakeNavigator({
        'ns/b': {'token': 't'},
        '/route': 'ok',
        'generalDialog': 'Bearer abcdefgh',
      });
      final pipeline = snapshot.navigation(navigator);
      await pipeline(
        Push(ScreenTarget(ScreenId.parse('ns/b'), params: {'cpf': '1'})),
      );
      await pipeline(
        const Push(RouteTarget('/route', arguments: {'vault': 's'})),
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
      expect((second.target as RouteTarget).arguments, {'vault': 's'});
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

    test('ServiceRequested and ServiceResponded', () async {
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
        ..fail('GET', '/drop', StateError('dropped with Bearer abcdefgh'));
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
        service.send(const TramaRequest(method: 'GET', path: '/drop')),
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
      expect(responded[1].error, 'Bad state: dropped with $_r');
    });

    test('ScreenLoaded and ScreenLoadFailed', () async {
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
        remote: _Source(StateError('dropped Bearer abcdefgh')),
        bundled: MapSource({
          'ns/manifest.json': utf8.encode(jsonEncode(manifest)),
          'ns/a.json': file,
        }),
      );
      await loaded.load(ScreenId.parse('ns/a'));
      final ok = recorder.of<ScreenLoaded>().single;
      expect(ok.attempts.single.error, 'Bad state: dropped $_r');

      final failing = TramaRepository(
        registry: snapshot,
        remote: _Source(StateError('dropped $_jwt')),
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

    test('ErrorReported and onError receive the redacted error', () {
      final open = _open({});
      const error = TramaError(
        kind: ErrorKind.build,
        message: 'failed Bearer abcdefgh',
      );
      open.session.report(error);
      expect(open.errors.single.message, 'failed $_r');
      expect(
        open.recorder.of<ErrorReported>().single.error.message,
        'failed $_r',
      );
      const plain = TramaError(kind: ErrorKind.build, message: 'ok');
      open.session.report(plain);
      expect(open.errors.last.message, 'ok');
      expect(open.errors.last.cause, isNull);
    });

    test('all observers receive the same copy', () {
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

    test('LoggingObserver does not write the secret', () {
      final lines = <String>[];
      final open = _open(
        {
          'state': {'user': <String, Object?>{}},
        },
        setup: (registry) => registry.observer(LoggingObserver(lines.add)),
      );
      open.session.write('user', {'password': 'abc123', 'name': 'Ada'});
      expect(lines.join('\n'), isNot(contains('abc123')));
      expect(lines.join('\n'), contains('Ada'));
    });

    test('without observers, nothing is redacted', () {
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

    test(
      'redactKeys replaces the defaults; spreading the defaults extends them',
      () {
        final only = _open(
          {
            'state': {'user': <String, Object?>{}},
          },
          setup: (registry) => registry.redactKeys([const RedactKey('name')]),
        );
        only.session.write('user', {'name': 'Ada', 'password': 'x'});
        expect(only.recorder.of<StateChanged>().single.value, {
          'name': _r,
          'password': 'x',
        });
        final both = _open(
          {
            'state': {'user': <String, Object?>{}},
          },
          setup: (registry) => registry.redactKeys([
            ...RedactKey.defaults,
            const RedactKey('name'),
          ]),
        );
        both.session.write('user', {'name': 'Ada', 'password': 'x'});
        expect(both.recorder.of<StateChanged>().single.value, {
          'name': _r,
          'password': _r,
        });
        expect(
          (TramaRegistry<void>()..redactKeys(const [])).freeze().redactor.keys,
          isEmpty,
        );
      },
    );

    test('env redacted for the inspector', () {
      final open = _open({}, env: {'sessionToken': 't', 'locale': 'fr'});
      expect(open.session.redactedEnv, {'sessionToken': _r, 'locale': 'fr'});
      expect(open.session.envSnapshot['sessionToken'], 't');
    });

    test(
      'an observer that throws neither receives nor reports the raw value',
      () {
        final open = _open(
          {
            'state': {'user': <String, Object?>{}},
          },
          setup: (registry) => registry.observer(_Thrower()),
        );
        open.session.write('user', {'password': 'abc123'});
        expect(open.errors.single.message, isNot(contains('abc123')));
      },
    );
  });

  group('document', () {
    test('sensitive, params and emit are read', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'state': {'vault': ''},
        'sensitive': ['vault'],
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
      expect(document.sensitive, ['vault']);
      expect(document.params['pin']!.sensitive, isTrue);
      expect((document.actions['a']!.single as EmitStep).sensitive, isTrue);
      expect(document.params['pin']!.toJson(), {
        'sensitive': true,
        'type': 'string',
      });
    });

    test('old documents stay valid', () {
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

    test('invalid shapes are format errors', () {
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
              'p': {'type': 'string', 'sensitive': 'yes'},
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

    test('a sensitive key outside state is sensitive-unknown', () {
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
    if (event is StateChanged) throw StateError('failed on ${event.value}');
  }
}
