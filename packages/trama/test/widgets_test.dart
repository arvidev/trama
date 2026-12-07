// These tests check the JSON of each widget, so their ForEach has no key on
// purpose.
// ignore_for_file: trama_lint/missing_foreach_key

import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/trama.dart'
    show Severity, TramaDocument, basicCatalog, tramaValidate;
import 'package:trama/widgets.dart';

final texto = state('texto', 'olá');
final marcado = state('marcado', false);
final numero = state('numero', 2);
final itens = state<List<Object?>>('itens', []);

Map<String, Object?> _json(Widget widget) =>
    Screen(id: 'teste/widgets', build: () => widget).toJson();

Map<String, Object?> _root(Widget widget) =>
    _json(widget)['root']! as Map<String, Object?>;

void main() {
  final widgets = <String, Widget Function()>{
    'Text': () => Text(
      texto,
      style: const TextStyle.token(
        'titleMedium',
        fontWeight: FontWeight.w600,
        color: Color(0x80FF0000),
      ),
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    ),
    'Column': () => Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [Text(texto)],
    ),
    'Row': () => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Expanded(flex: 2, child: Text(texto)),
        const Text('b'),
      ],
    ),
    'Stack': () => const Stack(
      alignment: AlignmentDirectional.bottomEnd,
      fit: StackFit.expand,
      children: [Text('a'), Text('b')],
    ),
    'Container': () => const Container(
      padding: EdgeInsets.all(16),
      margin: EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFFCCCCCC), width: 2),
        boxShadow: [
          BoxShadow(color: Color(0x33000000), offset: [0, 2], blurRadius: 4),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Text('card'),
    ),
    'Padding': () =>
        const Padding(padding: EdgeInsets.all(4), child: Text('x')),
    'SizedBox': () => const SizedBox(height: 16),
    'SizedBox.square': () =>
        const SizedBox.square(dimension: 40, child: Text('x')),
    'SizedBox.expand': () => const SizedBox.expand(child: Text('x')),
    'Center': () => const Center(widthFactor: 2, child: Text('x')),
    'SingleChildScrollView': () => const SingleChildScrollView(
      key: Key('page'),
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.all(8),
      child: Text('x'),
    ),
    'ListView': () => ListView(
      key: const Key('lista'),
      padding: const EdgeInsets.all(8),
      shrinkWrap: true,
      separatorBuilder: (context, index) => const Divider(height: 1),
      children: [ForEach(itens, (item) => Text('${item['nome']}'))],
    ),
    'GestureDetector': () => GestureDetector(
      onTap: Do.set(marcado, true),
      onLongPress: Do.set(marcado, false),
      behavior: HitTestBehavior.opaque,
      child: const Text('x'),
    ),
    'Semantics': () => const Semantics(
      label: 'Fechar',
      button: true,
      child: Icon(Icons.close),
    ),
    'Image.network': () => Image.network(
      'https://cdn.example.com/p.png',
      fit: BoxFit.cover,
      semanticLabel: 'Café',
      loadingBuilder: (context, child, loadingProgress) => Visibility(
        visible: loadingProgress.eq(null),
        child: child,
      ),
      errorBuilder: (context, error, stackTrace) => Text('$error'),
    ),
    'Image.asset': () => const Image.asset('images/logo.png', height: 40),
    'Icon': () => const Icon(Icons.shopping_cart, size: 20),
    'FilledButton': () => FilledButton(
      enabled: marcado,
      onPressed: Do.set(numero, numero + 1),
      child: const Text('+'),
    ),
    'FilledButton.icon': () => FilledButton.icon(
      onPressed: Do.set(numero, 0),
      icon: const Icon(Icons.refresh),
      label: const Text('Zerar'),
    ),
    'FilledButton.tonal': () => FilledButton.tonal(
      onPressed: Do.set(numero, 0),
      child: const Text('x'),
    ),
    'OutlinedButton': () =>
        OutlinedButton(onPressed: Do.set(numero, 0), child: const Text('x')),
    'TextButton.icon': () => TextButton.icon(
      onPressed: Do.set(numero, 0),
      icon: const Icon(Icons.add),
      label: const Text('x'),
    ),
    'TextField': () => TextField(
      key: const Key('campo'),
      bind: texto,
      keyboardType: TextInputType.emailAddress,
      obscureText: false,
      decoration: InputDecoration(
        labelText: 'E-mail',
        errorText: when(texto.contains('@'), null, 'inválido'),
        prefixIcon: const Icon(Icons.mail),
      ),
      onChanged: Do.set(marcado, true),
      onSubmitted: Do.method(const Key('campo'), 'unfocus'),
    ),
    'Checkbox': () => Checkbox(bind: marcado, semanticLabel: 'Aceito'),
    'Switch': () => Switch(bind: marcado, onChanged: Do.set(numero, 1)),
    'Divider': () =>
        const Divider(height: 1, thickness: 1, color: Color(0xFFCCCCCC)),
    'CircularProgressIndicator': () => const CircularProgressIndicator(
      value: 0.5,
      semanticsLabel: 'Carregando',
    ),
    'LinearProgressIndicator': () =>
        LinearProgressIndicator(value: numero / 10),
    'Align': () => const Align(
      alignment: AlignmentDirectional.bottomEnd,
      widthFactor: 2,
      child: Text('x'),
    ),
    'AspectRatio': () => const AspectRatio(aspectRatio: 1.5, child: Text('x')),
    'ClipOval': () => const ClipOval(clipBehavior: Clip.hardEdge),
    'ClipRRect': () => const ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Text('x'),
    ),
    'ConstrainedBox': () => const ConstrainedBox(
      constraints: {'maxWidth': 200},
      child: Text('x'),
    ),
    'DecoratedBox': () => const DecoratedBox(
      decoration: BoxDecoration(color: Color(0xFFEEEEEE)),
      position: DecorationPosition.foreground,
    ),
    'FittedBox': () => const FittedBox(fit: BoxFit.scaleDown, child: Text('x')),
    'Flexible': () => const Row(
      children: [
        Flexible(fit: FlexFit.tight, child: Text('x')),
        Spacer(),
      ],
    ),
    'FractionallySizedBox': () =>
        const FractionallySizedBox(widthFactor: 0.5, child: Text('x')),
    'IndexedStack': () => IndexedStack(
      index: numero,
      sizing: StackFit.expand,
      children: const [Text('a'), Text('b')],
    ),
    'LayoutBuilder': () => LayoutBuilder(
      builder: (context, constraints) =>
          Text('${constraints['maxWidth']}', maxLines: 1),
    ),
    'Opacity': () => const Opacity(opacity: 0.5, child: Text('x')),
    'Positioned': () => const Stack(
      children: [
        Positioned(top: 8, right: 8, child: Text('a')),
        Positioned.fill(child: Text('b')),
        Positioned.fromRect(rect: [0, 0, 10, 10], child: Text('c')),
        Positioned.directional(
          textDirection: TextDirection.rtl,
          start: 4,
          child: Text('d'),
        ),
      ],
    ),
    'SafeArea': () => const SafeArea(bottom: false, child: Text('x')),
    'Transform': () => const Column(
      children: [
        Transform.rotate(angle: 0.1, child: Text('a')),
        Transform.translate(offset: [4, 0], child: Text('b')),
        Transform.scale(scale: 2, child: Text('c')),
        Transform.flip(flipX: true, child: Text('d')),
        Transform(
          transform: [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1],
          child: Text('e'),
        ),
      ],
    ),
    'Visibility.maintain': () =>
        Visibility.maintain(visible: marcado, child: const Text('x')),
    'Wrap': () => const Wrap(
      spacing: 8,
      runSpacing: 4,
      alignment: WrapAlignment.center,
      children: [Text('a'), Text('b')],
    ),
    'Text.rich': () => Text.rich(
      TextSpan(
        text: 'Leia ',
        children: [
          TextSpan(
            text: 'os termos',
            style: const TextStyle(fontWeight: FontWeight.w600),
            onTap: Do.set(marcado, true),
          ),
        ],
      ),
      textScaler: 1.2,
      maxLines: 2,
    ),
    'Image.memory': () => const Image.memory('iVBORw0KGgo=', width: 10),
    'CustomScrollView': () => CustomScrollView(
      key: const Key('feed'),
      physics: 'bouncing',
      slivers: [
        const SliverToBoxAdapter(child: Text('topo')),
        SliverPadding(
          padding: const EdgeInsets.all(8),
          sliver: SliverList(
            children: [ForEach(itens, (item) => Text('${item['nome']}'))],
          ),
        ),
        SliverGrid.count(
          crossAxisCount: 2,
          children: [ForEach(itens, (item) => Text('${item['nome']}'))],
        ),
      ],
    ),
    'Dismissible': () => Dismissible(
      key: const Key('pedido'),
      direction: DismissDirection.endToStart,
      confirmDismiss: Do.returns(true),
      onDismissed: Do.set(marcado, true),
      background: const Text('apagar'),
      child: const Text('x'),
    ),
    'GridView.extent': () => GridView.extent(
      maxCrossAxisExtent: 180,
      children: [ForEach(itens, (item) => Text('${item['nome']}'))],
    ),
    'GridView': () => const GridView(
      gridDelegate: {'crossAxisCount': 2},
      children: [Text('a')],
    ),
    'PageView': () => PageView(
      key: const Key('paginas'),
      bind: numero,
      onPageChanged: Do.set(texto, 'mudou'),
      children: const [Text('a'), Text('b')],
    ),
    'AnimatedContainer': () => AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      height: when(marcado, 200, 100),
      onEnd: Do.set(numero, 0),
    ),
    'AnimatedCrossFade': () => AnimatedCrossFade(
      duration: const Duration(milliseconds: 200),
      crossFadeState: when(
        marcado,
        CrossFadeState.showSecond,
        CrossFadeState.showFirst,
      ),
      firstChild: const Text('a'),
      secondChild: const Text('b'),
    ),
    'AnimatedOpacity': () => AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: when(marcado, 1, 0),
      child: const Text('x'),
    ),
    'AnimatedSize': () => const AnimatedSize(
      duration: Duration(milliseconds: 200),
      child: Text('x'),
    ),
    'AnimatedSwitcher': () => AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: Visibility(visible: marcado, child: const Text('x')),
    ),
    'Hero': () => const Hero(tag: 'produto', child: Text('x')),
    'PopScope': () => PopScope(
      canPop: marcado.not(),
      onPopInvokedWithResult: Do.set(numero, 1),
      child: const Text('x'),
    ),
    'RadioGroup': () => RadioGroup(bind: texto, child: const Text('x')),
    'Defer': () => Defer(
      source: 'ofertas/destaque',
      params: {'n': numero, 'fixo': 1},
      placeholder: const Text('...'),
      error: const Text('erro'),
    ),
  };

  group('DSL com os construtores do Flutter', () {
    widgets.forEach((name, widget) {
      test('$name passa por parse e tramaValidate', () {
        final json = _json(Column(children: [widget()]));
        final document = TramaDocument.parse(
          jsonDecode(jsonEncode(json)) as Object,
        );
        expect(tramaValidate(document, basicCatalog), isEmpty);
      });
    });
  });

  group('JSON gerado', () {
    test('Text: data, style como mapa de TextStyle e enums pelo nome', () {
      expect(_root(widgets['Text']!()), {
        'type': 'text',
        'data': {r'$': 'texto'},
        'style': {
          'theme': 'titleMedium',
          'color': '#80FF0000',
          'fontWeight': 'w600',
        },
        'textAlign': 'center',
        'overflow': 'ellipsis',
        'maxLines': 2,
      });
      expect(_root(const Text('x', style: TextStyle.token('bodyLarge'))), {
        'type': 'text',
        'data': 'x',
        'style': 'bodyLarge',
      });
    });

    test('Container: decoration vira mapa de BoxDecoration', () {
      expect(_root(widgets['Container']!()), {
        'type': 'container',
        'alignment': 'center',
        'padding': 16,
        'decoration': {
          'color': '#F5F5F5',
          'border': {'color': '#CCCCCC', 'width': 2},
          'borderRadius': 12,
          'boxShadow': [
            {
              'color': '#33000000',
              'offset': [0, 2],
              'blurRadius': 4,
            },
          ],
        },
        'margin': [8, 0],
        'clipBehavior': 'antiAlias',
        'children': [
          {'type': 'text', 'data': 'card'},
        ],
      });
    });

    test('variantes: construtor nomeado vira "variant"', () {
      expect(_root(widgets['FilledButton.icon']!())['variant'], 'icon');
      expect(_root(widgets['FilledButton.icon']!())['slots'], {
        'icon': {'type': 'icon', 'icon': 'refresh'},
        'label': {'type': 'text', 'data': 'Zerar'},
      });
      expect(_root(widgets['SizedBox.square']!()), {
        'type': 'sizedBox',
        'variant': 'square',
        'dimension': 40,
        'children': [
          {'type': 'text', 'data': 'x'},
        ],
      });
      expect(_root(widgets['Image.asset']!()), {
        'type': 'image',
        'variant': 'asset',
        'name': 'images/logo.png',
        'height': 40,
      });
    });

    test('eventos sem "on": onPressed vira pressed', () {
      final button = _root(widgets['FilledButton']!());
      expect(button['type'], 'filledButton');
      expect(button['enabled'], {r'$': 'marcado'});
      expect((button['on']! as Map).keys, ['pressed']);
    });

    test('builders viram modelos com locais e builderChild', () {
      final image = _root(widgets['Image.network']!());
      expect(image['variant'], 'network');
      expect(image['src'], 'https://cdn.example.com/p.png');
      final slots = image['slots']! as Map;
      expect(slots['error'], {
        'type': 'text',
        'data': {r'$': r"'${error}'"},
      });
      expect(slots['loading'], {
        'type': 'builderChild',
        'if': 'loadingProgress == null',
      });
      final loading = _root(
        Image.network(
          'https://cdn.example.com/p.png',
          loadingBuilder: (context, child, progress) => Visibility(
            visible: progress.eq(null),
            child: child,
            replacement: const CircularProgressIndicator(),
          ),
        ),
      );
      expect((loading['slots']! as Map)['loading'], {
        'type': 'visibility',
        'visible': {r'$': 'loadingProgress == null'},
        'slots': {
          'replacement': {'type': 'circularProgressIndicator'},
        },
        'children': [
          {'type': 'builderChild'},
        ],
      });
      final list = _root(widgets['ListView']!());
      expect((list['slots']! as Map)['separator'], {
        'type': 'divider',
        'height': 1,
      });
    });

    test('InputDecoration: texto no mapa, widgets nos slots', () {
      final field = _root(widgets['TextField']!());
      expect(field['bind'], 'texto');
      expect(field['keyboardType'], 'emailAddress');
      expect(field['decoration'], {
        'labelText': 'E-mail',
        'errorText': {r'$': "contains(texto, '@') ? null : 'inválido'"},
      });
      expect(field['slots'], {
        'prefixIcon': {'type': 'icon', 'icon': 'mail'},
      });
      expect((field['on']! as Map)['submitted'], [
        {'do': 'unfocus', 'target': 'campo'},
      ]);
    });

    test('Do.method gera passo com target, com Duration e Curve', () {
      final json = _root(
        Column(
          children: [
            const ListView(key: Key('lista')),
            FilledButton(
              onPressed: Do.method(const Key('lista'), 'animateTo', {
                'offset': 0,
                'duration': const Duration(milliseconds: 300),
                'curve': Curves.easeOut,
              }),
              child: const Text('topo'),
            ),
          ],
        ),
      );
      final button = (json['children']! as List)[1] as Map;
      expect((button['on']! as Map)['pressed'], [
        {
          'do': 'animateTo',
          'target': 'lista',
          'offset': 0,
          'duration': 300,
          'curve': 'easeOut',
        },
      ]);
      final document = TramaDocument.parse(
        _json(
          Column(
            children: [
              const ListView(key: Key('lista')),
              FilledButton(
                onPressed: Do.method(const Key('lista'), 'animateTo', {
                  'offset': 0,
                  'duration': const Duration(milliseconds: 300),
                  'curve': Curves.easeOut,
                }),
                child: const Text('topo'),
              ),
            ],
          ),
        ),
      );
      expect(tramaValidate(document, basicCatalog), isEmpty);
    });

    test('tipos de valor aceitam .dynamic e constantes como ramos de when', () {
      final node = _root(
        Text(
          'a',
          textAlign: .dynamic(when(marcado, TextAlign.center, TextAlign.end)),
          style: TextStyle(
            color: .dynamic(
              when(marcado, const Color(0xFF000000), const Color(0x00000000)),
            ),
            fontWeight: .dynamic(
              when(marcado, FontWeight.bold, FontWeight.w300),
            ),
          ),
        ),
      );
      expect(node['textAlign'], {r'$': "marcado ? 'center' : 'end'"});
      expect(node['style'], {
        'color': {r'$': "marcado ? '#000000' : '#00000000'"},
        'fontWeight': {r'$': "marcado ? 'bold' : 'w300'"},
      });
      expect(
        _root(Padding(padding: .dynamic(numero * 2)))['padding'],
        {r'$': 'numero * 2'},
      );
    });
  });

  group('bloco 2: JSON gerado', () {
    test('Visibility simples vira if; com maintain vira nó', () {
      final column = _root(
        Column(
          children: [
            Visibility(visible: marcado, child: const Text('a')),
            Visibility(
              visible: marcado,
              maintainState: true,
              child: const Text('b'),
            ),
          ],
        ),
      );
      final children = column['children']! as List;
      expect(children[0], {'type': 'text', 'if': 'marcado', 'data': 'a'});
      expect(children[1], {
        'type': 'visibility',
        'visible': {r'$': 'marcado'},
        'maintainState': true,
        'children': [
          {'type': 'text', 'data': 'b'},
        ],
      });
    });

    test('LayoutBuilder, Text.rich, Dismissible e PageView', () {
      expect(_root(widgets['LayoutBuilder']!()), {
        'type': 'layoutBuilder',
        'children': [
          {
            'type': 'text',
            'data': {r'$': r"'${constraints.maxWidth}'"},
            'maxLines': 1,
          },
        ],
      });
      final rich = _root(widgets['Text.rich']!());
      expect(rich['variant'], 'rich');
      expect(rich['textScaler'], 1.2);
      final span = (rich['slots']! as Map)['textSpan']! as Map;
      expect(span['type'], 'textSpan');
      expect(((span['children']! as List).single as Map)['on'], {
        'tap': [
          {'do': 'set', 'path': 'marcado', 'value': true},
        ],
      });
      final dismissible = _root(widgets['Dismissible']!());
      expect(dismissible['id'], 'pedido');
      expect(dismissible['direction'], 'endToStart');
      expect((dismissible['on']! as Map)['confirmDismiss'], [
        {'do': 'return', 'value': true},
      ]);
      final pages = _root(widgets['PageView']!());
      expect(pages['bind'], 'numero');
      expect((pages['on']! as Map).keys, ['pageChanged']);
    });

    test('enums gerados aceitam expressão', () {
      final fade = _root(widgets['AnimatedCrossFade']!());
      expect(fade['crossFadeState'], {
        r'$': "marcado ? 'showSecond' : 'showFirst'",
      });
      expect(fade['duration'], 200);
    });
  });

  group('o que o Flutter recusa, a DSL recusa', () {
    test('Container com color e decoration', () {
      expect(
        () => _json(
          const Container(
            color: Color(0xFF000000),
            decoration: BoxDecoration(),
          ),
        ),
        throwsA(isA<AuthorException>()),
      );
    });

    test('Expanded fora de Row ou Column', () {
      expect(
        () => _json(ListView(children: [Expanded(child: Text(texto))])),
        throwsA(
          isA<AuthorException>().having(
            (e) => e.message,
            'message',
            contains('must be a child of "column" or "row"'),
          ),
        ),
      );
    });
  });

  group('bloco 5: DSL do Material', () {
    final aba = state('aba', 0);
    final aberto = state('aberto', false);
    final material = <String, Widget Function()>{
      'Scaffold': () => Scaffold(
        key: const Key('pagina'),
        appBar: AppBar(
          title: const Text('Pedidos'),
          centerTitle: true,
          actions: [
            const Tooltip(message: 'Buscar', child: Icon(Icons.search)),
          ],
          bottom: TabBar(
            bind: aba,
            tabs: const [
              Tab(text: 'Abertos'),
              Tab(text: 'Feitos'),
            ],
          ),
          iconTheme: const {'color': '#FFFFFF', 'size': 20},
          systemOverlayStyle: 'light',
        ),
        body: TabBarView(
          bind: aba,
          children: const [Text('a'), Text('b')],
        ),
        drawer: NavigationDrawer(
          bind: aba,
          children: const [
            NavigationDrawerDestination(
              icon: Icon(Icons.inbox),
              label: Text('Caixa'),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          bind: aba,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'Início'),
            NavigationDestination(icon: Icon(Icons.person), label: 'Perfil'),
          ],
        ),
        floatingActionButtonLocation: 'centerDocked',
        persistentFooterButtons: const [Text('rodapé')],
        onDrawerChanged: Do.set(aberto, true),
      ),
      'BottomNavigationBar': () => BottomNavigationBar(
        bind: aba,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Início'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
      'CustomScrollView com SliverAppBar.large': () => const CustomScrollView(
        slivers: [
          SliverAppBar.large(title: Text('Título'), expandedHeight: 200),
        ],
      ),
      'DefaultTabController': () => DefaultTabController(
        key: const Key('abas'),
        length: 2,
        child: Column(
          children: [
            const TabBar.secondary(
              tabs: [
                Tab(text: 'a'),
                Tab(text: 'b'),
              ],
            ),
            FilledButton(
              onPressed: Do.method(const Key('abas'), 'animateTo', {
                'value': 1,
              }),
              child: const Text('ir'),
            ),
          ],
        ),
      ),
      'Card e ListTile': () => Card.outlined(
        child: ListTile(
          title: const Text('Pedido 42'),
          trailing: const Icon(Icons.chevron_right),
          visualDensity: 'compact',
          onTap: Do.set(aberto, true),
        ),
      ),
      'ExpansionTile': () => ExpansionTile(
        bind: aberto,
        title: const Text('Como pagar?'),
        expansionAnimationStyle: 'noAnimation',
        children: const [Text('Com cartão.')],
      ),
      'InkWell e dividers': () => InkWell(
        onTap: Do.set(aberto, true),
        child: const Column(
          children: [
            Divider(),
            SizedBox(height: 20, child: VerticalDivider()),
          ],
        ),
      ),
      'SelectableText.rich': () => const SelectableText.rich(
        TextSpan(
          text: 'PIX ',
          children: [TextSpan(text: '1234')],
        ),
      ),
      'Drawer e DrawerHeader': () => const Drawer(
        child: DrawerHeader(child: Text('Menu')),
      ),
      'BottomAppBar e botões': () => BottomAppBar(
        shape: 'circularNotchedRectangle',
        child: Row(
          children: [
            BackButton(onPressed: Do.pop()),
            const CloseButton(),
          ],
        ),
      ),
      'RefreshIndicator': () => RefreshIndicator(
        onRefresh: Do.set(aberto, false),
        child: const ListView(children: [Text('a')]),
      ),
      'progresso': () => const Column(
        children: [
          CircularProgressIndicator(strokeCap: StrokeCap.round),
          LinearProgressIndicator(value: 0.5, trackGap: 4),
        ],
      ),
      'SimpleDialog': () => SimpleDialog(
        title: const Text('Tamanho'),
        children: [
          SimpleDialogOption(onPressed: Do.pop('M'), child: const Text('M')),
        ],
      ),
      'Dialog.fullscreen': () => const Dialog.fullscreen(child: Text('x')),
    };

    material.forEach((name, widget) {
      test('$name passa por parse e tramaValidate', () {
        final json = _json(Column(children: [widget()]));
        final document = TramaDocument.parse(
          jsonDecode(jsonEncode(json)) as Object,
        );
        expect(tramaValidate(document, basicCatalog), isEmpty);
      });
    });

    test('Scaffold: slots, listas, bind e props do Flutter', () {
      final scaffold = _root(material['Scaffold']!());
      expect(scaffold['type'], 'scaffold');
      expect(scaffold['id'], 'pagina');
      expect(scaffold['floatingActionButtonLocation'], 'centerDocked');
      final slots = scaffold['slots']! as Map;
      final appBar = slots['appBar']! as Map;
      expect(appBar['iconTheme'], {'color': '#FFFFFF', 'size': 20});
      final appBarSlots = appBar['slots']! as Map;
      expect(appBarSlots['actions'], [
        {
          'type': 'tooltip',
          'message': 'Buscar',
          'children': [
            {'type': 'icon', 'icon': 'search'},
          ],
        },
      ]);
      expect((appBarSlots['bottom']! as Map)['bind'], 'aba');
      expect(slots['persistentFooterButtons'], [
        {'type': 'text', 'data': 'rodapé'},
      ]);
      expect((scaffold['on']! as Map).keys, ['drawerChanged']);
    });

    test('variantes do Material viram "variant"', () {
      expect(_root(material['Card e ListTile']!())['variant'], 'outlined');
      expect(
        ((_root(
                      material['CustomScrollView com SliverAppBar.large']!(),
                    )['children']!
                    as List)
                .single
            as Map)['variant'],
        'large',
      );
      expect(_root(material['Dialog.fullscreen']!())['variant'], 'fullscreen');
      expect(_root(material['SelectableText.rich']!())['variant'], 'rich');
    });

    test('Do.showDialog com builder gera o nó em child', () {
      final ok = local<bool?>('ok');
      final json = _root(
        TextButton(
          onPressed:
              Do.showDialog(
                builder: (context) => AlertDialog(
                  title: const Text('Excluir?'),
                  actions: [
                    TextButton(
                      onPressed: Do.pop(true),
                      child: const Text('Sim'),
                    ),
                  ],
                ),
                barrierDismissible: false,
                into: ok,
              ).then(
                Do.when(
                  ok,
                  then: Do.showSnackBar(const SnackBar(content: Text('Feito'))),
                ),
              ),
          child: const Text('Excluir'),
        ),
      );
      final steps = (json['on']! as Map)['pressed']! as List;
      final dialog = steps.first as Map;
      expect(dialog['do'], 'showDialog');
      expect(dialog['as'], 'ok');
      expect(dialog['barrierDismissible'], false);
      expect((dialog['child']! as Map)['type'], 'alertDialog');
      final when = steps.last as Map;
      expect(((when['then']! as List).single as Map)['child'], {
        'type': 'snackBar',
        'slots': {
          'content': {'type': 'text', 'data': 'Feito'},
        },
      });
    });

    test(
      'Do.showModalBottomSheet com tela, e as ações do ScaffoldMessenger',
      () {
        final filtros = Screen(
          id: 'loja/filtros',
          build: () => const Text('x'),
        );
        final json = _root(
          TextButton(
            onPressed: Do.all([
              Do.showModalBottomSheet(
                screen: filtros,
                isScrollControlled: true,
                shape: const {'type': 'roundedRectangle', 'borderRadius': 16},
              ),
              Do.hideCurrentSnackBar(),
              Do.removeCurrentSnackBar(),
              Do.clearSnackBars(),
            ]),
            child: const Text('Filtrar'),
          ),
        );
        expect((json['on']! as Map)['pressed'], [
          {
            'do': 'showModalBottomSheet',
            'screen': 'loja/filtros',
            'shape': {'type': 'roundedRectangle', 'borderRadius': 16},
            'isScrollControlled': true,
          },
          {'do': 'hideCurrentSnackBar'},
          {'do': 'removeCurrentSnackBar'},
          {'do': 'clearSnackBars'},
        ]);
      },
    );

    test('Do.showDialog recusa builder e child juntos, e nenhum conteúdo', () {
      expect(
        () => _root(
          TextButton(
            onPressed: Do.showDialog(
              builder: (context) => const Text('a'),
              child: const Text('b'),
            ),
            child: const Text('x'),
          ),
        ),
        throwsA(isA<AuthorException>()),
      );
      expect(
        () => _root(
          TextButton(onPressed: Do.showDialog(), child: const Text('x')),
        ),
        throwsA(isA<AuthorException>()),
      );
    });
  });

  group('bloco 6: DSL de botões, chips, seleção e campos', () {
    final escolha = state<Object?>('escolha', 'a');
    final periodo = state<List<Object?>>('periodo', ['dia']);
    final dia = state<String?>('dia', '2026-12-04');
    final campos = <String, Widget Function()>{
      'ElevatedButton.icon': () => ElevatedButton.icon(
        onPressed: Do.set(numero, 1),
        onHover: Do.set(marcado, true),
        isSelected: marcado,
        icon: const Icon(Icons.add),
        label: const Text('Novo'),
      ),
      'FloatingActionButton.extended': () => FloatingActionButton.extended(
        onPressed: Do.set(numero, 1),
        tooltip: 'Novo',
        icon: const Icon(Icons.add),
        label: const Text('Novo'),
      ),
      'IconButton.filledTonal': () => IconButton.filledTonal(
        onPressed: Do.set(numero, 1),
        isSelected: marcado,
        selectedIcon: const Icon(Icons.favorite),
        icon: const Icon(Icons.favorite_border),
      ),
      'PopupMenuButton': () => PopupMenuButton(
        bind: escolha,
        onSelected: Do.set(numero, 1),
        itemBuilder: (context) => [
          const PopupMenuItem(value: 'a', child: Text('A')),
          const PopupMenuDivider(),
          const PopupMenuItem(value: 'b', child: Text('B')),
        ],
      ),
      'SegmentedButton': () => SegmentedButton(
        bind: periodo,
        multiSelectionEnabled: true,
        segments: const [
          ButtonSegment(value: 'dia', label: Text('Dia')),
          ButtonSegment(value: 'semana', icon: Icon(Icons.today)),
        ],
      ),
      'Chips': () => Wrap(
        children: [
          ActionChip.elevated(
            label: const Text('Compartilhar'),
            onPressed: Do.set(numero, 1),
          ),
          Chip(label: const Text('Ana'), onDeleted: Do.set(numero, 0)),
          ChoiceChip(
            label: const Text('M'),
            selected: escolha.eq('M'),
            onSelected: Do.set(escolha, 'M'),
          ),
          FilterChip(bind: marcado, label: const Text('Abertos')),
          InputChip(
            bind: marcado,
            label: const Text('ana@example.com'),
            chipAnimationStyle: const {
              'enableAnimation': 'noAnimation',
            },
          ),
        ],
      ),
      'Seleção': () => RadioGroup(
        bind: escolha,
        child: Column(
          children: [
            const Radio(value: 'a'),
            const RadioListTile(value: 'b', title: Text('B')),
            Checkbox(bind: marcado),
            CheckboxListTile(bind: marcado, title: const Text('Aceito')),
            Slider(bind: numero, min: 0, max: 10, divisions: 10),
            Switch(
              bind: marcado,
              thumbIcon: const {'default': 'close', 'selected': 'check'},
            ),
            SwitchListTile(bind: marcado, title: const Text('Avisos')),
          ],
        ),
      ),
      'CalendarDatePicker': () => CalendarDatePicker(
        bind: dia,
        firstDate: '2026-01-01',
        lastDate: '2026-12-31',
        dayBuilder: (context, details) => Text(details['day']),
      ),
      'DropdownButton': () => DropdownButton(
        bind: escolha,
        hint: const Text('Escolha'),
        items: const [
          DropdownMenuItem(value: 'a', child: Text('A')),
          DropdownMenuItem(value: 'b', child: Text('B')),
        ],
        selectedItemBuilder: (context) => const [Text('a'), Text('b')],
      ),
      'DropdownMenu': () => DropdownMenu(
        bind: escolha,
        label: const Text('Cor'),
        menuStyle: const {'elevation': 2},
        inputDecorationTheme: const {'filled': true},
        dropdownMenuEntries: const [
          DropdownMenuEntry(value: 'a', label: 'Azul'),
          DropdownMenuEntry(value: 'b', label: 'Branco'),
        ],
      ),
      'TextField': () => TextField(
        bind: texto,
        decoration: const InputDecoration(labelText: 'CPF'),
        inputFormatters: const [
          {'type': 'digitsOnly'},
          {'type': 'lengthLimit', 'maxLength': 11},
        ],
        textAlignVertical: 'center',
        autofillHints: const ['email'],
        onTapOutside: Do.set(marcado, false),
      ),
    };

    campos.forEach((name, widget) {
      test('$name passa por parse e tramaValidate', () {
        final json = _json(Column(children: [widget()]));
        final document = TramaDocument.parse(
          jsonDecode(jsonEncode(json)) as Object,
        );
        expect(tramaValidate(document, basicCatalog), isEmpty);
      });
    });

    test('itemBuilder e selectedItemBuilder viram slots de lista', () {
      final popup = _root(campos['PopupMenuButton']!());
      expect(popup['bind'], 'escolha');
      final items = (popup['slots']! as Map)['items']! as List;
      expect(
        [for (final item in items) (item as Map)['type']],
        [
          'popupMenuItem',
          'popupMenuDivider',
          'popupMenuItem',
        ],
      );
      final dropdown = _root(campos['DropdownButton']!());
      final slots = dropdown['slots']! as Map;
      expect((slots['items']! as List).first, {
        'type': 'dropdownMenuItem',
        'value': 'a',
        'children': [
          {'type': 'text', 'data': 'A'},
        ],
      });
      expect(slots['selectedItems'], hasLength(2));
    });

    test('nós de configuração e variantes', () {
      final segmented = _root(campos['SegmentedButton']!());
      expect(segmented['bind'], 'periodo');
      expect((segmented['slots']! as Map)['segments'], [
        {
          'type': 'buttonSegment',
          'value': 'dia',
          'slots': {
            'label': {'type': 'text', 'data': 'Dia'},
          },
        },
        {
          'type': 'buttonSegment',
          'value': 'semana',
          'slots': {
            'icon': {'type': 'icon', 'icon': 'today'},
          },
        },
      ]);
      expect(_root(campos['ElevatedButton.icon']!())['variant'], 'icon');
      expect(
        _root(campos['FloatingActionButton.extended']!())['variant'],
        'extended',
      );
      final menu = _root(campos['DropdownMenu']!());
      expect(menu['menuStyle'], {'elevation': 2});
      expect(
        ((menu['slots']! as Map)['dropdownMenuEntries']! as List).first,
        {'type': 'dropdownMenuEntry', 'value': 'a', 'label': 'Azul'},
      );
    });

    test('dayBuilder vira modelo com o local details', () {
      final picker = _root(campos['CalendarDatePicker']!());
      expect(picker['bind'], 'dia');
      expect(picker['firstDate'], '2026-01-01');
      expect((picker['slots']! as Map)['day'], {
        'type': 'text',
        'data': {r'$': 'details.day'},
      });
    });

    test('funções que respondem na hora viram expressões com locais', () {
      final picker = _root(
        CalendarDatePicker(
          firstDate: '2026-01-01',
          lastDate: '2026-12-31',
          selectableDayPredicate: (day) => day.neq('2026-12-25'),
        ),
      );
      expect(picker['selectableDayPredicate'], {
        r'$': "day != '2026-12-25'",
      });
      final slider = _root(
        Slider(
          bind: numero,
          semanticFormatterCallback: (value) => concat([value, ' %']),
        ),
      );
      expect(slider['semanticFormatterCallback'], isA<Map<Object?, Object?>>());
      final menu = _root(
        DropdownMenu(
          bind: escolha,
          enableFilter: true,
          searchCallback: (entries, query) => lit(0),
          dropdownMenuEntries: const [
            DropdownMenuEntry(value: 'a', label: 'A'),
          ],
        ),
      );
      expect(menu['searchCallback'], {r'$': '0'});
      final document = TramaDocument.parse(
        jsonDecode(
          jsonEncode(
            _json(
              Column(
                children: [
                  CalendarDatePicker(
                    firstDate: '2026-01-01',
                    lastDate: '2026-12-31',
                    selectableDayPredicate: (day) => day.neq(dia),
                  ),
                  Slider(
                    bind: numero,
                    semanticFormatterCallback: (value) => concat([value, ' %']),
                  ),
                ],
              ),
            ),
          ),
        ) as Object,
      );
      expect(tramaValidate(document, basicCatalog), isEmpty);
    });

    test('TextField: formatadores, dicas e eventos novos', () {
      final field = _root(campos['TextField']!());
      expect(field['inputFormatters'], [
        {'type': 'digitsOnly'},
        {'type': 'lengthLimit', 'maxLength': 11},
      ]);
      expect(field['autofillHints'], ['email']);
      expect((field['on']! as Map).keys, ['tapOutside']);
    });

    test('Do.showDatePicker, showDateRangePicker e showTimePicker', () {
      final escolhido = local<String?>('escolhido');
      final json = _root(
        TextButton(
          onPressed: Do.showDatePicker(
            firstDate: '2026-01-01',
            lastDate: '2026-12-31',
            initialDate: dia,
            initialEntryMode: 'input',
            into: escolhido,
          ).then(Do.set(dia, escolhido)),
          onLongPress: Do.showTimePicker(initialTime: '08:30'),
          child: const Text('Data'),
        ),
      );
      final pressed = (json['on']! as Map)['pressed']! as List;
      expect(pressed.first, {
        'do': 'showDatePicker',
        'firstDate': '2026-01-01',
        'lastDate': '2026-12-31',
        'initialDate': {r'$': 'dia'},
        'initialEntryMode': 'input',
        'as': 'escolhido',
      });
      expect((json['on']! as Map)['longPress'], [
        {'do': 'showTimePicker', 'initialTime': '08:30'},
      ]);
      final range = _root(
        TextButton(
          onPressed: Do.showDateRangePicker(
            firstDate: '2026-01-01',
            lastDate: '2026-12-31',
            initialDateRange: const {
              'start': '2026-12-01',
              'end': '2026-12-04',
            },
          ),
          child: const Text('Período'),
        ),
      );
      expect(((range['on']! as Map)['pressed']! as List).single, {
        'do': 'showDateRangePicker',
        'firstDate': '2026-01-01',
        'lastDate': '2026-12-31',
        'initialDateRange': {'start': '2026-12-01', 'end': '2026-12-04'},
      });
      expect(
        () => _root(
          TextButton(
            onPressed: Do.showTimePicker(initialTime: '8h'),
            child: const Text('x'),
          ),
        ),
        throwsA(anything),
      );
    });

    test('selectableDayPredicate dos pickers é expressão sobre as locais', () {
      final json = _root(
        TextButton(
          onPressed: Do.showDatePicker(
            firstDate: '2026-01-01',
            lastDate: '2026-12-31',
            selectableDayPredicate: (day) => day.neq('2026-12-25'),
          ),
          onLongPress: Do.showDateRangePicker(
            firstDate: '2026-01-01',
            lastDate: '2026-12-31',
            selectableDayPredicate: (day, start, end) =>
                start.eq(null).or(day.neq(start)),
          ),
          child: const Text('Data'),
        ),
      );
      final on = json['on']! as Map;
      expect(
        ((on['pressed']! as List).single as Map)['selectableDayPredicate'],
        {
          r'$': "day != '2026-12-25'",
        },
      );
      expect(
        ((on['longPress']! as List).single as Map)['selectableDayPredicate'],
        {r'$': 'selectedStartDay == null || day != selectedStartDay'},
      );
      final document = TramaDocument.parse(
        Screen(
          id: 'teste/datas',
          build: () => TextButton(
            onPressed: Do.showDatePicker(
              firstDate: '2026-01-01',
              lastDate: '2026-12-31',
              selectableDayPredicate: (day) => day.neq('2026-12-25'),
            ),
            child: const Text('Data'),
          ),
        ).toJson(),
      );
      expect(
        tramaValidate(document, basicCatalog).where(
          (issue) => issue.severity == Severity.error,
        ),
        isEmpty,
      );
    });

    test('Do.showAdaptiveDialog com AlertDialog.adaptive', () {
      final ok = local<bool?>('ok');
      final json = _root(
        TextButton(
          onPressed: Do.showAdaptiveDialog(
            builder: (context) => AlertDialog.adaptive(
              title: const Text('Excluir?'),
              insetAnimationDuration: const Duration(milliseconds: 50),
              actions: [
                TextButton(onPressed: Do.pop(true), child: const Text('Sim')),
              ],
            ),
            barrierDismissible: true,
            into: ok,
          ),
          child: const Text('Excluir'),
        ),
      );
      final step = ((json['on']! as Map)['pressed']! as List).single as Map;
      expect(step['do'], 'showAdaptiveDialog');
      expect(step['barrierDismissible'], true);
      expect(step['as'], 'ok');
      final child = step['child']! as Map;
      expect(child['type'], 'alertDialog');
      expect(child['variant'], 'adaptive');
      expect(child['insetAnimationDuration'], 50);
    });

    test('variante adaptive dos controles e do progresso', () {
      final json = _root(
        Column(
          children: [
            Switch.adaptive(bind: marcado, applyCupertinoTheme: true),
            Checkbox.adaptive(bind: marcado),
            Slider.adaptive(bind: numero, max: 10),
            RadioGroup(
              bind: texto,
              child: const Radio.adaptive(
                value: 'a',
                useCupertinoCheckmarkStyle: true,
              ),
            ),
            SwitchListTile.adaptive(bind: marcado, title: const Text('A')),
            CheckboxListTile.adaptive(bind: marcado),
            RadioGroup(
              bind: texto,
              child: const RadioListTile.adaptive(value: 'b'),
            ),
            const CircularProgressIndicator.adaptive(),
            RefreshIndicator.adaptive(
              onRefresh: Do.set(marcado, true),
              child: const ListView(),
            ),
          ],
        ),
      );
      final children = [
        for (final child
            in (json['children']! as List).cast<Map<String, Object?>>())
          child['type'] == 'radioGroup'
              ? (child['children']! as List).single as Map<String, Object?>
              : child,
      ];
      expect(
        [for (final child in children) child['variant']],
        [
          for (final _ in children) 'adaptive',
        ],
      );
      expect(children.first, {
        'type': 'switch',
        'variant': 'adaptive',
        'applyCupertinoTheme': true,
        'bind': 'marcado',
      });
      expect(children[3]['useCupertinoCheckmarkStyle'], true);
    });
  });

  group('bloco 7: DSL dos formulários', () {
    final email = state('email', '');
    final tamanho = state<Object?>('tamanho', null);
    final cor = state<Object?>('cor', null);
    final nascimento = state<Object?>('nascimento', null);
    final aceite = state('aceite', false);
    final ok = local<bool?>('ok');
    const cadastro = Key('cadastro');

    Widget formulario() => Form(
      key: cadastro,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onChanged: Do.set(marcado, true),
      child: Column(
        children: [
          TextFormField(
            key: const Key('email'),
            bind: email,
            decoration: const InputDecoration(labelText: 'E-mail'),
            keyboardType: TextInputType.emailAddress,
            validator: (value) => when(
              value.cast<String?>().trim().isEmpty,
              'Informe o e-mail',
              when(value.cast<String?>().contains('@'), null, 'Inválido'),
            ),
            errorBuilder: (context, errorText) => Text(errorText),
            onSaved: Do.set(texto, event),
          ),
          DropdownButtonFormField(
            bind: tamanho,
            validator: (value) => when(value.eq(null), 'Escolha', null),
            items: const [
              DropdownMenuItem(value: 'P', child: Text('P')),
              DropdownMenuItem(value: 'M', child: Text('M')),
            ],
          ),
          DropdownMenuFormField(
            bind: cor,
            validator: (value) => when(value.eq(null), 'Escolha', null),
            dropdownMenuEntries: const [
              DropdownMenuEntry(value: 'azul', label: 'Azul'),
            ],
          ),
          InputDatePickerFormField(
            bind: nascimento,
            firstDate: '1900-01-01',
            lastDate: '2026-12-31',
          ),
          FormField(
            key: const Key('aceite'),
            bind: aceite,
            validator: (value) => when(value.eq(true), null, 'Aceite'),
            builder: (field) => Checkbox(
              bind: aceite,
              isError: field.field<bool>('hasError'),
            ),
          ),
          FilledButton(
            onPressed: Do.all([
              Do.method(cadastro, 'validate', const {}, ok),
              Do.when(ok, then: Do.method(cadastro, 'save')),
            ]),
            child: const Text('Enviar'),
          ),
        ],
      ),
    );

    test('o formulário passa por parse e tramaValidate', () {
      final json = _json(formulario());
      final document = TramaDocument.parse(
        jsonDecode(jsonEncode(json)) as Object,
      );
      expect(tramaValidate(document, basicCatalog), isEmpty);
    });

    test('validator vira expressão com o local value; builder com field', () {
      final form = _root(formulario());
      expect(form['type'], 'form');
      expect(form['id'], 'cadastro');
      expect(form['autovalidateMode'], 'onUserInteraction');
      final fields =
          ((form['children']! as List).single as Map)['children']! as List;
      final email = fields[0] as Map;
      expect(email['type'], 'textFormField');
      expect(email['bind'], 'email');
      expect(email['validator'], {
        r'$':
            "isEmpty(trim(value)) ? 'Informe o e-mail' : "
            "contains(value, '@') ? null : 'Inválido'",
      });
      expect((email['slots']! as Map)['error'], {
        'type': 'text',
        'data': {r'$': 'errorText'},
      });
      expect((email['on']! as Map).keys, ['saved']);
      expect((fields[1] as Map)['type'], 'dropdownButtonFormField');
      expect((fields[2] as Map)['type'], 'dropdownMenuFormField');
      expect((fields[3] as Map)['bind'], 'nascimento');
      final aceite = fields[4] as Map;
      expect(aceite['type'], 'formField');
      expect((aceite['children']! as List).single, {
        'type': 'checkbox',
        'bind': 'aceite',
        'isError': {r'$': 'field.hasError'},
      });
      final pressed = ((fields[5] as Map)['on']! as Map)['pressed'];
      expect(pressed, [
        {'do': 'validate', 'target': 'cadastro', 'as': 'ok'},
        {
          'do': 'if',
          'when': 'ok',
          'then': [
            {'do': 'save', 'target': 'cadastro'},
          ],
        },
      ]);
    });

    test('errorBuilder e InputDecoration(error:) juntos são recusados', () {
      expect(
        () => _json(
          TextFormField(
            decoration: const InputDecoration(error: Text('x')),
            errorBuilder: (context, errorText) => Text(errorText),
          ),
        ),
        throwsA(isA<AuthorException>()),
      );
    });
  });

  group('paginação: DSL dos feeds', () {
    const api = ServiceSpec('teste.api');
    final filtro = state('filtro', 'open');
    final pedidos = feed<Map<String, Object?>>(
      'pedidos',
      by: .cursor,
      pageSize: 10,
      key: (pedido) => pedido['id'],
      args: {'status': filtro},
      load: (page) {
        final r = local<HttpResult>('r');
        return Do.get(
          api,
          '/orders',
          query: {
            'cursor': page.cursor,
            'limit': page.size,
            'status': page.arg<String>('status'),
          },
          into: r,
        ).then(Do.returns({'items': r.body['data'], 'next': r.body['next']}));
      },
    );

    Map<String, Object?> tela() => Screen(
      id: 'teste/pedidos',
      build: () => RefreshIndicator(
        onRefresh: pedidos.refresh(),
        child: ListView(
          feed: pedidos,
          endReachedThreshold: 5,
          onEndReached: Do.set(filtro, 'all'),
          empty: const Center(child: Text('Nenhum pedido')),
          moreError: TextButton(
            onPressed: pedidos.loadMore(),
            child: Text('${pedidos.error['message']}'),
          ),
          children: [
            ForEach(
              pedidos.items,
              (pedido) => Text('${pedido['number']}'),
              key: (pedido) => pedido['id'],
            ),
          ],
        ),
      ),
    ).toJson();

    test('customScrollView com feed, endReached e slots de estado', () {
      final json = Screen(
        id: 'teste/pedidos-slivers',
        build: () => CustomScrollView(
          feed: pedidos,
          onEndReached: Do.set(filtro, 'all'),
          empty: const Text('Nenhum pedido'),
          slivers: [
            SliverList(
              children: [
                ForEach(
                  pedidos.items,
                  (pedido) => Text('${pedido['number']}'),
                  key: (pedido) => pedido['id'],
                ),
              ],
            ),
          ],
        ),
      ).toJson();
      final root = json['root']! as Map<String, Object?>;
      expect(root['type'], 'customScrollView');
      expect(root['feed'], 'pedidos');
      expect((root['on']! as Map).keys, ['endReached']);
      expect((root['slots']! as Map).keys, ['empty']);
      expect(json['feeds'], contains('pedidos'));
      expect([
        for (final issue in tramaValidate(
          TramaDocument.parse(json),
          basicCatalog,
        ))
          if (issue.path.startsWith('root')) issue,
      ], isEmpty);
    });

    test('gera feeds, a ação de página, o feed do rolável e as ações', () {
      final json = tela();
      expect(json['feeds'], {
        'pedidos': {
          'load': 'loadPedidos',
          'by': 'cursor',
          'pageSize': 10,
          'key': 'item.id',
          'args': {
            'status': {r'$': 'filtro'},
          },
        },
      });
      expect(json['state'], {'filtro': 'open'});
      final actions = json['actions']! as Map<String, Object?>;
      expect(jsonEncode(actions['loadPedidos']), contains('cursor'));
      final root = json['root']! as Map<String, Object?>;
      expect(root['on'], {
        'refresh': [
          {'do': 'refresh', 'feed': 'pedidos'},
        ],
      });
      final list =
          (root['children']! as List<Object?>).single! as Map<String, Object?>;
      expect(list['feed'], 'pedidos');
      expect(list['endReachedThreshold'], 5);
      expect((list['on']! as Map)['endReached'], isNotEmpty);
      final slots = list['slots']! as Map<String, Object?>;
      expect(slots.keys, ['empty', 'moreError']);
      expect(jsonEncode(slots['moreError']), contains('loadMore'));
      final item =
          (list['children']! as List<Object?>).single! as Map<String, Object?>;
      expect((item['for']! as Map)['each'], 'pedidos.items');

      final document = TramaDocument.parse(json);
      expect(document.feeds['pedidos']!.by, FeedPaging.cursor);
      final catalog = TramaCatalog.merge([
        basicCatalog,
        TramaCatalog(services: const [api]),
      ]);
      expect(tramaValidate(document, catalog), isEmpty);
    });

    test('feed com o nome de um estado, ou dois feeds iguais, são '
        'recusados', () {
      final pedidosEstado = state('pedidos', 0);
      expect(
        () => _json(
          Column(
            children: [
              Text('$pedidosEstado'),
              ListView(feed: pedidos),
            ],
          ),
        ),
        throwsA(isA<AuthorException>()),
      );
      final outro = feed<Object?>(
        'pedidos',
        by: .page,
        load: (page) => Do.returns(const <Object?>[]),
      );
      expect(
        () => _json(
          Column(
            children: [
              ListView(feed: pedidos),
              ListView(feed: outro),
            ],
          ),
        ),
        throwsA(isA<AuthorException>()),
      );
      expect(
        () => feed<Object?>(
          'x',
          by: .cursor,
          firstPage: 0,
          load: (page) => Do.nothing,
        ),
        throwsA(isA<AuthorException>()),
      );
    });
  });

  test('HostSlot e Screen(shared:) passam por parse e tramaValidate', () {
    final carrinho = state<Map<String, Object?>>('carrinho', {'total': 0});
    final json = Screen(
      id: 'teste/hibrido',
      shared: [carrinho],
      build: () => Column(
        children: [
          Text('total ${carrinho['total']}'),
          const HostSlot(name: 'promo', child: Text('sem promo')),
        ],
      ),
    ).toJson();
    final document = TramaDocument.parse(json);
    expect(document.shared, ['carrinho']);
    expect(tramaValidate(document, basicCatalog), isEmpty);
  });
}
