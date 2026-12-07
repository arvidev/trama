import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama_core/trama.dart';
import 'package:trama_core/widgets.dart' show Screen;

import 'fixtures/author/catalog.dart';
import 'fixtures/author/contador.dart' as contador;
import 'fixtures/author/harness.dart';
import 'fixtures/author/home.dart' as home;
import 'fixtures/author/ofertas.dart' as ofertas;
import 'fixtures/author/tarefas.dart' as tarefas;

final _update = Platform.environment['TRAMA_UPDATE_GOLDENS'] == '1';

void _golden(String name, Screen screen) {
  final file = File('test/fixtures/author/golden/$name.json');
  final text =
      '${const JsonEncoder.withIndent('  ').convert(screen.toJson())}\n';
  if (_update) {
    file.writeAsStringSync(text);
    return;
  }
  expect(
    file.existsSync(),
    isTrue,
    reason: 'golden ausente; rode com TRAMA_UPDATE_GOLDENS=1 para gravar',
  );
  expect(
    text,
    file.readAsStringSync(),
    reason: 'JSON gerado mudou; confira o diff e regrave com TRAMA_UPDATE_GOLDENS=1',
  );
}

void main() {
  final screens = {
    'home': home.screen,
    'contador': contador.screen,
    'tarefas': tarefas.screen,
    'ofertas': ofertas.screen,
  };

  group('as quatro telas do exemplo', () {
    screens.forEach((name, screen) {
      test('$name: parse, validação, golden e determinismo', () {
        final json = screen.toJson();
        expect(jsonEncode(screen.toJson()), jsonEncode(json));
        final document = TramaDocument.parse(
          jsonDecode(jsonEncode(json)) as Object,
        );
        expect(tramaValidate(document, catalogo), isEmpty);
        _golden(name, screen);
      });
    });

    test('ids das telas', () {
      expect(
        [for (final s in screens.values) s.id],
        [
          'exemplo/home',
          'exemplo/contador',
          'exemplo/tarefas',
          'ofertas/destaque',
        ],
      );
    });
  });

  group('comportamento no TramaRuntime', () {
    test('contador soma, não fica negativo e mostra o aviso', () async {
      final tela = Tela.of(contador.screen);
      expect(tela.text('rotulo'), '0 cliques');
      expect(tela.text('valor'), r'Valor: R$ 0,00');
      expect(tela.prop(tela.byId('menos'), 'enabled'), isFalse);

      await tela.fire(tela.byId('menos'), 'tap');
      expect(tela.read('contador'), 0);

      await tela.fire(tela.byId('mais'), 'tap');
      expect(tela.text('rotulo'), '1 clique');
      expect(tela.text('valor'), r'Valor: R$ 1,50');
      expect(tela.has('aviso'), isFalse);

      await tela.fire(tela.byId('mais'), 'tap');
      await tela.fire(tela.byId('mais'), 'tap');
      expect(tela.text('rotulo'), '3 cliques');
      expect(tela.has('aviso'), isTrue);

      await tela.fire(tela.byId('menos'), 'tap');
      expect(tela.read('contador'), 2);
      expect(tela.has('aviso'), isFalse);
      expect(tela.errors, isEmpty);
    });

    test('tarefas adiciona, não adiciona vazia, marca e remove', () async {
      final tela = Tela.of(tarefas.screen);
      expect(tela.text('resumo'), '2 pendente(s)');

      await tela.fire(tela.byId('adicionar'), 'tap');
      expect(tela.toasts, ['Digite um título']);
      expect((tela.read('tarefas')! as List).length, 3);

      tela.write(tela.byId('nova'), '  Escrever testes ');
      await tela.fire(tela.byId('nova'), 'submit');
      final lista = tela.read('tarefas')! as List;
      expect(lista.length, 4);
      expect(lista.last, {
        'id': 4,
        'titulo': 'Escrever testes',
        'feita': false,
      });
      expect(tela.read('nova'), '');
      expect(tela.read('proximoId'), 5);
      expect(tela.text('resumo'), '3 pendente(s)');

      final caixas = tela.all((node) => node.type == 'checkbox');
      expect(caixas, hasLength(4));
      tela.write(caixas[1], true);
      expect(tela.read('tarefas[1].feita'), isTrue);
      expect(tela.text('resumo'), '2 pendente(s)');

      final lixeiras = tela.all((node) => node.type == 'gestureDetector');
      await tela.fire(lixeiras[2], 'tap');
      expect(
        [for (final t in tela.read('tarefas')! as List) (t as Map)['id']],
        [1, 2, 4],
      );

      for (final caixa in tela.all((node) => node.type == 'checkbox')) {
        tela.write(caixa, true);
      }
      expect(tela.text('resumo'), 'Tudo feito');
      for (var i = 0; i < 3; i++) {
        await tela.fire(
          tela.all((node) => node.type == 'gestureDetector').first,
          'tap',
        );
      }
      expect(tela.text('resumo'), 'Nenhuma tarefa');
      expect(tela.errors, isEmpty);
    });

    test('ofertas alterna e recalcula o resumo', () {
      final tela = Tela.of(ofertas.screen);
      expect(tela.text('resumo'), '1 de 2 ativa(s)');
      final caixas = tela.all((node) => node.type == 'container');
      expect(
        [
          for (final c in caixas)
            (tela.prop(c, 'decoration')! as Map)['color'] ??
                tela.prop(c, 'color'),
        ],
        ['#F5F5F5', '#E8F5E9'],
      );
      final chaves = tela.all((node) => node.type == 'switch');
      tela.write(chaves[0], true);
      expect(tela.read('ofertas[0].ativa'), isTrue);
      expect(tela.text('resumo'), '2 de 2 ativa(s)');
      tela.write(chaves[1], false);
      tela.write(chaves[0], false);
      expect(tela.text('resumo'), '0 de 2 ativa(s)');
      expect(tela.errors, isEmpty);
    });

    test('home saúda pelo env e navega pelo cartão', () async {
      final anonima = Tela.of(home.screen);
      expect(anonima.text('saudacao'), 'Olá, visitante');
      final tela = Tela.of(
        home.screen,
        env: {
          'usuario': {'nome': 'Ana'},
        },
      );
      expect(tela.text('saudacao'), 'Olá, Ana');
      final cartoes = tela.all((node) => node.type == 'exemplo.cartao');
      expect(
        [for (final c in cartoes) tela.prop(c, 'titulo')],
        ['Contador', 'Tarefas'],
      );
      await tela.fire(cartoes[1], 'tap');
      expect(tela.navigations, ['exemplo/tarefas']);
      expect(tela.prop(tela.byId('ofertas'), 'source'), 'ofertas/destaque');
      expect(tela.errors, isEmpty);
    });
  });
}
