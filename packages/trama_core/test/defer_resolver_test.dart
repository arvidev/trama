import 'dart:async';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

final class _Resolver implements DeferResolver {
  _Resolver(this.answer);

  final FutureOr<List<Object?>> Function(List<DeferRequest> requests) answer;
  final List<List<DeferRequest>> batches = [];

  @override
  Future<List<Object?>> resolve(List<DeferRequest> requests) async {
    batches.add(requests);
    return answer(requests);
  }
}

Map<String, Object?> _doc(String texto, {String? id}) => {
  'sdui': 1,
  'id': ?id,
  'root': {'type': 'text', 'text': texto},
};

TramaSession _session({
  DeferResolver? defer,
  Map<String, Object?> env = const {},
  List<TramaError>? errors,
}) => TramaSession(
  document: TramaDocument.parse(_doc('pai', id: 'exemplo/home')),
  env: env,
  defer: defer,
  onError: errors?.add,
);

String? _texto(TramaDocument document) =>
    (document.root.props['text']! as TramaConstant).value as String?;

void main() {
  group('DeferResolver', () {
    test('pedidos da mesma volta vão juntos e voltam por posição', () async {
      final resolver = _Resolver(
        (requests) => [
          for (final request in requests)
            _doc('${request.source}:${request.params['mes']}'),
        ],
      );
      final session = _session(defer: resolver);
      final results = await Future.wait([
        session.loadDeferred(const DeferRequest('fatura', {'mes': 1})),
        session.loadDeferred(const DeferRequest('fatura', {'mes': 2})),
        session.loadDeferred(const DeferRequest('ofertas')),
      ]);
      expect(resolver.batches, hasLength(1));
      expect(resolver.batches.single.map((r) => r.source), [
        'fatura',
        'fatura',
        'ofertas',
      ]);
      expect(results.map(_texto), ['fatura:1', 'fatura:2', 'ofertas:null']);
    });

    test(
      'mesmo source com params diferentes recebe documentos diferentes',
      () async {
        final session = _session(
          defer: _Resolver(
            (requests) => [
              for (final request in requests)
                TramaDocument.parse(_doc('cartão ${request.params['final']}')),
            ],
          ),
        );
        final a = session.loadDeferred(
          const DeferRequest('cartao', {'final': '1234'}),
        );
        final b = session.loadDeferred(
          const DeferRequest('cartao', {'final': '9876'}),
        );
        expect(_texto(await a), 'cartão 1234');
        expect(_texto(await b), 'cartão 9876');
      },
    );

    test('null ou exceção numa posição falham só aquele pedido', () async {
      final session = _session(
        defer: _Resolver(
          (requests) => [_doc('ok'), null, StateError('sem rede')],
        ),
      );
      final ok = session.loadDeferred(const DeferRequest('a'));
      final nulo = session.loadDeferred(const DeferRequest('b'));
      final falha = session.loadDeferred(const DeferRequest('c'));
      expect(_texto(await ok), 'ok');
      await expectLater(
        nulo,
        throwsA(
          isA<ActionException>().having(
            (e) => e.message,
            'message',
            contains('"b"'),
          ),
        ),
      );
      await expectLater(falha, throwsStateError);
    });

    test('quantidade errada de respostas falha o lote inteiro', () async {
      final session = _session(defer: _Resolver((requests) => [_doc('só um')]));
      final a = session.loadDeferred(const DeferRequest('a'));
      final b = session.loadDeferred(const DeferRequest('b'));
      await expectLater(a, throwsA(isA<ActionException>()));
      await expectLater(b, throwsA(isA<ActionException>()));
    });

    test('JSON inválido falha só aquele pedido', () async {
      final session = _session(
        defer: _Resolver((requests) => ['{"sdui": 1}', _doc('ok')]),
      );
      final quebrado = session.loadDeferred(const DeferRequest('a'));
      final ok = session.loadDeferred(const DeferRequest('b'));
      await expectLater(quebrado, throwsA(isA<TramaFormatException>()));
      expect(_texto(await ok), 'ok');
    });

    test('sem resolvedor o pedido falha', () async {
      await expectLater(
        _session().loadDeferred(const DeferRequest('a')),
        throwsA(isA<ActionException>()),
      );
    });

    test('TramaDeferLoader carrega cada pedido e isola as falhas', () async {
      final loader = TramaDeferLoader((request) async {
        if (request.source == 'ruim') throw StateError('não achou');
        return _doc('${request.source} ${request.params['n']}');
      });
      final results = await loader.resolve(const [
        DeferRequest('a', {'n': 1}),
        DeferRequest('ruim'),
        DeferRequest('a', {'n': 2}),
      ]);
      expect(results[0], _doc('a 1'));
      expect(results[1], isA<StateError>());
      expect(results[2], _doc('a 2'));
    });
  });

  group('child', () {
    test(
      'filho começa com o env do pai e acompanha só as chaves alteradas',
      () {
        final pai = _session(
          env: {
            'usuario': {'nome': 'Ana'},
            'saldo': 10,
          },
        );
        final filho = pai.child(
          TramaDocument.parse({
            'sdui': 1,
            'root': {'type': 'box'},
          }),
          source: 'ofertas',
        );
        expect(filho.read('env.usuario.nome'), 'Ana');

        var saldoAvisos = 0;
        filho.subscribe([
          ['env', 'saldo'],
        ], () => saldoAvisos++);
        pai.setEnv('usuario', {'nome': 'Bia'});
        expect(filho.read('env.usuario.nome'), 'Bia');
        expect(saldoAvisos, 0);

        pai.setEnv('saldo', 25);
        expect(filho.read('env.saldo'), 25);
        expect(saldoAvisos, 1);
      },
    );

    test('filho descartado solta a assinatura no pai', () {
      final pai = _session(env: {'saldo': 1});
      final filho = pai.child(
        TramaDocument.parse({
          'sdui': 1,
          'root': {'type': 'box'},
        }),
      );
      expect(pai.subscriptionCount, 1);
      filho.dispose();
      expect(pai.subscriptionCount, 0);
      pai.setEnv('saldo', 2);
      expect(filho.read('env.saldo'), 1);
    });

    test('erros do filho saem com o id dele ou com o source', () {
      final errors = <TramaError>[];
      final pai = _session(errors: errors);
      final semId = pai.child(
        TramaDocument.parse(_doc('x')),
        source: 'ofertas/destaque',
      );
      final comId = pai.child(
        TramaDocument.parse(_doc('x', id: 'ofertas/outra')),
        source: 'ofertas/destaque',
      );
      const erro = TramaError(kind: ErrorKind.build, message: 'falhou');
      semId.report(erro);
      comId.report(erro);
      pai.report(erro);
      expect(errors.map((e) => e.documentId), [
        'ofertas/destaque',
        'ofertas/outra',
        'exemplo/home',
      ]);
    });

    test('filho usa o mesmo resolvedor e as mesmas ações', () async {
      final resolver = _Resolver((requests) => [_doc('neto')]);
      final chamadas = <String>[];
      final pai = TramaSession(
        document: TramaDocument.parse(_doc('pai')),
        defer: resolver,
        actions: {
          'app.x': ActionDefinition(
            const ActionSpec('app.x'),
            (call) => chamadas.add(call.name),
          ),
        },
      );
      final filho = pai.child(
        TramaDocument.parse({
          'sdui': 1,
          'actions': {
            'a': {'do': 'app.x'},
          },
          'root': {'type': 'box'},
        }),
      );
      await filho.run('a');
      expect(chamadas, ['app.x']);
      expect(_texto(await filho.loadDeferred(const DeferRequest('n'))), 'neto');
    });
  });
}
