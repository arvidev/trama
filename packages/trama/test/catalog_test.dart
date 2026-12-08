import 'package:test/test.dart';
import 'package:trama/trama.dart';

const _withoutMaterial = [
  'align',
  'aspectRatio',
  'center',
  'clipOval',
  'clipRRect',
  'column',
  'constrainedBox',
  'container',
  'decoratedBox',
  'expanded',
  'fittedBox',
  'flexible',
  'fractionallySizedBox',
  'indexedStack',
  'layoutBuilder',
  'opacity',
  'padding',
  'positioned',
  'row',
  'safeArea',
  'sizedBox',
  'spacer',
  'stack',
  'transform',
  'visibility',
  'wrap',
  'icon',
  'image',
  'text',
  'textSpan',
  'customScrollView',
  'dismissible',
  'gridView',
  'listView',
  'pageView',
  'singleChildScrollView',
  'sliverGrid',
  'sliverList',
  'sliverPadding',
  'sliverToBoxAdapter',
  'sliverFillRemaining',
  'sliverFixedExtentList',
  'sliverMainAxisGroup',
  'sliverSafeArea',
  'sliverVisibility',
  'pinnedHeaderSliver',
  'animatedContainer',
  'animatedCrossFade',
  'animatedOpacity',
  'animatedSize',
  'animatedSwitcher',
  'hero',
  'gestureDetector',
  'popScope',
  'semantics',
  'radioGroup',
];

const _block5 = [
  'appBar',
  'backButton',
  'bottomAppBar',
  'bottomNavigationBar',
  'bottomNavigationBarItem',
  'closeButton',
  'defaultTabController',
  'drawer',
  'drawerHeader',
  'navigationBar',
  'navigationDestination',
  'navigationDrawer',
  'navigationDrawerDestination',
  'scaffold',
  'sliverAppBar',
  'tab',
  'tabBar',
  'tabBarView',
  'card',
  'divider',
  'expansionTile',
  'inkWell',
  'listTile',
  'verticalDivider',
  'selectableText',
  'tooltip',
  'alertDialog',
  'dialog',
  'simpleDialog',
  'simpleDialogOption',
  'snackBar',
  'snackBarAction',
  'circularProgressIndicator',
  'linearProgressIndicator',
  'refreshIndicator',
];

const _block6 = [
  'elevatedButton',
  'filledButton',
  'floatingActionButton',
  'iconButton',
  'outlinedButton',
  'popupMenuButton',
  'popupMenuDivider',
  'popupMenuItem',
  'segmentedButton',
  'textButton',
  'actionChip',
  'chip',
  'choiceChip',
  'filterChip',
  'inputChip',
  'calendarDatePicker',
  'checkbox',
  'checkboxListTile',
  'radio',
  'radioListTile',
  'slider',
  'switch',
  'switchListTile',
  'dropdownButton',
  'dropdownMenuItem',
  'dropdownMenu',
  'textField',
];

const _block6Config = ['dropdownMenuEntry', 'buttonSegment'];

const _block7 = [
  'form',
  'formField',
  'textFormField',
  'dropdownButtonFormField',
  'dropdownMenuFormField',
  'inputDatePickerFormField',
];

const _feedSlots = {
  'loading',
  'error',
  'empty',
  'end',
  'loadingMore',
  'moreError',
};

