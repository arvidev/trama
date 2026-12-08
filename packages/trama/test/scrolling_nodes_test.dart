// The components of group (c), scrolling and slivers: the specs derived
// from their `fromJson`, the JSON their `encode` writes and the nodes read
// back from it.
//
// The ForEach of these tests repeat plain texts and are compared with the
// JSON they write: they have no key on purpose.
// ignore_for_file: trama_lint/missing_foreach_key

import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/trama.dart'
    show Severity, TramaDocument, basicCatalog, tramaValidate;
import 'package:trama/widgets.dart';
import 'package:trama_core/renderer.dart' as rt;

import 'support/inline_screen.dart';

final flag = state('flag', false);
final count = state('count', 2);
final page = state<int?>('page', 0);
final items = state<List<Object?>>('items', []);

const _scroll = ['animateTo', 'jumpTo'];
const _feedSlots = [
  'loading',
  'error',
  'empty',
  'end',
  'loadingMore',
  'moreError',
];
const _clip = ['none', 'hardEdge', 'antiAlias', 'antiAliasWithSaveLayer'];

const _sliverAppBarProps = [
  'automaticallyImplyLeading',
  'automaticallyImplyActions',
  'elevation',
  'scrolledUnderElevation',
  'shadowColor',
  'surfaceTintColor',
  'forceElevated',
  'backgroundColor',
  'foregroundColor',
  'iconTheme',
  'actionsIconTheme',
  'primary',
  'centerTitle',
  'excludeHeaderSemantics',
  'titleSpacing',
  'collapsedHeight',
  'expandedHeight',
  'floating',
  'pinned',
  'snap',
  'stretch',
  'stretchTriggerOffset',
  'shape',
  'toolbarHeight',
  'leadingWidth',
  'toolbarTextStyle',
  'titleTextStyle',
  'systemOverlayStyle',
  'forceMaterialTransparency',
  'useDefaultSemanticsOrder',
  'clipBehavior',
  'actionsPadding',
];

ComponentSpec _spec(String name) => basicCatalog.components[name]!;

List<String> _required(Map<String, Prop> props) => [
  for (final MapEntry(:key, :value) in props.entries)
    if (value.required) key,
];

/// The JSON of [widget] alone, with its keys in the order they are
/// written, so the comparison also checks the order of the props.
String _encoded(Widget widget) => jsonEncode(
  InlineScreen(id: 'test/c', build: () => widget).toJson()['root'],
);

rt.TramaNode _node(Map<String, Object?> json) =>
    rt.DocumentCodec.node(json, 'root');

