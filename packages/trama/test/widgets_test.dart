// These tests check the JSON of each widget, so their ForEach has no key on
// purpose.
// ignore_for_file: trama_lint/missing_foreach_key

import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/trama.dart'
    show Severity, TramaDocument, basicCatalog, tramaValidate;
import 'package:trama/widgets.dart';

import 'support/inline_screen.dart';

final text = state('text', 'hello');
final checked = state('checked', false);
final count = state('count', 2);
final rows = state<List<Object?>>('rows', []);

Map<String, Object?> _json(Widget widget) =>
    InlineScreen(id: 'test/widgets', build: () => widget).toJson();

Map<String, Object?> _root(Widget widget) =>
    _json(widget)['root']! as Map<String, Object?>;

void main() {
  final widgets = <String, Widget Function()>{
    'Text': () => Text(
      text.asText,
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
      children: [Text(text.asText)],
    ),
    'Row': () => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Expanded(flex: 2, child: Text(text.asText)),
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
      key: const Key('list'),
      padding: const EdgeInsets.all(8),
      shrinkWrap: true,
      separatorBuilder: (context, index) => const Divider(height: 1),
      children: [ForEach(rows, (item) => Text('${item['name']}'))],
    ),
    'GestureDetector': () => GestureDetector(
      onTap: Do.set(checked, const .literal(true)),
      onLongPress: Do.set(checked, const .literal(false)),
      behavior: HitTestBehavior.opaque,
      child: const Text('x'),
    ),
    'Semantics': () => const Semantics(
      label: 'Close',
      button: true,
      child: Icon(Icons.close),
    ),
    'Image.network': () => Image.network(
      'https://cdn.example.com/p.png',
      fit: BoxFit.cover,
      semanticLabel: 'Coffee',
      loadingBuilder: (context, child, loadingProgress) => Visibility(
        visible: loadingProgress.isNull,
        child: child,
      ),
      errorBuilder: (context, error, stackTrace) => Text('$error'),
    ),
    'Image.asset': () => const Image.asset('images/logo.png', height: 40),
    'Icon': () => const Icon(Icons.shopping_cart, size: 20),
    'FilledButton': () => FilledButton(
      enabled: checked,
      onPressed: Do.set(count, count + const .literal(1)),
      child: const Text('+'),
    ),
    'FilledButton.icon': () => FilledButton.icon(
      onPressed: Do.set(count, const .literal(0)),
      icon: const Icon(Icons.refresh),
      label: const Text('Reset'),
    ),
    'FilledButton.tonal': () => FilledButton.tonal(
      onPressed: Do.set(count, const .literal(0)),
      child: const Text('x'),
    ),
    'OutlinedButton': () => OutlinedButton(
      onPressed: Do.set(count, const .literal(0)),
      child: const Text('x'),
    ),
    'TextButton.icon': () => TextButton.icon(
      onPressed: Do.set(count, const .literal(0)),
      icon: const Icon(Icons.add),
      label: const Text('x'),
    ),
    'TextField': () => TextField(
      key: const Key('field'),
      bind: text,
      keyboardType: TextInputType.emailAddress,
      obscureText: const .literal(false),
      decoration: InputDecoration(
        labelText: 'E-mail',
        errorText: when(
          text.contains(const .literal('@')),
          const .literal(null),
          const .literal('invalid'),
        ).asText,
        prefixIcon: const Icon(Icons.mail),
      ),
      onChanged: Do.set(checked, const .literal(true)),
      onSubmitted: Do.method(const Key('field'), 'unfocus'),
    ),
    'Checkbox': () => Checkbox(bind: checked, semanticLabel: 'Accepted'),
    'Switch': () =>
        Switch(bind: checked, onChanged: Do.set(count, const .literal(1))),
    'Divider': () =>
        const Divider(height: 1, thickness: 1, color: Color(0xFFCCCCCC)),
    'CircularProgressIndicator': () => const CircularProgressIndicator(
      value: .literal(0.5),
      semanticsLabel: 'Loading',
    ),
    'LinearProgressIndicator': () =>
        LinearProgressIndicator(value: count / const .literal(10)),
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
      constraints: BoxConstraints(maxWidth: 200),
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
      index: count,
      sizing: StackFit.expand,
      children: const [Text('a'), Text('b')],
    ),
    'LayoutBuilder': () => LayoutBuilder(
      builder: (context, constraints) =>
          Text('${constraints['maxWidth']}', maxLines: 1),
    ),
    'Opacity': () => const Opacity(opacity: .literal(0.5), child: Text('x')),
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
        Visibility.maintain(visible: checked, child: const Text('x')),
    'Wrap': () => const Wrap(
      spacing: 8,
      runSpacing: 4,
      alignment: WrapAlignment.center,
      children: [Text('a'), Text('b')],
    ),
    'Text.rich': () => Text.rich(
      TextSpan(
        text: 'Read ',
        children: [
          TextSpan(
            text: 'the terms',
            style: const TextStyle(fontWeight: FontWeight.w600),
            onTap: Do.set(checked, const .literal(true)),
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
        const SliverToBoxAdapter(child: Text('top')),
        SliverPadding(
          padding: const EdgeInsets.all(8),
          sliver: SliverList(
            children: [ForEach(rows, (item) => Text('${item['name']}'))],
          ),
        ),
        SliverGrid.count(
          crossAxisCount: 2,
          children: [ForEach(rows, (item) => Text('${item['name']}'))],
        ),
      ],
    ),
    'Dismissible': () => Dismissible(
      key: const Key('order'),
      direction: DismissDirection.endToStart,
      confirmDismiss: Do.returns(const .literal(true)),
      onDismissed: Do.set(checked, const .literal(true)),
      background: const Text('delete'),
      child: const Text('x'),
    ),
    'GridView.extent': () => GridView.extent(
      maxCrossAxisExtent: 180,
      children: [ForEach(rows, (item) => Text('${item['name']}'))],
    ),
    'GridView': () => const GridView(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
      ),
      children: [Text('a')],
    ),
    'PageView': () => PageView(
      key: const Key('pages'),
      bind: count,
      onPageChanged: Do.set(text, const .literal('changed')),
      children: const [Text('a'), Text('b')],
    ),
    'AnimatedContainer': () => AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      height: when(checked, const .literal(200), const .literal(100)),
      onEnd: Do.set(count, const .literal(0)),
    ),
    'AnimatedCrossFade': () => AnimatedCrossFade(
      duration: const Duration(milliseconds: 200),
      crossFadeState: when(
        checked,
        const .literal(CrossFadeState.showSecond),
        const .literal(CrossFadeState.showFirst),
      ),
      firstChild: const Text('a'),
      secondChild: const Text('b'),
    ),
    'AnimatedOpacity': () => AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: when(checked, const .literal(1), const .literal(0)),
      child: const Text('x'),
    ),
    'AnimatedSize': () => const AnimatedSize(
      duration: Duration(milliseconds: 200),
      child: Text('x'),
    ),
    'AnimatedSwitcher': () => AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: Visibility(visible: checked, child: const Text('x')),
    ),
    'Hero': () => const Hero(tag: .literal('product'), child: Text('x')),
    'PopScope': () => PopScope(
      canPop: checked.not(),
      onPopInvokedWithResult: Do.set(count, const .literal(1)),
      child: const Text('x'),
    ),
    'RadioGroup': () => RadioGroup(bind: text, child: const Text('x')),
    'Defer': () => Defer(
      source: 'offers/featured',
      params: {'n': count, 'fixed': const .literal(1)},
      placeholder: const Text('...'),
      error: const Text('error'),
    ),
  };

  group('DSL with Flutter constructors', () {
    widgets.forEach((name, widget) {
      test('$name goes through parse and tramaValidate', () {
        final json = _json(Column(children: [widget()]));
        final document = TramaDocument.parse(
          jsonDecode(jsonEncode(json)) as Object,
        );
        expect(tramaValidate(document, basicCatalog), isEmpty);
      });
    });
  });

  group('generated JSON', () {
    test('Text: data, style as a TextStyle map and enums by name', () {
      expect(_root(widgets['Text']!()), {
        'type': 'text',
        'data': {r'$': 'text'},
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

    test('Container: decoration becomes a BoxDecoration map', () {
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

    test('variants: a named constructor becomes "variant"', () {
      expect(_root(widgets['FilledButton.icon']!())['variant'], 'icon');
      expect(_root(widgets['FilledButton.icon']!())['slots'], {
        'icon': {
          'type': 'icon',
          'icon': {'codePoint': 58644, 'fontFamily': 'MaterialIcons'},
        },
        'label': {'type': 'text', 'data': 'Reset'},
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

    test('events without "on": onPressed becomes pressed', () {
      final button = _root(widgets['FilledButton']!());
      expect(button['type'], 'filledButton');
      expect(button['enabled'], {r'$': 'checked'});
      expect((button['on']! as Map).keys, ['pressed']);
    });

    test('builders become templates with locals and builderChild', () {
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
            visible: progress.isNull,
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

    test('InputDecoration: text in the map, widgets in the slots', () {
      final field = _root(widgets['TextField']!());
      expect(field['bind'], 'text');
      expect(field['keyboardType'], 'emailAddress');
      expect(field['decoration'], {
        'labelText': 'E-mail',
        'errorText': {r'$': "contains(text, '@') ? null : 'invalid'"},
      });
      expect(field['slots'], {
        'prefixIcon': {
          'type': 'icon',
          'icon': {'codePoint': 58307, 'fontFamily': 'MaterialIcons'},
        },
      });
      expect((field['on']! as Map)['submitted'], [
        {'do': 'unfocus', 'target': 'field'},
      ]);
    });

    test('Do.method generates a step with target, Duration and Curve', () {
      final json = _root(
        Column(
          children: [
            const ListView(key: Key('list')),
            FilledButton(
              onPressed: Do.method(const Key('list'), 'animateTo', {
                'offset': const .literal(0),
                'duration': const .literal(Duration(milliseconds: 300)),
                'curve': Curves.easeOut,
              }),
              child: const Text('top'),
            ),
          ],
        ),
      );
      final button = (json['children']! as List)[1] as Map;
      expect((button['on']! as Map)['pressed'], [
        {
          'do': 'animateTo',
          'target': 'list',
          'offset': 0,
          'duration': 300,
          'curve': 'easeOut',
        },
      ]);
      final document = TramaDocument.parse(
        _json(
          Column(
            children: [
              const ListView(key: Key('list')),
              FilledButton(
                onPressed: Do.method(const Key('list'), 'animateTo', {
                  'offset': const .literal(0),
                  'duration': const .literal(Duration(milliseconds: 300)),
                  'curve': Curves.easeOut,
                }),
                child: const Text('top'),
              ),
            ],
          ),
        ),
      );
      expect(tramaValidate(document, basicCatalog), isEmpty);
    });

    test('value types accept .of and constants as when branches', () {
      final node = _root(
        Text(
          'a',
          textAlign: .of(when(checked, TextAlign.center, TextAlign.end)),
          style: TextStyle(
            color: .of(
              when(checked, const Color(0xFF000000), const Color(0x00000000)),
            ),
            fontWeight: .of(when(checked, FontWeight.bold, FontWeight.w300)),
          ),
        ),
      );
      expect(node['textAlign'], {r'$': "checked ? 'center' : 'end'"});
      expect(node['style'], {
        'color': {r'$': "checked ? '#000000' : '#00000000'"},
        'fontWeight': {r'$': "checked ? 'bold' : 'w300'"},
      });
      expect(
        _root(
          Padding(padding: .of((count * const .literal(2)).cast())),
        )['padding'],
        {r'$': 'count * 2'},
      );
    });
  });

  group('block 2: generated JSON', () {
    test('plain Visibility becomes if; with maintain it becomes a node', () {
      final column = _root(
        Column(
          children: [
            Visibility(visible: checked, child: const Text('a')),
            Visibility(
              visible: checked,
              maintainState: true,
              child: const Text('b'),
            ),
          ],
        ),
      );
      final children = column['children']! as List;
      expect(children[0], {'type': 'text', 'if': 'checked', 'data': 'a'});
      expect(children[1], {
        'type': 'visibility',
        'visible': {r'$': 'checked'},
        'maintainState': true,
        'children': [
          {'type': 'text', 'data': 'b'},
        ],
      });
    });

    test('LayoutBuilder, Text.rich, Dismissible and PageView', () {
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
          {'do': 'set', 'path': 'checked', 'value': true},
        ],
      });
      final dismissible = _root(widgets['Dismissible']!());
      expect(dismissible['id'], 'order');
      expect(dismissible['direction'], 'endToStart');
      expect((dismissible['on']! as Map)['confirmDismiss'], [
        {'do': 'return', 'value': true},
      ]);
      final pages = _root(widgets['PageView']!());
      expect(pages['bind'], 'count');
      expect((pages['on']! as Map).keys, ['pageChanged']);
    });

    test('generated enums accept an expression', () {
      final fade = _root(widgets['AnimatedCrossFade']!());
      expect(fade['crossFadeState'], {
        r'$': "checked ? 'showSecond' : 'showFirst'",
      });
      expect(fade['duration'], 200);
    });
  });

  group('what Flutter rejects, the DSL rejects', () {
    test('Container with color and decoration', () {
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

    test('Expanded outside Row or Column', () {
      expect(
        () => _json(ListView(children: [Expanded(child: Text(text.asText))])),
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

  group('block 5: Material DSL', () {
    final tab = state('tab', 0);
    final opened = state('opened', false);
    final material = <String, Widget Function()>{
      'Scaffold': () => Scaffold(
        key: const Key('page'),
        appBar: AppBar(
          title: const Text('Orders'),
          centerTitle: true,
          actions: [
            const Tooltip(message: 'Search', child: Icon(Icons.search)),
          ],
          bottom: TabBar(
            bind: tab,
            tabs: const [
              Tab(text: 'Open'),
              Tab(text: 'Done'),
            ],
          ),
          iconTheme: const IconThemeData(color: Color(0xFFFFFFFF), size: 20),
          systemOverlayStyle: .light,
        ),
        body: TabBarView(
          bind: tab,
          children: const [Text('a'), Text('b')],
        ),
        drawer: NavigationDrawer(
          bind: tab,
          children: const [
            NavigationDrawerDestination(
              icon: Icon(Icons.inbox),
              label: Text('Inbox'),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          bind: tab,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
        floatingActionButtonLocation: 'centerDocked',
        persistentFooterButtons: const [Text('footer')],
        onDrawerChanged: Do.set(opened, const .literal(true)),
      ),
      'BottomNavigationBar': () => BottomNavigationBar(
        bind: tab,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
      'CustomScrollView with SliverAppBar.large': () => const CustomScrollView(
        slivers: [
          SliverAppBar.large(title: Text('Title'), expandedHeight: 200),
        ],
      ),
      'DefaultTabController': () => DefaultTabController(
        key: const Key('tabs'),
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
              onPressed: Do.method(const Key('tabs'), 'animateTo', {
                'value': const .literal(1),
              }),
              child: const Text('ir'),
            ),
          ],
        ),
      ),
      'Card and ListTile': () => Card.outlined(
        child: ListTile(
          title: const Text('Order 42'),
          trailing: const Icon(Icons.chevron_right),
          visualDensity: .compact,
          onTap: Do.set(opened, const .literal(true)),
        ),
      ),
      'ExpansionTile': () => ExpansionTile(
        bind: opened,
        title: const Text('How to pay?'),
        expansionAnimationStyle: const AnimationStyle(
          duration: Duration.zero,
          reverseDuration: Duration.zero,
        ),
        children: const [Text('With card.')],
      ),
      'InkWell and dividers': () => InkWell(
        onTap: Do.set(opened, const .literal(true)),
        child: const Column(
          children: [
            Divider(),
            SizedBox(height: 20, child: VerticalDivider()),
          ],
        ),
      ),
      'SelectableText.rich': () => const SelectableText.rich(
        TextSpan(
          text: 'Note ',
          children: [TextSpan(text: '1234')],
        ),
      ),
      'Drawer and DrawerHeader': () => const Drawer(
        child: DrawerHeader(child: Text('Menu')),
      ),
      'BottomAppBar and buttons': () => BottomAppBar(
        shape: 'circularNotchedRectangle',
        child: Row(
          children: [
            BackButton(onPressed: Do.pop()),
            const CloseButton(),
          ],
        ),
      ),
      'RefreshIndicator': () => RefreshIndicator(
        onRefresh: Do.set(opened, const .literal(false)),
        child: const ListView(children: [Text('a')]),
      ),
      'progress': () => const Column(
        children: [
          CircularProgressIndicator(strokeCap: StrokeCap.round),
          LinearProgressIndicator(value: .literal(0.5), trackGap: 4),
        ],
      ),
      'SimpleDialog': () => SimpleDialog(
        title: const Text('Size'),
        children: [
          SimpleDialogOption(
            onPressed: Do.pop(const .literal('M')),
            child: const Text('M'),
          ),
        ],
      ),
      'Dialog.fullscreen': () => const Dialog.fullscreen(child: Text('x')),
    };

    material.forEach((name, widget) {
      test('$name goes through parse and tramaValidate', () {
        final json = _json(Column(children: [widget()]));
        final document = TramaDocument.parse(
          jsonDecode(jsonEncode(json)) as Object,
        );
        expect(tramaValidate(document, basicCatalog), isEmpty);
      });
    });

    test('Scaffold: slots, lists, bind and Flutter props', () {
      final scaffold = _root(material['Scaffold']!());
      expect(scaffold['type'], 'scaffold');
      expect(scaffold['id'], 'page');
      expect(scaffold['floatingActionButtonLocation'], 'centerDocked');
      final slots = scaffold['slots']! as Map;
      final appBar = slots['appBar']! as Map;
      expect(appBar['iconTheme'], {'color': '#FFFFFF', 'size': 20});
      final appBarSlots = appBar['slots']! as Map;
      expect(appBarSlots['actions'], [
        {
          'type': 'tooltip',
          'message': 'Search',
          'children': [
            {
              'type': 'icon',
              'icon': {'codePoint': 58727, 'fontFamily': 'MaterialIcons'},
            },
          ],
        },
      ]);
      expect((appBarSlots['bottom']! as Map)['bind'], 'tab');
      expect(slots['persistentFooterButtons'], [
        {'type': 'text', 'data': 'footer'},
      ]);
      expect((scaffold['on']! as Map).keys, ['drawerChanged']);
    });

    test('Material variants become "variant"', () {
      expect(_root(material['Card and ListTile']!())['variant'], 'outlined');
      expect(
        ((_root(
                      material['CustomScrollView with SliverAppBar.large']!(),
                    )['children']!
                    as List)
                .single
            as Map)['variant'],
        'large',
      );
      expect(_root(material['Dialog.fullscreen']!())['variant'], 'fullscreen');
      expect(_root(material['SelectableText.rich']!())['variant'], 'rich');
    });

    test('Do.showDialog with a builder generates the node in child', () {
      final ok = local<bool?>('ok');
      final json = _root(
        TextButton(
          onPressed:
              Do.showDialog(
                builder: (context) => AlertDialog(
                  title: const Text('Delete?'),
                  actions: [
                    TextButton(
                      onPressed: Do.pop(const .literal(true)),
                      child: const Text('Yes'),
                    ),
                  ],
                ),
                barrierDismissible: false,
                into: ok,
              ).then(
                Do.when(
                  ok,
                  then: Do.showSnackBar(const SnackBar(content: Text('Done'))),
                ),
              ),
          child: const Text('Delete'),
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
          'content': {'type': 'text', 'data': 'Done'},
        },
      });
    });

    test(
      'Do.showModalBottomSheet with a screen, and the ScaffoldMessenger actions',
      () {
        final filters = InlineScreen(
          id: 'shop/filters',
          build: () => const Text('x'),
        );
        final json = _root(
          TextButton(
            onPressed: Do.all([
              Do.showModalBottomSheet(
                screen: filters,
                isScrollControlled: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: .circular(16),
                ),
              ),
              Do.hideCurrentSnackBar(),
              Do.removeCurrentSnackBar(),
              Do.clearSnackBars(),
            ]),
            child: const Text('Filter'),
          ),
        );
        expect((json['on']! as Map)['pressed'], [
          {
            'do': 'showModalBottomSheet',
            'screen': 'shop/filters',
            'shape': {'type': 'roundedRectangle', 'borderRadius': 16},
            'isScrollControlled': true,
          },
          {'do': 'hideCurrentSnackBar'},
          {'do': 'removeCurrentSnackBar'},
          {'do': 'clearSnackBars'},
        ]);
      },
    );

    test(
      'Do.showDialog rejects builder and child together, and no content',
      () {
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
      },
    );
  });

  group('block 6: DSL for buttons, chips, selection and fields', () {
    final choice = state<Object?>('choice', 'a');
    final period = state<List<Object?>>('period', ['day']);
    final date = state<String?>('date', '2026-12-04');
    final campos = <String, Widget Function()>{
      'ElevatedButton.icon': () => ElevatedButton.icon(
        onPressed: Do.set(count, const .literal(1)),
        onHover: Do.set(checked, const .literal(true)),
        isSelected: checked,
        icon: const Icon(Icons.add),
        label: const Text('New'),
      ),
      'FloatingActionButton.extended': () => FloatingActionButton.extended(
        onPressed: Do.set(count, const .literal(1)),
        tooltip: 'New',
        icon: const Icon(Icons.add),
        label: const Text('New'),
      ),
      'IconButton.filledTonal': () => IconButton.filledTonal(
        onPressed: Do.set(count, const .literal(1)),
        isSelected: checked,
        selectedIcon: const Icon(Icons.favorite),
        icon: const Icon(Icons.favorite_border),
      ),
      'PopupMenuButton': () => PopupMenuButton(
        bind: choice,
        onSelected: Do.set(count, const .literal(1)),
        itemBuilder: (context) => [
          const PopupMenuItem(value: .literal('a'), child: Text('A')),
          const PopupMenuDivider(),
          const PopupMenuItem(value: .literal('b'), child: Text('B')),
        ],
      ),
      'SegmentedButton': () => SegmentedButton(
        bind: period,
        multiSelectionEnabled: true,
        segments: const [
          ButtonSegment(value: .literal('day'), label: Text('Day')),
          ButtonSegment(value: .literal('week'), icon: Icon(Icons.today)),
        ],
      ),
      'Chips': () => Wrap(
        children: [
          ActionChip.elevated(
            label: const Text('Share'),
            onPressed: Do.set(count, const .literal(1)),
          ),
          Chip(
            label: const Text('Ann'),
            onDeleted: Do.set(count, const .literal(0)),
          ),
          ChoiceChip(
            label: const Text('M'),
            selected: choice.eq(const .literal('M')),
            onSelected: Do.set(choice, const .literal('M')),
          ),
          FilterChip(bind: checked, label: const Text('Open')),
          InputChip(
            bind: checked,
            label: const Text('ann@example.com'),
            chipAnimationStyle: const ChipAnimationStyle(
              enableAnimation: AnimationStyle.noAnimation,
            ),
          ),
        ],
      ),
      'Selection': () => RadioGroup(
        bind: choice,
        child: Column(
          children: [
            const Radio(value: .literal('a')),
            const RadioListTile(value: .literal('b'), title: Text('B')),
            Checkbox(bind: checked),
            CheckboxListTile(bind: checked, title: const Text('Accepted')),
            Slider(bind: count, min: 0, max: 10, divisions: 10),
            Switch(
              bind: checked,
              thumbIcon: const ByState({
                .selected: Icons.check,
              }, orElse: Icons.close),
            ),
            SwitchListTile(bind: checked, title: const Text('Alerts')),
          ],
        ),
      ),
      'CalendarDatePicker': () => CalendarDatePicker(
        bind: date,
        firstDate: '2026-01-01',
        lastDate: '2026-12-31',
        dayBuilder: (context, details) => Text(details['day'].asText),
      ),
      'DropdownButton': () => DropdownButton(
        bind: choice,
        hint: const Text('Choose'),
        items: const [
          DropdownMenuItem(value: .literal('a'), child: Text('A')),
          DropdownMenuItem(value: .literal('b'), child: Text('B')),
        ],
        selectedItemBuilder: (context) => const [Text('a'), Text('b')],
      ),
      'DropdownMenu': () => DropdownMenu(
        bind: choice,
        label: const Text('Color'),
        menuStyle: const MenuStyle(elevation: .all(2)),
        inputDecorationTheme: const InputDecorationTheme(filled: true),
        dropdownMenuEntries: const [
          DropdownMenuEntry(value: .literal('a'), label: 'Blue'),
          DropdownMenuEntry(value: .literal('b'), label: 'White'),
        ],
      ),
      'TextField': () => TextField(
        bind: text,
        decoration: const InputDecoration(labelText: 'Tax ID'),
        inputFormatters: const [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(11),
        ],
        textAlignVertical: 'center',
        autofillHints: const ['email'],
        onTapOutside: Do.set(checked, const .literal(false)),
      ),
    };

    campos.forEach((name, widget) {
      test('$name goes through parse and tramaValidate', () {
        final json = _json(Column(children: [widget()]));
        final document = TramaDocument.parse(
          jsonDecode(jsonEncode(json)) as Object,
        );
        expect(tramaValidate(document, basicCatalog), isEmpty);
      });
    });

    test('itemBuilder and selectedItemBuilder become list slots', () {
      final popup = _root(campos['PopupMenuButton']!());
      expect(popup['bind'], 'choice');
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

    test('configuration nodes and variants', () {
      final segmented = _root(campos['SegmentedButton']!());
      expect(segmented['bind'], 'period');
      expect((segmented['slots']! as Map)['segments'], [
        {
          'type': 'buttonSegment',
          'value': 'day',
          'slots': {
            'label': {'type': 'text', 'data': 'Day'},
          },
        },
        {
          'type': 'buttonSegment',
          'value': 'week',
          'slots': {
            'icon': {
              'type': 'icon',
              'icon': {'codePoint': 58986, 'fontFamily': 'MaterialIcons'},
            },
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
        {'type': 'dropdownMenuEntry', 'value': 'a', 'label': 'Blue'},
      );
    });

    test('dayBuilder becomes a template with the local details', () {
      final picker = _root(campos['CalendarDatePicker']!());
      expect(picker['bind'], 'date');
      expect(picker['firstDate'], '2026-01-01');
      expect((picker['slots']! as Map)['day'], {
        'type': 'text',
        'data': {r'$': 'details.day'},
      });
    });

    test(
      'functions that answer on the spot become expressions with locals',
      () {
        final picker = _root(
          CalendarDatePicker(
            firstDate: '2026-01-01',
            lastDate: '2026-12-31',
            selectableDayPredicate: (day) =>
                day.neq(const .literal('2026-12-25')),
          ),
        );
        expect(picker['selectableDayPredicate'], {
          r'$': "day != '2026-12-25'",
        });
        final slider = _root(
          Slider(
            bind: count,
            semanticFormatterCallback: (value) => concat([value.asText, ' %']),
          ),
        );
        expect(
          slider['semanticFormatterCallback'],
          isA<Map<Object?, Object?>>(),
        );
        final menu = _root(
          DropdownMenu(
            bind: choice,
            enableFilter: true,
            searchCallback: (entries, query) => lit(0),
            dropdownMenuEntries: const [
              DropdownMenuEntry(value: .literal('a'), label: 'A'),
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
                      selectableDayPredicate: (day) => day.neq(date),
                    ),
                    Slider(
                      bind: count,
                      semanticFormatterCallback: (value) =>
                          concat([value.asText, ' %']),
                    ),
                  ],
                ),
              ),
            ),
          ) as Object,
        );
        expect(tramaValidate(document, basicCatalog), isEmpty);
      },
    );

    test('TextField: formatters, hints and new events', () {
      final field = _root(campos['TextField']!());
      expect(field['inputFormatters'], [
        {'type': 'digitsOnly'},
        {'type': 'lengthLimit', 'maxLength': 11},
      ]);
      expect(field['autofillHints'], ['email']);
      expect((field['on']! as Map).keys, ['tapOutside']);
    });

    test('Do.showDatePicker, showDateRangePicker and showTimePicker', () {
      final picked = local<String?>('picked');
      final json = _root(
        TextButton(
          onPressed: Do.showDatePicker(
            firstDate: const .literal('2026-01-01'),
            lastDate: const .literal('2026-12-31'),
            initialDate: date.cast<String>(),
            initialEntryMode: 'input',
            into: picked,
          ).then(Do.set(date, picked)),
          onLongPress: Do.showTimePicker(initialTime: const .literal('08:30')),
          child: const Text('Data'),
        ),
      );
      final pressed = (json['on']! as Map)['pressed']! as List;
      expect(pressed.first, {
        'do': 'showDatePicker',
        'firstDate': '2026-01-01',
        'lastDate': '2026-12-31',
        'initialDate': {r'$': 'date'},
        'initialEntryMode': 'input',
        'as': 'picked',
      });
      expect((json['on']! as Map)['longPress'], [
        {'do': 'showTimePicker', 'initialTime': '08:30'},
      ]);
      final range = _root(
        TextButton(
          onPressed: Do.showDateRangePicker(
            firstDate: const .literal('2026-01-01'),
            lastDate: const .literal('2026-12-31'),
            initialDateRange: const DateTimeRange(
              start: .literal('2026-12-01'),
              end: .literal('2026-12-04'),
            ),
          ),
          child: const Text('Period'),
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
            onPressed: Do.showTimePicker(initialTime: const .literal('8h')),
            child: const Text('x'),
          ),
        ),
        throwsA(anything),
      );
    });

    test(
      'selectableDayPredicate of the pickers is an expression over the locals',
      () {
        final json = _root(
          TextButton(
            onPressed: Do.showDatePicker(
              firstDate: const .literal('2026-01-01'),
              lastDate: const .literal('2026-12-31'),
              selectableDayPredicate: (day) =>
                  day.neq(const .literal('2026-12-25')),
            ),
            onLongPress: Do.showDateRangePicker(
              firstDate: const .literal('2026-01-01'),
              lastDate: const .literal('2026-12-31'),
              selectableDayPredicate: (day, start, end) =>
                  start.isNull.or(day.neq(start)),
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
          InlineScreen(
            id: 'test/dates',
            build: () => TextButton(
              onPressed: Do.showDatePicker(
                firstDate: const .literal('2026-01-01'),
                lastDate: const .literal('2026-12-31'),
                selectableDayPredicate: (day) =>
                    day.neq(const .literal('2026-12-25')),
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
      },
    );

    test('Do.showAdaptiveDialog with AlertDialog.adaptive', () {
      final ok = local<bool?>('ok');
      final json = _root(
        TextButton(
          onPressed: Do.showAdaptiveDialog(
            builder: (context) => AlertDialog.adaptive(
              title: const Text('Delete?'),
              insetAnimationDuration: const Duration(milliseconds: 50),
              actions: [
                TextButton(
                  onPressed: Do.pop(const .literal(true)),
                  child: const Text('Yes'),
                ),
              ],
            ),
            barrierDismissible: true,
            into: ok,
          ),
          child: const Text('Delete'),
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

    test('adaptive variant of the controls and progress', () {
      final json = _root(
        Column(
          children: [
            Switch.adaptive(bind: checked, applyCupertinoTheme: true),
            Checkbox.adaptive(bind: checked),
            Slider.adaptive(bind: count, max: 10),
            RadioGroup(
              bind: text,
              child: const Radio.adaptive(
                value: .literal('a'),
                useCupertinoCheckmarkStyle: true,
              ),
            ),
            SwitchListTile.adaptive(bind: checked, title: const Text('A')),
            CheckboxListTile.adaptive(bind: checked),
            RadioGroup(
              bind: text,
              child: const RadioListTile.adaptive(value: .literal('b')),
            ),
            const CircularProgressIndicator.adaptive(),
            RefreshIndicator.adaptive(
              onRefresh: Do.set(checked, const .literal(true)),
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
        'bind': 'checked',
      });
      expect(children[3]['useCupertinoCheckmarkStyle'], true);
    });
  });

  group('block 7: forms DSL', () {
    final email = state('email', '');
    final size = state<Object?>('size', null);
    final color = state<Object?>('color', null);
    final birthday = state<String?>('birthday', null);
    final accepted = state('accepted', false);
    final ok = local<bool?>('ok');
    const signup = Key('signup');

    Widget signupForm() => Form(
      key: signup,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onChanged: Do.set(checked, const .literal(true)),
      child: Column(
        children: [
          TextFormField(
            key: const Key('email'),
            bind: email,
            decoration: const InputDecoration(labelText: 'E-mail'),
            keyboardType: TextInputType.emailAddress,
            validator: (value) => when(
              value.cast<String?>().trim().isEmpty,
              const .literal('Enter the email'),
              when(
                value.cast<String?>().contains(const .literal('@')),
                const .literal(null),
                const .literal('Invalid'),
              ),
            ),
            errorBuilder: (context, errorText) => Text(errorText.asText),
            onSaved: Do.set(text, event),
          ),
          DropdownButtonFormField(
            bind: size,
            validator: (value) => when(
              value.isNull,
              const .literal('Choose'),
              const .literal(null),
            ),
            items: const [
              DropdownMenuItem(value: .literal('P'), child: Text('P')),
              DropdownMenuItem(value: .literal('M'), child: Text('M')),
            ],
          ),
          DropdownMenuFormField(
            bind: color,
            validator: (value) => when(
              value.isNull,
              const .literal('Choose'),
              const .literal(null),
            ),
            dropdownMenuEntries: const [
              DropdownMenuEntry(value: .literal('blue'), label: 'Blue'),
            ],
          ),
          InputDatePickerFormField(
            bind: birthday,
            firstDate: '1900-01-01',
            lastDate: '2026-12-31',
          ),
          FormField(
            key: const Key('accepted'),
            bind: accepted,
            validator: (value) => when(
              value.eq(const .literal(true)),
              const .literal(null),
              const .literal('Accept'),
            ),
            builder: (field) => Checkbox(
              bind: accepted,
              isError: field.field<bool>('hasError'),
            ),
          ),
          FilledButton(
            onPressed: Do.all([
              Do.method(signup, 'validate', const {}, ok),
              Do.when(ok, then: Do.method(signup, 'save')),
            ]),
            child: const Text('Send'),
          ),
        ],
      ),
    );

    test('the form goes through parse and tramaValidate', () {
      final json = _json(signupForm());
      final document = TramaDocument.parse(
        jsonDecode(jsonEncode(json)) as Object,
      );
      expect(tramaValidate(document, basicCatalog), isEmpty);
    });

    test('validator becomes an expression with the local value; builder with field', () {
      final form = _root(signupForm());
      expect(form['type'], 'form');
      expect(form['id'], 'signup');
      expect(form['autovalidateMode'], 'onUserInteraction');
      final fields =
          ((form['children']! as List).single as Map)['children']! as List;
      final email = fields[0] as Map;
      expect(email['type'], 'textFormField');
      expect(email['bind'], 'email');
      expect(email['validator'], {
        r'$':
            "isEmpty(trim(value)) ? 'Enter the email' : "
            "contains(value, '@') ? null : 'Invalid'",
      });
      expect((email['slots']! as Map)['error'], {
        'type': 'text',
        'data': {r'$': 'errorText'},
      });
      expect((email['on']! as Map).keys, ['saved']);
      expect((fields[1] as Map)['type'], 'dropdownButtonFormField');
      expect((fields[2] as Map)['type'], 'dropdownMenuFormField');
      expect((fields[3] as Map)['bind'], 'birthday');
      final accepted = fields[4] as Map;
      expect(accepted['type'], 'formField');
      expect((accepted['children']! as List).single, {
        'type': 'checkbox',
        'bind': 'accepted',
        'isError': {r'$': 'field.hasError'},
      });
      final pressed = ((fields[5] as Map)['on']! as Map)['pressed'];
      expect(pressed, [
        {'do': 'validate', 'target': 'signup', 'as': 'ok'},
        {
          'do': 'if',
          'when': 'ok',
          'then': [
            {'do': 'save', 'target': 'signup'},
          ],
        },
      ]);
    });

    test('errorBuilder and InputDecoration(error:) together are rejected', () {
      expect(
        () => _json(
          TextFormField(
            decoration: const InputDecoration(error: Text('x')),
            errorBuilder: (context, errorText) => Text(errorText.asText),
          ),
        ),
        throwsA(isA<AuthorException>()),
      );
    });
  });

  group('pagination: feeds DSL', () {
    const api = ServiceSpec('test.api');
    final filter = state('filter', 'open');
    final orders = feed<Map<String, Object?>>(
      'orders',
      by: .cursor,
      pageSize: 10,
      key: (order) => order['id'],
      args: {'status': filter},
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
        ).then(
          Do.returns(
            .literal({'items': r.body['data'], 'next': r.body['next']}),
          ),
        );
      },
    );

    Map<String, Object?> screenJson() => InlineScreen(
      id: 'test/orders',
      build: () => RefreshIndicator(
        onRefresh: orders.refresh(),
        child: ListView(
          feed: orders,
          endReachedThreshold: 5,
          onEndReached: Do.set(filter, const .literal('all')),
          empty: const Center(child: Text('No orders')),
          moreError: TextButton(
            onPressed: orders.loadMore(),
            child: Text('${orders.error['message']}'),
          ),
          children: [
            ForEach(
              orders.items,
              (order) => Text('${order['number']}'),
              key: (order) => order['id'],
            ),
          ],
        ),
      ),
    ).toJson();

    test('customScrollView with feed, endReached and state slots', () {
      final json = InlineScreen(
        id: 'test/orders-slivers',
        build: () => CustomScrollView(
          feed: orders,
          onEndReached: Do.set(filter, const .literal('all')),
          empty: const Text('No orders'),
          slivers: [
            SliverList(
              children: [
                ForEach(
                  orders.items,
                  (order) => Text('${order['number']}'),
                  key: (order) => order['id'],
                ),
              ],
            ),
          ],
        ),
      ).toJson();
      final root = json['root']! as Map<String, Object?>;
      expect(root['type'], 'customScrollView');
      expect(root['feed'], 'orders');
      expect((root['on']! as Map).keys, ['endReached']);
      expect((root['slots']! as Map).keys, ['empty']);
      expect(json['feeds'], contains('orders'));
      expect([
        for (final issue in tramaValidate(
          TramaDocument.parse(json),
          basicCatalog,
        ))
          if (issue.path.startsWith('root')) issue,
      ], isEmpty);
    });

    test(
      'generates feeds, the page action, the scrollable feed and the actions',
      () {
        final json = screenJson();
        expect(json['feeds'], {
          'orders': {
            'load': 'loadOrders',
            'by': 'cursor',
            'pageSize': 10,
            'key': 'item.id',
            'args': {
              'status': {r'$': 'filter'},
            },
          },
        });
        expect(json['state'], {'filter': 'open'});
        final actions = json['actions']! as Map<String, Object?>;
        expect(jsonEncode(actions['loadOrders']), contains('cursor'));
        final root = json['root']! as Map<String, Object?>;
        expect(root['on'], {
          'refresh': [
            {'do': 'refresh', 'feed': 'orders'},
          ],
        });
        final list =
            (root['children']! as List<Object?>).single!
                as Map<String, Object?>;
        expect(list['feed'], 'orders');
        expect(list['endReachedThreshold'], 5);
        expect((list['on']! as Map)['endReached'], isNotEmpty);
        final slots = list['slots']! as Map<String, Object?>;
        expect(slots.keys, ['empty', 'moreError']);
        expect(jsonEncode(slots['moreError']), contains('loadMore'));
        final item =
            (list['children']! as List<Object?>).single!
                as Map<String, Object?>;
        expect((item['for']! as Map)['each'], 'orders.items');

        final document = TramaDocument.parse(json);
        expect(document.feeds['orders']!.by, FeedPaging.cursor);
        final catalog = TramaCatalog.merge([
          basicCatalog,
          TramaCatalog(services: const [api]),
        ]);
        expect(tramaValidate(document, catalog), isEmpty);
      },
    );

    test('a feed named like a state, or two equal feeds, are rejected', () {
      final ordersState = state('orders', 0);
      expect(
        () => _json(
          Column(
            children: [
              Text('$ordersState'),
              ListView(feed: orders),
            ],
          ),
        ),
        throwsA(isA<AuthorException>()),
      );
      final outro = feed<Object?>(
        'orders',
        by: .page,
        load: (page) => Do.returns(const .literal(<Object?>[])),
      );
      expect(
        () => _json(
          Column(
            children: [
              ListView(feed: orders),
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

  test('HostSlot and Screen.shared go through parse and tramaValidate', () {
    final cart = state<Map<String, Object?>>('cart', {'total': 0});
    final json = InlineScreen(
      id: 'test/hybrid',
      shared: [cart],
      build: () => Column(
        children: [
          Text('total ${cart['total']}'),
          const HostSlot(name: 'promo', child: Text('no promo')),
        ],
      ),
    ).toJson();
    final document = TramaDocument.parse(json);
    expect(document.shared, ['cart']);
    expect(tramaValidate(document, basicCatalog), isEmpty);
  });
}