void main() {
  group('basicCatalog', () {
    test('has the components with Flutter names', () {
      expect(
        basicCatalog.components.keys,
        unorderedEquals([
          ..._withoutMaterial,
          ..._block5,
          ..._block6,
          ..._block6Config,
          ..._block7,
          'defer',
          'builderChild',
          'hostSlot',
        ]),
      );
      expect(basicCatalog.actions.keys, [
        for (final spec in [...sdkActionSpecs, ...materialActionSpecs])
          spec.name,
      ]);
      for (final spec in [...sdkActionSpecs, ...materialActionSpecs]) {
        expect(basicCatalog.actions[spec.name], same(spec));
      }
    });

    test('names have no dot and version 1', () {
      for (final spec in basicCatalog.components.values) {
        expect(spec.name, isNot(contains('.')));
        expect(spec.version, 1);
      }
    });

    test('every built-in function spec has an implementation and arity', () {
      expect([
        for (final d in coreFunctionDefinitions) d.spec,
      ], orderedEquals(coreFunctionSpecs));
      expect(basicCatalog.functions.length, coreFunctionSpecs.length);
      for (final spec in basicCatalog.functions.values) {
        expect(spec.minArgs, isNotNull, reason: spec.name);
      }
    });

    test('an icon is the code point of its glyph', () {
      expect(
        basicCatalog.components['icon']!.props['icon']!.type,
        PropType.icon,
      );
      expect(
        PropType.icon.accepts({
          'codePoint': 0xe5d5,
          'fontFamily': 'MaterialIcons',
        }),
        isTrue,
      );
      expect(PropType.icon.accepts('refresh'), isFalse);
    });

    test('props, events and slots with Flutter names', () {
      expect(
        basicCatalog.components['column']!.props.keys,
        contains('mainAxisAlignment'),
      );
      expect(
        (basicCatalog.components['column']!.props['mainAxisAlignment']!.type
                as OneOfType)
            .values,
        contains('spaceBetween'),
      );
      expect(basicCatalog.components['text']!.props['data']!.required, isTrue);
      expect(
        basicCatalog.components['text']!.props['style']!.type,
        same(PropType.textStyle),
      );
      expect(
        basicCatalog.components['container']!.props['decoration']!.type,
        PropType.boxDecoration,
      );
      expect(basicCatalog.components['filledButton']!.events, {
        'pressed',
        'longPress',
        'hover',
        'focusChange',
      });
      expect(
        basicCatalog.components['filledButton']!.props.keys,
        contains('enabled'),
      );
      expect(basicCatalog.components['textField']!.events, {
        'changed',
        'submitted',
        'editingComplete',
        'tap',
        'tapOutside',
        'tapUpOutside',
      });
      expect(basicCatalog.components['textField']!.bind, PropType.string);
      expect(
        basicCatalog.components['textField']!.slots,
        containsAll(['prefixIcon', 'suffixIcon']),
      );
      expect(basicCatalog.components['checkbox']!.bind, PropType.boolean);
      expect(
        basicCatalog.components['checkbox']!.props['value']!.required,
        isFalse,
      );
    });

    test('named constructors become variants', () {
      expect(basicCatalog.components['filledButton']!.variants.keys, [
        'icon',
        'tonal',
        'tonalIcon',
      ]);
      expect(
        basicCatalog.components['filledButton']!.variants['icon']!.keys,
        contains('iconAlignment'),
      );
      expect(
        basicCatalog.components['image']!.variants['network']!['src']!.required,
        isTrue,
      );
      expect(
        basicCatalog.components['image']!.variants['asset']!['name']!.required,
        isTrue,
      );
      expect(
        basicCatalog.components['sizedBox']!.variants.keys,
        containsAll(['expand', 'square']),
      );
      expect(basicCatalog.components['sizedBox']!.variants['square']!.keys, [
        'dimension',
      ]);
    });

    test('builders become slots with locals; methods and parent rules', () {
      expect(basicCatalog.components['image']!.locals['error'], {
        'error',
        'stackTrace',
      });
      expect(basicCatalog.components['image']!.locals['loading'], {
        'loadingProgress',
      });
      expect(basicCatalog.components['listView']!.locals['separator'], {
        'index',
      });
      expect(basicCatalog.components['listView']!.methods.keys, [
        'animateTo',
        'jumpTo',
      ]);
      expect(
        basicCatalog
            .components['listView']!
            .methods['animateTo']!
            .args['curve']!
            .type,
        PropType.curve,
      );
      expect(basicCatalog.components['singleChildScrollView']!.methods.keys, [
        'animateTo',
        'jumpTo',
      ]);
      expect(basicCatalog.components['textField']!.methods.keys, [
        'requestFocus',
        'unfocus',
        'animateTo',
        'jumpTo',
      ]);
      expect(basicCatalog.components['expanded']!.parent, {'row', 'column'});
      expect(basicCatalog.components['expanded']!.children, ChildPolicy.one);
    });

    test('a document with Flutter names passes validation', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'state': {'email': ''},
        'root': {
          'type': 'column',
          'mainAxisAlignment': 'spaceBetween',
          'children': [
            {
              'type': 'textField',
              'id': 'email',
              'bind': 'email',
              'keyboardType': 'emailAddress',
              'decoration': {'labelText': 'E-mail'},
              'slots': {
                'prefixIcon': {
                  'type': 'icon',
                  'icon': {'codePoint': 58307, 'fontFamily': 'MaterialIcons'},
                },
              },
            },
            {
              'type': 'row',
              'children': [
                {
                  'type': 'expanded',
                  'children': [
                    {
                      'type': 'filledButton',
                      'variant': 'icon',
                      'on': {
                        'pressed': [
                          {'do': 'requestFocus', 'target': 'email'},
                        ],
                      },
                      'slots': {
                        'icon': {
                          'type': 'icon',
                          'icon': {
                            'codePoint': 58737,
                            'fontFamily': 'MaterialIcons',
                            'matchTextDirection': true,
                          },
                        },
                        'label': {'type': 'text', 'data': 'Send'},
                      },
                    },
                  ],
                },
              ],
            },
          ],
        },
      });
      expect(tramaValidate(document, basicCatalog), isEmpty);
    });

    test('block 2: full props, variants, events and rules', () {
      expect(_withoutMaterial, hasLength(56));
      expect(basicCatalog.components['text']!.variants.keys, ['rich']);
      expect(basicCatalog.components['text']!.slots, {'textSpan'});
      expect(
        basicCatalog.components['text']!.props.keys,
        containsAll(['strutStyle', 'textScaler']),
      );
      expect(
        basicCatalog.components['text']!.props.keys,
        isNot(contains('textScaleFactor')),
      );
      expect(basicCatalog.components['textSpan']!.events, {
        'enter',
        'exit',
        'tap',
      });
      expect(basicCatalog.components['textSpan']!.childTypes, {'textSpan'});
      expect(
        basicCatalog.components['container']!.props['transform']!.type,
        PropType.matrix4,
      );
      expect(basicCatalog.components['positioned']!.variants.keys, [
        'fromRect',
        'fromRelativeRect',
        'fill',
        'directional',
      ]);
      expect(
        basicCatalog
            .components['positioned']!
            .variants['fromRect']!['rect']!
            .type,
        PropType.rect,
      );
      expect(
        basicCatalog
            .components['positioned']!
            .variants['fromRelativeRect']!['rect']!
            .type,
        PropType.relativeRect,
      );
      expect(basicCatalog.components['positioned']!.parent, {
        'stack',
        'indexedStack',
      });
      expect(basicCatalog.components['flexible']!.parent, {'row', 'column'});
      expect(basicCatalog.components['spacer']!.parent, {'row', 'column'});
      expect(basicCatalog.components['transform']!.variants.keys, [
        'rotate',
        'translate',
        'scale',
        'flip',
      ]);
      expect(basicCatalog.components['image']!.variants.keys, [
        'network',
        'file',
        'asset',
        'memory',
      ]);
      expect(
        basicCatalog.components['image']!.variants['memory']!['bytes']!.type,
        PropType.bytes,
      );
      expect(
        basicCatalog.components['image']!.variants['network']!['headers']!.type,
        PropType.map,
      );
      expect(basicCatalog.components['layoutBuilder']!.locals, {
        'children': {'constraints'},
      });
      expect(
        basicCatalog.components['layoutBuilder']!.children,
        ChildPolicy.one,
      );
      expect(
        basicCatalog.components['gridView']!.props['gridDelegate']!.required,
        isTrue,
      );
      expect(
        basicCatalog.components['gridView']!.props['gridDelegate']!.type,
        PropType.gridDelegate,
      );
      expect(
        basicCatalog
            .components['gridView']!
            .variants['count']!['crossAxisCount']!
            .required,
        isTrue,
      );
      expect(
        basicCatalog.components['listView']!.props['physics']!.type,
        PropType.scrollPhysics,
      );
      expect(basicCatalog.components['listView']!.slots, {
        'prototypeItem',
        'separator',
        ..._feedSlots,
      });
      expect(basicCatalog.components['pageView']!.bind, PropType.integer);
      expect(basicCatalog.components['pageView']!.events, {
        'pageChanged',
        'endReached',
      });
      expect(basicCatalog.components['pageView']!.methods.keys, [
        'animateToPage',
        'jumpToPage',
        'nextPage',
        'previousPage',
      ]);
      expect(basicCatalog.components['customScrollView']!.methods.keys, [
        'animateTo',
        'jumpTo',
      ]);
      expect(basicCatalog.components['sliverList']!.locals['separator'], {
        'index',
      });
      expect(
        basicCatalog.components['sliverPadding']!.children,
        ChildPolicy.one,
      );
      expect(basicCatalog.components['dismissible']!.events, {
        'confirmDismiss',
        'resize',
        'update',
        'dismissed',
      });
      expect(basicCatalog.components['dismissible']!.answers, {
        'confirmDismiss',
      });
      expect(basicCatalog.components['dismissible']!.slots, {
        'background',
        'secondaryBackground',
      });
      expect(basicCatalog.components['animatedCrossFade']!.slots, {
        'firstChild',
        'secondChild',
      });
      expect(basicCatalog.components['animatedContainer']!.events, {'end'});
      expect(
        basicCatalog
            .components['animatedContainer']!
            .props['duration']!
            .required,
        isTrue,
      );
      expect(
        basicCatalog.components['animatedSwitcher']!.children,
        ChildPolicy.many,
      );
      expect(basicCatalog.components['hero']!.props['tag']!.required, isTrue);
      expect(basicCatalog.components['gestureDetector']!.events, hasLength(58));
      expect(basicCatalog.components['popScope']!.events, {
        'popInvokedWithResult',
      });
      expect(
        basicCatalog.components['semantics']!.events,
        containsAll(['tap', 'setText', 'focus']),
      );
      expect(
        basicCatalog.components['semantics']!.props.keys,
        containsAll(['onTapHint', 'role']),
      );
      expect(basicCatalog.components['semantics']!.variants, isEmpty);
      expect(basicCatalog.components['radioGroup']!.bind, PropType.any);
      expect(basicCatalog.components['visibility']!.variants.keys, [
        'maintain',
      ]);
      expect(basicCatalog.components['visibility']!.slots, {'replacement'});
    });

    test('block 5: bars, surfaces, dialogs and progress', () {
      expect(_block5, hasLength(35));
      expect(
        basicCatalog.components['scaffold']!.slots,
        containsAll(['appBar', 'body', 'drawer']),
      );
      expect(basicCatalog.components['scaffold']!.listSlots, {
        'persistentFooterButtons',
      });
      expect(basicCatalog.components['scaffold']!.events, {
        'drawerChanged',
        'endDrawerChanged',
      });
      expect(basicCatalog.components['scaffold']!.methods.keys, [
        'openDrawer',
        'openEndDrawer',
        'closeDrawer',
        'closeEndDrawer',
      ]);
      expect(
        basicCatalog
            .components['scaffold']!
            .props['floatingActionButtonLocation']!
            .type
            .accepts(
              'centerDocked',
            ),
        isTrue,
      );
      expect(basicCatalog.components['appBar']!.listSlots, {'actions'});
      expect(
        basicCatalog.components['appBar']!.slots,
        containsAll(['leading', 'title', 'bottom']),
      );
      expect(
        basicCatalog.components['appBar']!.props['iconTheme']!.type,
        PropType.iconTheme,
      );
      expect(
        basicCatalog.components['appBar']!.props['systemOverlayStyle']!.type,
        PropType.systemUiOverlayStyle,
      );
      expect(basicCatalog.components['sliverAppBar']!.variants.keys, [
        'medium',
        'large',
      ]);
      expect(basicCatalog.components['sliverAppBar']!.events, {
        'stretchTrigger',
      });
      expect(
        basicCatalog.components['bottomAppBar']!.props['shape']!.type.accepts(
          'x',
        ),
        isFalse,
      );
      expect(
        basicCatalog.components['bottomNavigationBar']!.bind,
        PropType.integer,
      );
      expect(basicCatalog.components['bottomNavigationBar']!.listSlots, {
        'items',
      });
      expect(basicCatalog.components['bottomNavigationBarItem']!.slots, {
        'icon',
        'activeIcon',
      });
      expect(basicCatalog.components['navigationBar']!.listSlots, {
        'destinations',
      });
      expect(basicCatalog.components['navigationBar']!.events, {
        'destinationSelected',
      });
      expect(basicCatalog.components['navigationDestination']!.ancestor, {
        'navigationBar',
      });
      expect(
        basicCatalog.components['navigationDrawer']!.bind,
        PropType.integer,
      );
      expect(basicCatalog.components['navigationDrawerDestination']!.parent, {
        'navigationDrawer',
      });
      expect(basicCatalog.components['defaultTabController']!.methods.keys, [
        'animateTo',
      ]);
      expect(basicCatalog.components['tabBar']!.variants.keys, ['secondary']);
      expect(basicCatalog.components['tabBar']!.listSlots, {'tabs'});
      expect(basicCatalog.components['tabBar']!.events, {
        'tap',
        'hover',
        'focusChange',
      });
      expect(basicCatalog.components['tabBar']!.bind, PropType.integer);
      expect(basicCatalog.components['tabBarView']!.methods.keys, [
        'animateTo',
      ]);
      expect(basicCatalog.components['card']!.variants.keys, [
        'filled',
        'outlined',
      ]);
      expect(basicCatalog.components['expansionTile']!.bind, PropType.boolean);
      expect(basicCatalog.components['expansionTile']!.methods.keys, [
        'expand',
        'collapse',
      ]);
      expect(
        basicCatalog
            .components['expansionTile']!
            .props['expansionAnimationStyle']!
            .type,
        PropType.animationStyle,
      );
      expect(
        basicCatalog.components['listTile']!.props['visualDensity']!.type
            .accepts('compact'),
        isTrue,
      );
      expect(basicCatalog.components['listTile']!.methods.keys, [
        'requestFocus',
        'unfocus',
      ]);
      expect(basicCatalog.components['inkWell']!.events, hasLength(17));
      expect(basicCatalog.components['selectableText']!.variants.keys, [
        'rich',
      ]);
      expect(basicCatalog.components['selectableText']!.slots, {'textSpan'});
      expect(basicCatalog.components['tooltip']!.slots, {'richMessage'});
      expect(basicCatalog.components['alertDialog']!.listSlots, {'actions'});
      expect(basicCatalog.components['dialog']!.variants.keys, ['fullscreen']);
      expect(basicCatalog.components['snackBar']!.slots, {'content', 'action'});
      expect(
        basicCatalog.components['snackBarAction']!.props['label']!.required,
        isTrue,
      );
      expect(basicCatalog.components['refreshIndicator']!.variants.keys, [
        'adaptive',
        'noSpinner',
      ]);
      expect(basicCatalog.components['refreshIndicator']!.methods.keys, [
        'show',
      ]);
      expect(
        basicCatalog.components['circularProgressIndicator']!.props.keys,
        contains('trackGap'),
      );
    });

    test('adaptive variant with the props of the adaptive constructor', () {
      expect(
        basicCatalog.components['switch']!.variants['adaptive']!.keys,
        contains('applyCupertinoTheme'),
      );
      expect(
        basicCatalog.components['switch']!.props.keys,
        isNot(contains('applyCupertinoTheme')),
      );
      expect(
        basicCatalog.components['slider']!.variants['adaptive']!.keys,
        isNot(contains('padding')),
      );
      expect(
        basicCatalog.components['slider']!.props.keys,
        contains('padding'),
      );
      expect(
        basicCatalog
            .components['circularProgressIndicator']!
            .variants['adaptive']!
            .keys,
        isNot(contains('color')),
      );
      expect(
        basicCatalog.components['radio']!.variants['adaptive']!.keys,
        contains('useCupertinoCheckmarkStyle'),
      );
      expect(
        basicCatalog.components['alertDialog']!.variants['adaptive']!.keys,
        containsAll(['insetAnimationDuration', 'insetAnimationCurve']),
      );
      for (final spec in [
        basicCatalog.components['checkbox']!,
        basicCatalog.components['checkboxListTile']!,
        basicCatalog.components['radioListTile']!,
        basicCatalog.components['switchListTile']!,
        basicCatalog.components['refreshIndicator']!,
      ]) {
        expect(spec.variants.keys, contains('adaptive'), reason: spec.name);
      }
      final document = TramaDocument.parse({
        'sdui': 1,
        'state': {'on': false},
        'root': {
          'type': 'column',
          'children': [
            {'type': 'switch', 'bind': 'on', 'applyCupertinoTheme': true},
            {
              'type': 'switch',
              'variant': 'adaptive',
              'bind': 'on',
              'applyCupertinoTheme': true,
            },
          ],
        },
      });
      expect(
        tramaValidate(document, basicCatalog).map((issue) => issue.path),
        ['root.children[0].applyCupertinoTheme'],
      );
    });

    test('selectableDayPredicate of the actions reads the local day', () {
      expect(MaterialActionSpecs.showDatePicker.locals, {
        'selectableDayPredicate': {'day'},
      });
      expect(MaterialActionSpecs.showDateRangePicker.locals, {
        'selectableDayPredicate': {'day', 'selectedStartDay', 'selectedEndDay'},
      });
      final document = TramaDocument.parse({
        'sdui': 1,
        'root': {
          'type': 'textButton',
          'on': {
            'pressed': [
              {
                'do': 'showDatePicker',
                'firstDate': '2026-01-01',
                'lastDate': '2026-12-31',
                'selectableDayPredicate': {r'$': "day != '2026-12-25'"},
              },
              {
                'do': 'showTimePicker',
                'initialTime': '08:30',
                'helpText': {r'$': 'day'},
              },
            ],
          },
          'children': [
            {'type': 'text', 'data': 'A'},
          ],
        },
      });
      expect(
        tramaValidate(document, basicCatalog).map((issue) => issue.path),
        ['root.on.pressed[1].helpText'],
      );
    });

    test('block 5: Material actions with Flutter names', () {
      expect(materialActionSpecs.map((spec) => spec.name), [
        'showDialog',
        'showAdaptiveDialog',
        'showModalBottomSheet',
        'showSnackBar',
        'hideCurrentSnackBar',
        'removeCurrentSnackBar',
        'clearSnackBars',
        'showDatePicker',
        'showDateRangePicker',
        'showTimePicker',
      ]);
      expect(
        MaterialActionSpecs.showDialog.args.keys,
        containsAll([...SdkActionSpecs.contentArgs.keys, 'barrierDismissible']),
      );
      expect(
        MaterialActionSpecs.showModalBottomSheet.args['shape']!.type,
        PropType.shape,
      );
      expect(
        MaterialActionSpecs.showSnackBar.args['child']!.type,
        PropType.node,
      );
      final document = TramaDocument.parse({
        'sdui': 1,
        'root': {
          'type': 'textButton',
          'on': {
            'pressed': [
              {
                'do': 'showDialog',
                'child': {
                  'type': 'alertDialog',
                  'slots': {
                    'title': {'type': 'text', 'data': 'Delete?'},
                  },
                },
                'barrierDismissible': false,
                'as': 'ok',
              },
              {
                'do': 'showModalBottomSheet',
                'screen': 'shop/filters',
                'showDragHandle': true,
                'shape': {'type': 'roundedRectangle', 'borderRadius': 16},
              },
              {'do': 'showSnackBar', 'content': 'Saved', 'action': 'Undo'},
              {'do': 'hideCurrentSnackBar'},
            ],
          },
          'children': [
            {'type': 'text', 'data': 'Go'},
          ],
        },
      });
      expect(tramaValidate(document, basicCatalog), isEmpty);
    });

    test('block 6: buttons, chips, selection and fields', () {
      expect(_block6, hasLength(27));
      for (final type in [..._block6, ..._block6Config]) {
        expect(basicCatalog.components[type], isNotNull, reason: type);
      }
      expect(basicCatalog.components['elevatedButton']!.variants.keys, [
        'icon',
      ]);
      expect(
        basicCatalog.components['elevatedButton']!.props.keys,
        contains('isSelected'),
      );
      expect(basicCatalog.components['floatingActionButton']!.variants.keys, [
        'small',
        'large',
        'extended',
      ]);
      expect(
        basicCatalog
            .components['floatingActionButton']!
            .variants['extended']!
            .keys,
        contains('extendedTextStyle'),
      );
      expect(basicCatalog.components['iconButton']!.variants.keys, [
        'filled',
        'filledTonal',
        'outlined',
      ]);
      expect(basicCatalog.components['iconButton']!.slots, {
        'icon',
        'selectedIcon',
      });
      expect(
        basicCatalog.components['textButton']!.props.keys,
        contains('isSemanticButton'),
      );
      expect(basicCatalog.components['popupMenuButton']!.listSlots, {'items'});
      expect(basicCatalog.components['popupMenuButton']!.bind, PropType.any);
      expect(basicCatalog.components['popupMenuButton']!.events, {
        'opened',
        'selected',
        'canceled',
      });
      expect(basicCatalog.components['popupMenuButton']!.methods.keys, [
        'showButtonMenu',
      ]);
      expect(basicCatalog.components['popupMenuItem']!.events, {'tap'});
      expect(basicCatalog.components['segmentedButton']!.listSlots, {
        'segments',
      });
      expect(basicCatalog.components['segmentedButton']!.bind, PropType.list);
      expect(
        basicCatalog.components['buttonSegment']!.props['value']!.required,
        isTrue,
      );
      expect(basicCatalog.components['choiceChip']!.bind, PropType.boolean);
      expect(basicCatalog.components['filterChip']!.events, {
        'selected',
        'deleted',
      });
      expect(basicCatalog.components['inputChip']!.events, {
        'selected',
        'deleted',
        'pressed',
      });
      expect(
        basicCatalog.components['chip']!.props['chipAnimationStyle']!.type,
        PropType.chipAnimationStyle,
      );
      expect(
        basicCatalog.components['calendarDatePicker']!.bind,
        PropType.dateTime,
      );
      expect(basicCatalog.components['calendarDatePicker']!.locals, {
        'day': {'details'},
        'weekday': {'details'},
        'selectableDayPredicate': {'day'},
      });
      expect(basicCatalog.components['radio']!.ancestor, {'radioGroup'});
      expect(basicCatalog.components['radioListTile']!.ancestor, {
        'radioGroup',
      });
      expect(basicCatalog.components['slider']!.bind, PropType.number);
      expect(basicCatalog.components['slider']!.events, {
        'changed',
        'changeStart',
        'changeEnd',
      });
      expect(
        basicCatalog.components['switch']!.props['thumbIcon']!.type,
        isA<StatesType>(),
      );
      expect(basicCatalog.components['switchListTile']!.slots, {
        'title',
        'subtitle',
        'secondary',
      });
      expect(basicCatalog.components['dropdownButton']!.listSlots, {
        'items',
        'selectedItems',
      });
      expect(
        basicCatalog.components['dropdownMenuItem']!.parent,
        contains('dropdownButton'),
      );
      expect(basicCatalog.components['dropdownMenu']!.listSlots, {
        'dropdownMenuEntries',
      });
      expect(
        basicCatalog.components['dropdownMenu']!.props['menuStyle']!.type,
        PropType.menuStyle,
      );
      expect(
        basicCatalog
            .components['dropdownMenu']!
            .props['inputDecorationTheme']!
            .type,
        PropType.inputDecoration,
      );
      expect(
        basicCatalog.components['dropdownMenu']!.methods.keys,
        containsAll(['open', 'close']),
      );
      expect(
        basicCatalog.components['textField']!.props['inputFormatters']!.type,
        PropType.textInputFormatters,
      );
      expect(
        basicCatalog.components['textField']!.props.keys,
        contains('autofillHints'),
      );
    });

    test('block 7: forms with the Flutter API', () {
      for (final type in _block7) {
        expect(basicCatalog.components[type], isNotNull, reason: type);
      }
      expect(basicCatalog.components['form']!.methods.keys, [
        'validate',
        'save',
        'reset',
        'clearError',
      ]);
      expect(basicCatalog.components['form']!.events, {
        'popInvokedWithResult',
        'changed',
      });
      expect(
        (basicCatalog.components['form']!.props['autovalidateMode']!.type
                as OneOfType)
            .values,
        [
          'disabled',
          'always',
          'onUserInteraction',
          'onUnfocus',
          'onUserInteractionIfError',
        ],
      );
      expect(basicCatalog.components['formField']!.locals, {
        'children': {'field'},
        'validator': {'value'},
      });
      expect(
        basicCatalog.components['formField']!.methods.keys,
        contains('didChange'),
      );
      expect(basicCatalog.components['formField']!.events, {'saved', 'reset'});
      expect(basicCatalog.components['formField']!.bind, PropType.any);
      expect(basicCatalog.components['textFormField']!.bind, PropType.string);
      expect(basicCatalog.components['textFormField']!.locals['error'], {
        'errorText',
      });
      expect(basicCatalog.components['textFormField']!.locals['validator'], {
        'value',
      });
      expect(
        basicCatalog.components['textFormField']!.methods.keys,
        containsAll(['requestFocus', 'validate', 'save', 'reset']),
      );
      expect(
        basicCatalog.components['textFormField']!.events,
        contains('fieldSubmitted'),
      );
      expect(basicCatalog.components['dropdownButtonFormField']!.listSlots, {
        'items',
        'selectedItems',
      });
      expect(basicCatalog.components['dropdownMenuItem']!.parent, {
        'dropdownButton',
        'dropdownButtonFormField',
      });
      expect(
        basicCatalog.components['dropdownMenuFormField']!.methods.keys,
        containsAll(['open']),
      );
      expect(
        basicCatalog.components['inputDatePickerFormField']!.bind,
        PropType.dateTime,
      );
      expect(basicCatalog.components['inputDatePickerFormField']!.events, {
        'dateSubmitted',
        'dateSaved',
      });
    });

    test('the validator reads the local value and the state', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'state': {'password': ''},
        'root': {
          'type': 'form',
          'id': 'f',
          'children': [
            {
              'type': 'column',
              'children': [
                {
                  'type': 'textFormField',
                  'validator': {r'$': "value == password ? null : 'x'"},
                },
                {
                  'type': 'textFormField',
                  'decoration': {
                    'labelText': {r'$': 'value'},
                  },
                },
              ],
            },
          ],
        },
      });
      expect(
        tramaValidate(document, basicCatalog).map((issue) => issue.path),
        ['root.children[0].children[1].decoration'],
      );
      final method = TramaDocument.parse({
        'sdui': 1,
        'root': {
          'type': 'form',
          'id': 'f',
          'on': {
            'changed': [
              {'do': 'validate', 'target': 'f', 'as': 'ok'},
              {'do': 'submit', 'target': 'f'},
            ],
          },
          'children': [
            {'type': 'text', 'data': 'x'},
          ],
        },
      });
      expect(
        tramaValidate(method, basicCatalog).map((issue) => issue.code),
        ['method-unknown'],
      );
    });

    test('the expression of a prop with locals reads the locals', () {
      expect(
        basicCatalog.components['slider']!.locals['semanticFormatterCallback'],
        {'value'},
      );
      expect(
        basicCatalog.components['dropdownMenu']!.locals['filterCallback'],
        {'entries', 'filter'},
      );
      final document = TramaDocument.parse({
        'sdui': 1,
        'root': {
          'type': 'calendarDatePicker',
          'firstDate': '2026-01-01',
          'lastDate': '2026-12-31',
          'selectableDayPredicate': {r'$': "day != '2026-12-25'"},
          'currentDate': {r'$': 'day'},
        },
      });
      // `day` is a local of the predicate only; `currentDate` is
      // configuration, so an expression in it is reported as well.
      expect(
        tramaValidate(
          document,
          basicCatalog,
        ).map((issue) => (issue.code, issue.path)).toSet(),
        {
          ('unknown-identifier', 'root.currentDate'),
          ('prop-type', 'root.currentDate'),
        },
      );
    });

    test('an expression in a configuration prop is reported, not read as '
        'null', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'state': {'lines': 2},
        'root': {
          'type': 'column',
          'children': [
            {
              'type': 'text',
              'data': 'a',
              'maxLines': {r'$': 'lines'},
            },
            {
              'type': 'text',
              'data': 'b',
              'maxLines': 2,
              'softWrap': {r'$': 'lines > 1'},
            },
            {
              'type': 'checkbox',
              'value': {r'$': 'lines > 1'},
            },
          ],
        },
      });
      final issues = tramaValidate(document, basicCatalog);
      expect(
        issues.map((issue) => (issue.code, issue.path)),
        [
          ('prop-type', 'root.children[0].maxLines'),
          ('prop-type', 'root.children[1].softWrap'),
        ],
      );
      expect(issues.first.message, contains('is configuration'));
      expect(issues.first.severity, Severity.error);
      final text = basicCatalog.components['text']!.props;
      expect(text['maxLines']!.config, isTrue);
      expect(text['data']!.config, isFalse);
    });

    test('a configuration argument of an action takes a constant', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'state': {'dismissible': true},
        'root': {
          'type': 'filledButton',
          'children': [
            {'type': 'text', 'data': 'Open'},
          ],
          'on': {
            'pressed': [
              {
                'do': 'showDialog',
                'route': '/help',
                'barrierDismissible': {r'$': 'dismissible'},
              },
            ],
          },
        },
      });
      expect(
        tramaValidate(
          document,
          basicCatalog,
        ).map((issue) => (issue.code, issue.path)),
        [('arg-type', 'root.on.pressed[0].barrierDismissible')],
      );
    });

    test('Material date and time actions', () {
      expect(
        MaterialActionSpecs.showDatePicker.args['firstDate']!.required,
        isTrue,
      );
      expect(
        MaterialActionSpecs.showDatePicker.args['initialDate']!.type,
        PropType.dateTime,
      );
      expect(
        MaterialActionSpecs.showTimePicker.args['initialTime']!.type,
        PropType.timeOfDay,
      );
      expect(
        MaterialActionSpecs.showDateRangePicker.args.keys,
        contains('initialDateRange'),
      );
      final document = TramaDocument.parse({
        'sdui': 1,
        'state': {'day': null},
        'root': {
          'type': 'filledButton',
          'on': {
            'pressed': [
              {
                'do': 'showDatePicker',
                'firstDate': '2026-01-01',
                'lastDate': '2026-12-31',
                'as': 'day',
              },
              {'do': 'showTimePicker', 'initialTime': '25:00'},
            ],
          },
          'children': [
            {'type': 'text', 'data': 'Pick'},
          ],
        },
      });
      expect(
        tramaValidate(document, basicCatalog).map((issue) => issue.path),
        ['root.on.pressed[1].initialTime'],
      );
    });

    test(
      'pagination: item scrollables take feed, endReached and the state slots',
      () {
        for (final spec in [
          basicCatalog.components['listView']!,
          basicCatalog.components['gridView']!,
          basicCatalog.components['pageView']!,
          basicCatalog.components['sliverList']!,
          basicCatalog.components['sliverGrid']!,
        ]) {
          expect(spec.props['feed']!.type, PropType.string, reason: spec.name);
          expect(spec.props['endReachedThreshold']!.type, PropType.integer);
          expect(spec.events, contains('endReached'));
          expect(spec.slots, containsAll(_feedSlots));
          for (final props in spec.variants.values) {
            expect(props.keys, contains('feed'), reason: spec.name);
          }
        }
        // The slivers of customScrollView are built at once: it takes the
        // feed, the event and the slots, without endReachedThreshold.
        expect(
          basicCatalog.components['customScrollView']!.props['feed']!.type,
          PropType.string,
        );
        expect(
          basicCatalog.components['customScrollView']!.props,
          isNot(contains('endReachedThreshold')),
        );
        expect(
          basicCatalog.components['customScrollView']!.events,
          contains('endReached'),
        );
        expect(
          basicCatalog.components['customScrollView']!.slots,
          containsAll(_feedSlots),
        );
        expect(basicCatalog.actions.keys, containsAll(['loadMore', 'refresh']));
      },
    );

    test('old names no longer exist', () {
      for (final old in ['box', 'gap', 'scroll', 'list', 'button', 'tap']) {
        expect(basicCatalog.components[old], isNull, reason: old);
      }
      final document = TramaDocument.parse({
        'sdui': 1,
        'root': {'type': 'icon', 'icon': 'cart'},
      });
      expect(
        tramaValidate(document, basicCatalog).map((issue) => issue.code),
        ['prop-type'],
      );
    });
  });
}