void main() {
  group('derived specs', () {
    test('every component of the group is in basicCatalog', () {
      for (final decode in scrollingNodes) {
        final spec = specOf(decode);
        expect(_spec(spec.name), same(spec), reason: spec.name);
      }
    });

    test('customScrollView', () {
      final spec = _spec('customScrollView');
      expect(spec.props.keys, [
        'scrollDirection',
        'reverse',
        'primary',
        'physics',
        'shrinkWrap',
        'center',
        'anchor',
        'scrollCacheExtent',
        'paintOrder',
        'dragStartBehavior',
        'keyboardDismissBehavior',
        'clipBehavior',
        'hitTestBehavior',
        'feed',
      ]);
      expect(spec.props['physics']!.type, PropType.scrollPhysics);
      expect(spec.props['scrollCacheExtent']!.type, PropType.scrollCacheExtent);
      expect((spec.props['paintOrder']!.type as OneOfType).values, [
        'firstIsTop',
        'lastIsTop',
      ]);
      expect((spec.props['scrollDirection']!.type as OneOfType).values, [
        'horizontal',
        'vertical',
      ]);
      expect(spec.variants, isEmpty);
      expect(spec.events, {'endReached'});
      expect(spec.slots, _feedSlots);
      expect(spec.children, ChildPolicy.many);
      expect(spec.methods.keys, _scroll);
      expect(
        spec.methods['animateTo']!.args.keys,
        ['offset', 'duration', 'curve'],
      );
    });

    test('dismissible', () {
      final spec = _spec('dismissible');
      expect(spec.props.keys, [
        'direction',
        'resizeDuration',
        'dismissThresholds',
        'movementDuration',
        'crossAxisEndOffset',
        'dragStartBehavior',
        'behavior',
      ]);
      expect((spec.props['direction']!.type as OneOfType).values, [
        'vertical',
        'horizontal',
        'endToStart',
        'startToEnd',
        'up',
        'down',
        'none',
      ]);
      expect(spec.props['resizeDuration']!.type, PropType.duration);
      expect(spec.props['dismissThresholds']!.type, PropType.map);
      expect(spec.events, ['confirmDismiss', 'resize', 'update', 'dismissed']);
      expect(spec.answers, {'confirmDismiss'});
      expect(spec.slots, ['background', 'secondaryBackground']);
      expect(spec.children, ChildPolicy.one);
      expect(spec.methods, isEmpty);
    });

    test('gridView: gridDelegate, count and extent', () {
      final spec = _spec('gridView');
      expect(_required(spec.props), ['gridDelegate']);
      expect(spec.props['gridDelegate']!.type, PropType.gridDelegate);
      expect(spec.props.keys, isNot(contains('crossAxisCount')));
      expect(spec.variants.keys, ['count', 'extent']);
      expect(_required(spec.variants['count']!), ['crossAxisCount']);
      expect(_required(spec.variants['extent']!), ['maxCrossAxisExtent']);
      expect(spec.variants['count']!.keys, [
        'scrollDirection',
        'reverse',
        'primary',
        'physics',
        'shrinkWrap',
        'padding',
        'crossAxisCount',
        'mainAxisSpacing',
        'crossAxisSpacing',
        'childAspectRatio',
        'mainAxisExtent',
        'addAutomaticKeepAlives',
        'addRepaintBoundaries',
        'addSemanticIndexes',
        'scrollCacheExtent',
        'dragStartBehavior',
        'keyboardDismissBehavior',
        'clipBehavior',
        'hitTestBehavior',
        'feed',
        'endReachedThreshold',
      ]);
      expect(spec.props.keys.skip(10).take(5), [
        'scrollCacheExtent',
        'dragStartBehavior',
        'clipBehavior',
        'keyboardDismissBehavior',
        'hitTestBehavior',
      ]);
      expect(spec.events, {'endReached'});
      expect(spec.slots, _feedSlots);
      expect(spec.methods.keys, _scroll);
    });

    test('listView: separator template and prototypeItem', () {
      final spec = _spec('listView');
      expect(spec.props.keys, [
        'scrollDirection',
        'reverse',
        'primary',
        'physics',
        'shrinkWrap',
        'padding',
        'itemExtent',
        'addAutomaticKeepAlives',
        'addRepaintBoundaries',
        'addSemanticIndexes',
        'scrollCacheExtent',
        'dragStartBehavior',
        'keyboardDismissBehavior',
        'clipBehavior',
        'hitTestBehavior',
        'feed',
        'endReachedThreshold',
      ]);
      expect(spec.slots, ['prototypeItem', 'separator', ..._feedSlots]);
      expect(spec.locals, {
        'separator': {'index'},
      });
      expect(spec.children, ChildPolicy.many);
      expect(spec.methods.keys, _scroll);
    });

    test('pageView: bind and the page methods', () {
      final spec = _spec('pageView');
      expect(spec.bind, PropType.integer);
      expect(spec.events, ['pageChanged', 'endReached']);
      expect(spec.methods.keys, [
        'animateToPage',
        'jumpToPage',
        'nextPage',
        'previousPage',
      ]);
      expect(spec.methods['jumpToPage']!.args['page']!.required, isTrue);
      expect((spec.props['clipBehavior']!.type as OneOfType).values, _clip);
      expect(spec.props.keys.last, 'endReachedThreshold');
    });

    test('singleChildScrollView, sliverPadding and sliverToBoxAdapter', () {
      expect(_spec('singleChildScrollView').children, ChildPolicy.one);
      expect(_spec('singleChildScrollView').props.keys, [
        'scrollDirection',
        'reverse',
        'padding',
        'primary',
        'physics',
        'dragStartBehavior',
        'clipBehavior',
        'hitTestBehavior',
        'keyboardDismissBehavior',
      ]);
      expect(_spec('singleChildScrollView').methods.keys, _scroll);
      expect(_required(_spec('sliverPadding').props), ['padding']);
      expect(_spec('sliverPadding').props['padding']!.type, PropType.insets);
      expect(_spec('sliverPadding').children, ChildPolicy.one);
      expect(_spec('sliverToBoxAdapter').props, isEmpty);
      expect(_spec('sliverToBoxAdapter').children, ChildPolicy.one);
    });

    test('sliverGrid: the variants and their props', () {
      final spec = _spec('sliverGrid');
      expect(spec.props.keys, ['gridDelegate', 'feed', 'endReachedThreshold']);
      expect(spec.variants.keys, ['count', 'extent', 'list']);
      expect(spec.variants['count']!.keys, [
        'crossAxisCount',
        'mainAxisSpacing',
        'crossAxisSpacing',
        'childAspectRatio',
        'feed',
        'endReachedThreshold',
      ]);
      expect(spec.variants['list']!.keys, [
        'gridDelegate',
        'addAutomaticKeepAlives',
        'addRepaintBoundaries',
        'addSemanticIndexes',
        'semanticIndexOffset',
        'feed',
        'endReachedThreshold',
      ]);
      expect(_required(spec.variants['extent']!), ['maxCrossAxisExtent']);
      expect(spec.slots, _feedSlots);
      expect(spec.methods, isEmpty);
    });

    test('sliverAppBar: medium and large take every prop', () {
      final spec = _spec('sliverAppBar');
      expect(spec.props.keys, _sliverAppBarProps);
      expect(spec.variants.keys, ['medium', 'large']);
      for (final variant in spec.variants.values) {
        expect(variant.keys, _sliverAppBarProps);
      }
      expect(spec.props['iconTheme']!.type, PropType.iconTheme);
      expect(spec.props['shape']!.type, PropType.shape);
      expect(
        spec.props['systemOverlayStyle']!.type,
        PropType.systemUiOverlayStyle,
      );
      expect(spec.events, {'stretchTrigger'});
      expect(spec.slots, ['leading', 'title', 'flexibleSpace', 'bottom']);
      expect(spec.listSlots, {'actions'});
      expect(spec.children, ChildPolicy.none);
    });

    test('refreshIndicator: adaptive and noSpinner, with show', () {
      final spec = _spec('refreshIndicator');
      expect(spec.props.keys, [
        'displacement',
        'edgeOffset',
        'color',
        'backgroundColor',
        'semanticsLabel',
        'semanticsValue',
        'strokeWidth',
        'triggerMode',
        'elevation',
      ]);
      expect(spec.variants.keys, ['adaptive', 'noSpinner']);
      expect(spec.variants['adaptive']!.keys, spec.props.keys);
      expect(spec.variants['noSpinner']!.keys, [
        'semanticsLabel',
        'semanticsValue',
        'triggerMode',
        'elevation',
      ]);
      expect(spec.events, ['refresh', 'statusChange']);
      expect(spec.children, ChildPolicy.one);
      expect(spec.methods.keys, ['show']);
      expect(spec.methods['show']!.args['atTop']!.type, PropType.boolean);
    });

    test('the new slivers', () {
      expect(_spec('sliverFillRemaining').props.keys, [
        'hasScrollBody',
        'fillOverscroll',
      ]);
      expect(_spec('sliverFillRemaining').children, ChildPolicy.one);

      final fixed = _spec('sliverFixedExtentList');
      expect(_required(fixed.props), ['itemExtent']);
      expect(fixed.props.keys, ['itemExtent', 'feed', 'endReachedThreshold']);
      expect(fixed.variants.keys, ['list']);
      expect(fixed.variants['list']!.keys, [
        'itemExtent',
        'addAutomaticKeepAlives',
        'addRepaintBoundaries',
        'addSemanticIndexes',
        'feed',
        'endReachedThreshold',
      ]);
      expect(fixed.events, {'endReached'});
      expect(fixed.slots, _feedSlots);
      expect(fixed.children, ChildPolicy.many);

      expect(_spec('sliverMainAxisGroup').props, isEmpty);
      expect(_spec('sliverMainAxisGroup').children, ChildPolicy.many);

      expect(_spec('sliverSafeArea').props.keys, [
        'left',
        'top',
        'right',
        'bottom',
        'minimum',
      ]);
      expect(_spec('sliverSafeArea').props['minimum']!.type, PropType.insets);
      expect(_spec('sliverSafeArea').children, ChildPolicy.one);

      final visibility = _spec('sliverVisibility');
      expect(visibility.props.keys, [
        'visible',
        'maintainState',
        'maintainAnimation',
        'maintainSize',
        'maintainSemantics',
        'maintainInteractivity',
      ]);
      expect(visibility.variants['maintain']!.keys, ['visible']);
      expect(visibility.slots, {'replacementSliver'});
      expect(visibility.children, ChildPolicy.one);

      expect(_spec('pinnedHeaderSliver').props, isEmpty);
      expect(_spec('pinnedHeaderSliver').children, ChildPolicy.one);
    });
  });

  group('encode', () {
    test('customScrollView: props in order, feed slots and slivers', () {
      expect(
        _encoded(
          CustomScrollView(
            key: const Key('feed'),
            scrollDirection: .horizontal,
            reverse: true,
            physics: 'bouncing',
            center: 'top',
            paintOrder: SliverPaintOrder.lastIsTop,
            clipBehavior: Clip.none,
            onEndReached: Do.set(count, count + const .literal(1)),
            empty: const Text('none'),
            slivers: const [SliverToBoxAdapter(child: Text('a'))],
          ),
        ),
        jsonEncode({
          'type': 'customScrollView',
          'id': 'feed',
          'scrollDirection': 'horizontal',
          'reverse': true,
          'physics': 'bouncing',
          'center': 'top',
          'paintOrder': 'lastIsTop',
          'clipBehavior': 'none',
          'on': {
            'endReached': [
              {
                'do': 'set',
                'path': 'count',
                'value': {r'$': 'count + 1'},
              },
            ],
          },
          'slots': {
            'empty': {'type': 'text', 'data': 'none'},
          },
          'children': [
            {
              'type': 'sliverToBoxAdapter',
              'children': [
                {'type': 'text', 'data': 'a'},
              ],
            },
          ],
        }),
      );
    });

    test('dismissible: durations, an answering event and the child', () {
      expect(
        _encoded(
          Dismissible(
            key: const Key('order'),
            direction: DismissDirection.endToStart,
            resizeDuration: const Duration(milliseconds: 50),
            dismissThresholds: const {DismissDirection.endToStart: 0.2},
            crossAxisEndOffset: 2,
            confirmDismiss: Do.returns(const .literal(true)),
            onDismissed: Do.set(flag, const .literal(true)),
            background: const Text('bg'),
            child: const Text('x'),
          ),
        ),
        jsonEncode({
          'type': 'dismissible',
          'id': 'order',
          'direction': 'endToStart',
          'resizeDuration': 50,
          'dismissThresholds': {'endToStart': 0.2},
          'crossAxisEndOffset': 2,
          'on': {
            'confirmDismiss': [
              {'do': 'return', 'value': true},
            ],
            'dismissed': [
              {'do': 'set', 'path': 'flag', 'value': true},
            ],
          },
          'slots': {
            'background': {'type': 'text', 'data': 'bg'},
          },
          'children': [
            {'type': 'text', 'data': 'x'},
          ],
        }),
      );
    });

    test('gridView: the three constructors', () {
      expect(
        _encoded(
          const GridView.count(
            crossAxisCount: 2,
            padding: .all(8),
            childAspectRatio: 2,
            clipBehavior: Clip.antiAlias,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            endReachedThreshold: 5,
            children: [Text('a')],
          ),
        ),
        jsonEncode({
          'type': 'gridView',
          'variant': 'count',
          'padding': 8,
          'clipBehavior': 'antiAlias',
          'keyboardDismissBehavior': 'onDrag',
          'crossAxisCount': 2,
          'childAspectRatio': 2,
          'endReachedThreshold': 5,
          'children': [
            {'type': 'text', 'data': 'a'},
          ],
        }),
      );
      expect(
        _encoded(
          const GridView.extent(maxCrossAxisExtent: 180, mainAxisExtent: 40),
        ),
        jsonEncode({
          'type': 'gridView',
          'variant': 'extent',
          'mainAxisExtent': 40,
          'maxCrossAxisExtent': 180,
        }),
      );
      expect(
        _encoded(
          const GridView(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
            ),
          ),
        ),
        jsonEncode({
          'type': 'gridView',
          'gridDelegate': {'crossAxisCount': 2},
        }),
      );
    });

    test('listView: separator template, prototypeItem and feed props', () {
      expect(
        _encoded(
          ListView(
            shrinkWrap: true,
            itemExtent: 48,
            hitTestBehavior: HitTestBehavior.translucent,
            endReachedThreshold: 2,
            prototypeItem: const Text('p'),
            separatorBuilder: (context, index) => Text('$index'),
            children: [ForEach(items, (item) => Text('$item'))],
          ),
        ),
        jsonEncode({
          'type': 'listView',
          'shrinkWrap': true,
          'itemExtent': 48,
          'hitTestBehavior': 'translucent',
          'endReachedThreshold': 2,
          'slots': {
            'prototypeItem': {'type': 'text', 'data': 'p'},
            'separator': {
              'type': 'text',
              'data': {r'$': r"'${index}'"},
            },
          },
          'children': [
            {
              'type': 'text',
              'for': {'each': 'items', 'as': '_1', 'index': '_2'},
              'data': {r'$': r"'${_1}'"},
            },
          ],
        }),
      );
    });

    test('pageView: bind, the events in order and the pages', () {
      expect(
        _encoded(
          PageView(
            scrollDirection: .vertical,
            pageSnapping: false,
            padEnds: false,
            onPageChanged: Do.set(count, const .literal(1)),
            onEndReached: Do.set(flag, const .literal(true)),
            bind: page,
            children: const [Text('a'), Text('b')],
          ),
        ),
        jsonEncode({
          'type': 'pageView',
          'bind': 'page',
          'scrollDirection': 'vertical',
          'pageSnapping': false,
          'padEnds': false,
          'on': {
            'pageChanged': [
              {'do': 'set', 'path': 'count', 'value': 1},
            ],
            'endReached': [
              {'do': 'set', 'path': 'flag', 'value': true},
            ],
          },
          'children': [
            {'type': 'text', 'data': 'a'},
            {'type': 'text', 'data': 'b'},
          ],
        }),
      );
    });

    test('singleChildScrollView, sliverPadding and sliverGrid', () {
      expect(
        _encoded(
          const SingleChildScrollView(
            key: Key('page'),
            padding: .all(16),
            primary: true,
            dragStartBehavior: DragStartBehavior.down,
            child: Text('x'),
          ),
        ),
        jsonEncode({
          'type': 'singleChildScrollView',
          'id': 'page',
          'padding': 16,
          'primary': true,
          'dragStartBehavior': 'down',
          'children': [
            {'type': 'text', 'data': 'x'},
          ],
        }),
      );
      expect(
        _encoded(
          const SliverPadding(
            padding: .all(4),
            sliver: SliverGrid.list(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 100,
              ),
              semanticIndexOffset: 1,
              addRepaintBoundaries: false,
            ),
          ),
        ),
        jsonEncode({
          'type': 'sliverPadding',
          'padding': 4,
          'children': [
            {
              'type': 'sliverGrid',
              'variant': 'list',
              'gridDelegate': {'maxCrossAxisExtent': 100},
              'addRepaintBoundaries': false,
              'semanticIndexOffset': 1,
            },
          ],
        }),
      );
      expect(
        _encoded(
          const SliverGrid.count(crossAxisCount: 2, mainAxisSpacing: 4),
        ),
        jsonEncode({
          'type': 'sliverGrid',
          'variant': 'count',
          'crossAxisCount': 2,
          'mainAxisSpacing': 4,
        }),
      );
    });

    test('the new slivers', () {
      expect(
        _encoded(
          SliverMainAxisGroup(
            slivers: [
              const PinnedHeaderSliver(child: Text('h')),
              const SliverFixedExtentList.list(
                itemExtent: 56,
                addSemanticIndexes: false,
                children: [Text('a')],
              ),
              SliverVisibility.maintain(
                visible: flag,
                replacementSliver: const SliverToBoxAdapter(),
                sliver: const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Text('r'),
                ),
              ),
              SliverSafeArea(
                top: false,
                minimum: const .all(8),
                sliver: SliverVisibility(
                  visible: flag.not(),
                  maintainState: true,
                  sliver: const SliverToBoxAdapter(child: Text('s')),
                ),
              ),
            ],
          ),
        ),
        jsonEncode({
          'type': 'sliverMainAxisGroup',
          'children': [
            {
              'type': 'pinnedHeaderSliver',
              'children': [
                {'type': 'text', 'data': 'h'},
              ],
            },
            {
              'type': 'sliverFixedExtentList',
              'variant': 'list',
              'itemExtent': 56,
              'addSemanticIndexes': false,
              'children': [
                {'type': 'text', 'data': 'a'},
              ],
            },
            {
              'type': 'sliverVisibility',
              'variant': 'maintain',
              'visible': {r'$': 'flag'},
              'slots': {
                'replacementSliver': {'type': 'sliverToBoxAdapter'},
              },
              'children': [
                {
                  'type': 'sliverFillRemaining',
                  'hasScrollBody': false,
                  'children': [
                    {'type': 'text', 'data': 'r'},
                  ],
                },
              ],
            },
            {
              'type': 'sliverSafeArea',
              'top': false,
              'minimum': 8,
              'children': [
                {
                  'type': 'sliverVisibility',
                  'visible': {r'$': '!flag'},
                  'maintainState': true,
                  'children': [
                    {
                      'type': 'sliverToBoxAdapter',
                      'children': [
                        {'type': 'text', 'data': 's'},
                      ],
                    },
                  ],
                },
              ],
            },
          ],
        }),
      );
    });

    test('sliverAppBar: variant, slots before the list slot', () {
      expect(
        _encoded(
          SliverAppBar.large(
            pinned: true,
            expandedHeight: 200,
            clipBehavior: Clip.hardEdge,
            onStretchTrigger: Do.set(count, const .literal(0)),
            title: const Text('Orders'),
            bottom: const Text('b'),
            actions: const [Text('a')],
          ),
        ),
        jsonEncode({
          'type': 'sliverAppBar',
          'variant': 'large',
          'expandedHeight': 200,
          'pinned': true,
          'clipBehavior': 'hardEdge',
          'on': {
            'stretchTrigger': [
              {'do': 'set', 'path': 'count', 'value': 0},
            ],
          },
          'slots': {
            'title': {'type': 'text', 'data': 'Orders'},
            'bottom': {'type': 'text', 'data': 'b'},
            'actions': [
              {'type': 'text', 'data': 'a'},
            ],
          },
        }),
      );
      expect(
        _encoded(const SliverAppBar(floating: true, snap: true)),
        jsonEncode({'type': 'sliverAppBar', 'floating': true, 'snap': true}),
      );
    });

    test('refreshIndicator: the variants and both events', () {
      expect(
        _encoded(
          RefreshIndicator.noSpinner(
            key: const Key('pull'),
            onRefresh: Do.set(flag, const .literal(true)),
            onStatusChange: Do.set(count, const .literal(1)),
            triggerMode: RefreshIndicatorTriggerMode.anywhere,
            child: const Text('x'),
          ),
        ),
        jsonEncode({
          'type': 'refreshIndicator',
          'variant': 'noSpinner',
          'id': 'pull',
          'triggerMode': 'anywhere',
          'on': {
            'refresh': [
              {'do': 'set', 'path': 'flag', 'value': true},
            ],
            'statusChange': [
              {'do': 'set', 'path': 'count', 'value': 1},
            ],
          },
          'children': [
            {'type': 'text', 'data': 'x'},
          ],
        }),
      );
      expect(
        _encoded(
          const RefreshIndicator.adaptive(
            displacement: 60,
            semanticsLabel: 'Pull',
            child: Text('x'),
          ),
        ),
        jsonEncode({
          'type': 'refreshIndicator',
          'variant': 'adaptive',
          'displacement': 60,
          'semanticsLabel': 'Pull',
          'children': [
            {'type': 'text', 'data': 'x'},
          ],
        }),
      );
    });

    test('a scrollable with a feed writes its name and the feed', () {
      final orders = feed<Object?>(
        'orders',
        by: .page,
        load: (page) => Do.returns(const .literal(<Object?>[])),
      );
      final json = InlineScreen(
        id: 'test/c-feed',
        build: () => GridView.extent(
          maxCrossAxisExtent: 100,
          feed: orders,
          loadingMore: const Text('...'),
          children: [ForEach(orders.items, (o) => Text('$o'), key: (o) => o)],
        ),
      ).toJson();
      final root = json['root']! as Map<String, Object?>;
      expect(root['feed'], 'orders');
      expect((root['slots']! as Map).keys, ['loadingMore']);
      expect(json['feeds'], contains('orders'));
    });

    test('a single child takes no ForEach', () {
      expect(
        () => _encoded(
          SliverToBoxAdapter(
            child: ForEach(items, (item) => Text('$item')),
          ),
        ),
        throwsA(isA<AuthorException>()),
      );
    });
  });

  group('round trip', () {
    test('what encode writes validates against basicCatalog', () {
      final json = InlineScreen(
        id: 'test/c-all',
        build: () => RefreshIndicator(
          onRefresh: Do.set(flag, const .literal(false)),
          child: CustomScrollView(
            slivers: [
              const SliverAppBar.medium(title: Text('t')),
              const PinnedHeaderSliver(child: Text('h')),
              SliverPadding(
                padding: const .all(8),
                sliver: SliverGrid.extent(
                  maxCrossAxisExtent: 120,
                  children: [ForEach(items, (item) => Text('$item'))],
                ),
              ),
              SliverFixedExtentList(
                itemExtent: 40,
                children: [ForEach(items, (item) => Text('$item'))],
              ),
              const SliverToBoxAdapter(
                child: SingleChildScrollView(child: Text('s')),
              ),
              SliverToBoxAdapter(
                child: Dismissible(
                  key: const Key('d'),
                  onDismissed: Do.set(flag, const .literal(true)),
                  child: const Text('d'),
                ),
              ),
              SliverSafeArea(
                sliver: SliverVisibility(
                  visible: flag,
                  sliver: const SliverFillRemaining(child: Text('f')),
                ),
              ),
              SliverToBoxAdapter(
                child: PageView(bind: page, children: const [Text('p')]),
              ),
              SliverMainAxisGroup(
                slivers: [
                  SliverList(
                    children: [ForEach(items, (item) => Text('$item'))],
                  ),
                ],
              ),
              const SliverToBoxAdapter(
                child: GridView(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                  ),
                  shrinkWrap: true,
                ),
              ),
              SliverToBoxAdapter(
                child: ListView(
                  shrinkWrap: true,
                  separatorBuilder: (context, index) => const Text('-'),
                ),
              ),
            ],
          ),
        ),
      ).toJson();
      final issues = [
        for (final issue in tramaValidate(
          TramaDocument.parse(jsonDecode(jsonEncode(json)) as Object),
          basicCatalog,
        ))
          if (issue.severity == Severity.error) issue,
      ];
      expect(issues, isEmpty);
    });

    test('decoding reads the variant, the values and the handles', () {
      final json = jsonDecode(
        _encoded(
          GridView.count(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            onEndReached: Do.set(flag, const .literal(true)),
            loading: const Text('...'),
            children: const [Text('a'), Text('b')],
          ),
        ),
      ) as Map<String, Object?>;
      final grid = rt.decodeNode(GridView.fromJson, _node(json));
      expect(grid.variant, 'count');
      expect(grid.crossAxisCount, 3);
      expect(grid.mainAxisSpacing, 8.0);
      expect(grid.gridDelegate, isNull);
      expect(grid.maxCrossAxisExtent, isNull);
      expect(grid.onEndReached, isA<rt.NodeEvent>());
      expect((grid.loading! as rt.NodeRef).slot, 'loading');
      expect(grid.children, hasLength(2));
    });

    test('decoding the other constructors', () {
      final list = rt.decodeNode(
        ListView.fromJson,
        _node({
          'type': 'listView',
          'itemExtent': 40,
          'feed': 'orders',
          'slots': {
            'separator': {'type': 'text', 'data': '-'},
          },
        }),
      );
      expect(list.itemExtent, 40.0);
      expect(list.feed, isNull);
      expect(list.feedName, 'orders');
      expect(rt.templateOf(list.separatorBuilder)!.locals, ['index']);

      final pages = rt.decodeNode(
        PageView.fromJson,
        _node({'type': 'pageView', 'bind': 'page'}),
      );
      expect(rt.compiledBindOf(pages.bind)!.source, 'page');

      final bar = rt.decodeNode(
        SliverAppBar.fromJson,
        _node({
          'type': 'sliverAppBar',
          'variant': 'large',
          'pinned': false,
          'slots': {
            'actions': [
              {'type': 'text', 'data': 'a'},
            ],
          },
        }),
      );
      expect(bar.variant, 'large');
      expect(bar.pinned, isFalse);
      expect(bar.actions, hasLength(1));

      final refresh = rt.decodeNode(
        RefreshIndicator.fromJson,
        _node({
          'type': 'refreshIndicator',
          'variant': 'noSpinner',
          'triggerMode': 'anywhere',
          'on': {
            'statusChange': [
              {'do': 'set', 'path': 'flag', 'value': true},
            ],
          },
        }),
      );
      expect(refresh.variant, 'noSpinner');
      expect(refresh.triggerMode, RefreshIndicatorTriggerMode.anywhere);
      expect(refresh.onStatusChange, isA<rt.NodeEvent>());
      expect(refresh.child, isA<NoWidget>());
      expect(refresh.displacement, isNull);

      final visibility = rt.decodeNode(
        SliverVisibility.fromJson,
        _node({
          'type': 'sliverVisibility',
          'variant': 'maintain',
          'visible': false,
          'children': [
            {'type': 'sliverToBoxAdapter'},
          ],
        }),
      );
      expect(visibility.variant, 'maintain');
      expect(visibility.visible!.value, isFalse);
      expect(visibility.sliver, isA<rt.NodeRef>());
      expect(visibility.maintainState, isNull);

      final dismissible = rt.decodeNode(
        Dismissible.fromJson,
        _node({
          'type': 'dismissible',
          'direction': 'up',
          'resizeDuration': 120,
        }),
      );
      expect(dismissible.direction, DismissDirection.up);
      expect(dismissible.resizeDuration, const Duration(milliseconds: 120));
    });
  });
}
