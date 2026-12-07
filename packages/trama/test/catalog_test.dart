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
    test('tem os componentes com os nomes do Flutter', () {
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

    test('nomes sem ponto e versão 1', () {
      for (final spec in basicCatalog.components.values) {
        expect(spec.name, isNot(contains('.')));
        expect(spec.version, 1);
      }
    });

    test('cada spec de função embutida tem implementação e aridade', () {
      expect([
        for (final d in coreFunctionDefinitions) d.spec,
      ], orderedEquals(coreFunctionSpecs));
      expect(basicCatalog.functions.length, coreFunctionSpecs.length);
      for (final spec in basicCatalog.functions.values) {
        expect(spec.minArgs, isNotNull, reason: spec.name);
      }
    });

    test('todos os ícones do Material entram no catálogo', () {
      expect(materialIconNames.length, greaterThan(8000));
      expect(basicCatalog.icons, containsAll(['refresh', 'arrow_back']));
      expect(basicCatalog.icons, contains('shopping_cart'));
      expect(basicCatalog.icons, isNot(contains('cart')));
    });

    test('props, eventos e slots com os nomes do Flutter', () {
      expect(columnSpec.props.keys, contains('mainAxisAlignment'));
      expect(
        (columnSpec.props['mainAxisAlignment']!.type as OneOfType).values,
        contains('spaceBetween'),
      );
      expect(textSpec.props['data']!.required, isTrue);
      expect(textSpec.props['style']!.type, same(PropType.textStyle));
      expect(containerSpec.props['decoration']!.type, PropType.boxDecoration);
      expect(filledButtonSpec.events, {
        'pressed',
        'longPress',
        'hover',
        'focusChange',
      });
      expect(filledButtonSpec.props.keys, contains('enabled'));
      expect(textFieldSpec.events, {
        'changed',
        'submitted',
        'editingComplete',
        'tap',
        'tapOutside',
        'tapUpOutside',
      });
      expect(textFieldSpec.bind, PropType.string);
      expect(textFieldSpec.slots, containsAll(['prefixIcon', 'suffixIcon']));
      expect(checkboxSpec.bind, PropType.boolean);
      expect(checkboxSpec.props['value']!.required, isFalse);
      expect(iconSpec.props['icon']!.type, PropType.icon);
    });

    test('construtores nomeados viram variantes', () {
      expect(filledButtonSpec.variants.keys, [
        'icon',
        'tonal',
        'tonalIcon',
      ]);
      expect(
        filledButtonSpec.variants['icon']!.keys,
        contains('iconAlignment'),
      );
      expect(imageSpec.variants['network']!['src']!.required, isTrue);
      expect(imageSpec.variants['asset']!['name']!.required, isTrue);
      expect(sizedBoxSpec.variants.keys, containsAll(['expand', 'square']));
      expect(sizedBoxSpec.variants['square']!.keys, ['dimension']);
    });

    test('builders viram slots com locais; métodos e regras de pai', () {
      expect(imageSpec.locals['error'], {'error', 'stackTrace'});
      expect(imageSpec.locals['loading'], {'loadingProgress'});
      expect(listViewSpec.locals['separator'], {'index'});
      expect(listViewSpec.methods.keys, ['animateTo', 'jumpTo']);
      expect(
        listViewSpec.methods['animateTo']!.args['curve']!.type,
        PropType.curve,
      );
      expect(singleChildScrollViewSpec.methods.keys, ['animateTo', 'jumpTo']);
      expect(textFieldSpec.methods.keys, [
        'requestFocus',
        'unfocus',
        'animateTo',
        'jumpTo',
      ]);
      expect(expandedSpec.parent, {'row', 'column'});
      expect(expandedSpec.children, ChildPolicy.one);
    });

    test('um documento com nomes do Flutter passa na validação', () {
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
                'prefixIcon': {'type': 'icon', 'icon': 'mail'},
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
                        'icon': {'type': 'icon', 'icon': 'send'},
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

    test('bloco 2: props completas, variantes, eventos e regras', () {
      expect(_withoutMaterial, hasLength(50));
      expect(textSpec.variants.keys, ['rich']);
      expect(textSpec.slots, {'textSpan'});
      expect(textSpec.props.keys, containsAll(['strutStyle', 'textScaler']));
      expect(textSpec.props.keys, isNot(contains('textScaleFactor')));
      expect(textSpanSpec.events, {'enter', 'exit', 'tap'});
      expect(textSpanSpec.childTypes, {'textSpan'});
      expect(containerSpec.props['transform']!.type, PropType.matrix4);
      expect(positionedSpec.variants.keys, [
        'fromRect',
        'fromRelativeRect',
        'fill',
        'directional',
      ]);
      expect(positionedSpec.variants['fromRect']!['rect']!.type, PropType.rect);
      expect(
        positionedSpec.variants['fromRelativeRect']!['rect']!.type,
        PropType.relativeRect,
      );
      expect(positionedSpec.parent, {'stack', 'indexedStack'});
      expect(flexibleSpec.parent, {'row', 'column'});
      expect(spacerSpec.parent, {'row', 'column'});
      expect(transformSpec.variants.keys, [
        'rotate',
        'translate',
        'scale',
        'flip',
      ]);
      expect(imageSpec.variants.keys, ['network', 'file', 'asset', 'memory']);
      expect(imageSpec.variants['memory']!['bytes']!.type, PropType.bytes);
      expect(imageSpec.variants['network']!['headers']!.type, PropType.map);
      expect(layoutBuilderSpec.locals, {
        'children': {'constraints'},
      });
      expect(layoutBuilderSpec.children, ChildPolicy.one);
      expect(gridViewSpec.props['gridDelegate']!.required, isTrue);
      expect(gridViewSpec.props['gridDelegate']!.type, PropType.gridDelegate);
      expect(
        gridViewSpec.variants['count']!['crossAxisCount']!.required,
        isTrue,
      );
      expect(listViewSpec.props['physics']!.type, PropType.scrollPhysics);
      expect(listViewSpec.slots, {'prototypeItem', 'separator', ..._feedSlots});
      expect(pageViewSpec.bind, PropType.integer);
      expect(pageViewSpec.events, {'pageChanged', 'endReached'});
      expect(pageViewSpec.methods.keys, [
        'animateToPage',
        'jumpToPage',
        'nextPage',
        'previousPage',
      ]);
      expect(customScrollViewSpec.methods.keys, ['animateTo', 'jumpTo']);
      expect(sliverListSpec.locals['separator'], {'index'});
      expect(sliverPaddingSpec.children, ChildPolicy.one);
      expect(dismissibleSpec.events, {
        'confirmDismiss',
        'resize',
        'update',
        'dismissed',
      });
      expect(dismissibleSpec.answers, {'confirmDismiss'});
      expect(dismissibleSpec.slots, {'background', 'secondaryBackground'});
      expect(animatedCrossFadeSpec.slots, {'firstChild', 'secondChild'});
      expect(animatedContainerSpec.events, {'end'});
      expect(animatedContainerSpec.props['duration']!.required, isTrue);
      expect(animatedSwitcherSpec.children, ChildPolicy.many);
      expect(heroSpec.props['tag']!.required, isTrue);
      expect(gestureDetectorSpec.events, hasLength(58));
      expect(popScopeSpec.events, {'popInvokedWithResult'});
      expect(semanticsSpec.events, containsAll(['tap', 'setText', 'focus']));
      expect(semanticsSpec.props.keys, containsAll(['onTapHint', 'role']));
      expect(semanticsSpec.variants, isEmpty);
      expect(radioGroupSpec.bind, PropType.any);
      expect(visibilitySpec.variants.keys, ['maintain']);
      expect(visibilitySpec.slots, {'replacement'});
    });

    test('bloco 5: barras, superfícies, diálogos e progresso', () {
      expect(_block5, hasLength(35));
      expect(scaffoldSpec.slots, containsAll(['appBar', 'body', 'drawer']));
      expect(scaffoldSpec.listSlots, {'persistentFooterButtons'});
      expect(scaffoldSpec.events, {'drawerChanged', 'endDrawerChanged'});
      expect(scaffoldSpec.methods.keys, [
        'openDrawer',
        'openEndDrawer',
        'closeDrawer',
        'closeEndDrawer',
      ]);
      expect(
        scaffoldSpec.props['floatingActionButtonLocation']!.type.accepts(
          'centerDocked',
        ),
        isTrue,
      );
      expect(appBarSpec.listSlots, {'actions'});
      expect(appBarSpec.slots, containsAll(['leading', 'title', 'bottom']));
      expect(appBarSpec.props['iconTheme']!.type, PropType.iconTheme);
      expect(
        appBarSpec.props['systemOverlayStyle']!.type,
        PropType.systemUiOverlayStyle,
      );
      expect(sliverAppBarSpec.variants.keys, ['medium', 'large']);
      expect(sliverAppBarSpec.events, {'stretchTrigger'});
      expect(bottomAppBarSpec.props['shape']!.type.accepts('x'), isFalse);
      expect(bottomNavigationBarSpec.bind, PropType.integer);
      expect(bottomNavigationBarSpec.listSlots, {'items'});
      expect(bottomNavigationBarItemSpec.slots, {'icon', 'activeIcon'});
      expect(navigationBarSpec.listSlots, {'destinations'});
      expect(navigationBarSpec.events, {'destinationSelected'});
      expect(navigationDestinationSpec.ancestor, {'navigationBar'});
      expect(navigationDrawerSpec.bind, PropType.integer);
      expect(navigationDrawerDestinationSpec.parent, {'navigationDrawer'});
      expect(defaultTabControllerSpec.methods.keys, ['animateTo']);
      expect(tabBarSpec.variants.keys, ['secondary']);
      expect(tabBarSpec.listSlots, {'tabs'});
      expect(tabBarSpec.events, {'tap', 'hover', 'focusChange'});
      expect(tabBarSpec.bind, PropType.integer);
      expect(tabBarViewSpec.methods.keys, ['animateTo']);
      expect(cardSpec.variants.keys, ['filled', 'outlined']);
      expect(expansionTileSpec.bind, PropType.boolean);
      expect(expansionTileSpec.methods.keys, ['expand', 'collapse']);
      expect(
        expansionTileSpec.props['expansionAnimationStyle']!.type,
        PropType.animationStyle,
      );
      expect(
        listTileSpec.props['visualDensity']!.type.accepts('compact'),
        isTrue,
      );
      expect(listTileSpec.methods.keys, ['requestFocus', 'unfocus']);
      expect(inkWellSpec.events, hasLength(17));
      expect(selectableTextSpec.variants.keys, ['rich']);
      expect(selectableTextSpec.slots, {'textSpan'});
      expect(tooltipSpec.slots, {'richMessage'});
      expect(alertDialogSpec.listSlots, {'actions'});
      expect(dialogSpec.variants.keys, ['fullscreen']);
      expect(snackBarSpec.slots, {'content', 'action'});
      expect(snackBarActionSpec.props['label']!.required, isTrue);
      expect(refreshIndicatorSpec.variants.keys, ['adaptive', 'noSpinner']);
      expect(refreshIndicatorSpec.methods.keys, ['show']);
      expect(circularProgressIndicatorSpec.props.keys, contains('trackGap'));
    });

    test('variante adaptive com as props do construtor adaptive', () {
      expect(
        switchSpec.variants['adaptive']!.keys,
        contains('applyCupertinoTheme'),
      );
      expect(switchSpec.props.keys, isNot(contains('applyCupertinoTheme')));
      expect(sliderSpec.variants['adaptive']!.keys, isNot(contains('padding')));
      expect(sliderSpec.props.keys, contains('padding'));
      expect(
        circularProgressIndicatorSpec.variants['adaptive']!.keys,
        isNot(contains('color')),
      );
      expect(
        radioSpec.variants['adaptive']!.keys,
        contains('useCupertinoCheckmarkStyle'),
      );
      expect(
        alertDialogSpec.variants['adaptive']!.keys,
        containsAll(['insetAnimationDuration', 'insetAnimationCurve']),
      );
      for (final spec in [
        checkboxSpec,
        checkboxListTileSpec,
        radioListTileSpec,
        switchListTileSpec,
        refreshIndicatorSpec,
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

    test('selectableDayPredicate das ações lê a local day', () {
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

    test('bloco 5: ações do Material com os nomes do Flutter', () {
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

    test('bloco 6: botões, chips, seleção e campos', () {
      expect(_block6, hasLength(27));
      for (final type in [..._block6, ..._block6Config]) {
        expect(basicCatalog.components[type], isNotNull, reason: type);
      }
      expect(elevatedButtonSpec.variants.keys, ['icon']);
      expect(elevatedButtonSpec.props.keys, contains('isSelected'));
      expect(floatingActionButtonSpec.variants.keys, [
        'small',
        'large',
        'extended',
      ]);
      expect(
        floatingActionButtonSpec.variants['extended']!.keys,
        contains('extendedTextStyle'),
      );
      expect(iconButtonSpec.variants.keys, [
        'filled',
        'filledTonal',
        'outlined',
      ]);
      expect(iconButtonSpec.slots, {'icon', 'selectedIcon'});
      expect(textButtonSpec.props.keys, contains('isSemanticButton'));
      expect(popupMenuButtonSpec.listSlots, {'items'});
      expect(popupMenuButtonSpec.bind, PropType.any);
      expect(popupMenuButtonSpec.events, {'opened', 'selected', 'canceled'});
      expect(popupMenuButtonSpec.methods.keys, ['showButtonMenu']);
      expect(popupMenuItemSpec.events, {'tap'});
      expect(segmentedButtonSpec.listSlots, {'segments'});
      expect(segmentedButtonSpec.bind, PropType.list);
      expect(buttonSegmentSpec.props['value']!.required, isTrue);
      expect(choiceChipSpec.bind, PropType.boolean);
      expect(filterChipSpec.events, {'selected', 'deleted'});
      expect(inputChipSpec.events, {'selected', 'deleted', 'pressed'});
      expect(
        chipSpec.props['chipAnimationStyle']!.type,
        PropType.chipAnimationStyle,
      );
      expect(calendarDatePickerSpec.bind, PropType.dateTime);
      expect(calendarDatePickerSpec.locals, {
        'day': {'details'},
        'weekday': {'details'},
        'selectableDayPredicate': {'day'},
      });
      expect(radioSpec.ancestor, {'radioGroup'});
      expect(radioListTileSpec.ancestor, {'radioGroup'});
      expect(sliderSpec.bind, PropType.number);
      expect(sliderSpec.events, {'changed', 'changeStart', 'changeEnd'});
      expect(switchSpec.props['thumbIcon']!.type, isA<StatesType>());
      expect(switchListTileSpec.slots, {'title', 'subtitle', 'secondary'});
      expect(dropdownButtonSpec.listSlots, {'items', 'selectedItems'});
      expect(dropdownMenuItemSpec.parent, contains('dropdownButton'));
      expect(dropdownMenuSpec.listSlots, {'dropdownMenuEntries'});
      expect(
        dropdownMenuSpec.props['menuStyle']!.type,
        PropType.menuStyle,
      );
      expect(
        dropdownMenuSpec.props['inputDecorationTheme']!.type,
        PropType.inputDecoration,
      );
      expect(dropdownMenuSpec.methods.keys, containsAll(['open', 'close']));
      expect(
        textFieldSpec.props['inputFormatters']!.type,
        PropType.textInputFormatters,
      );
      expect(textFieldSpec.props.keys, contains('autofillHints'));
    });

    test('bloco 7: formulários com a API do Flutter', () {
      for (final type in _block7) {
        expect(basicCatalog.components[type], isNotNull, reason: type);
      }
      expect(formSpec.methods.keys, [
        'validate',
        'save',
        'reset',
        'clearError',
      ]);
      expect(formSpec.events, {'popInvokedWithResult', 'changed'});
      expect((formSpec.props['autovalidateMode']!.type as OneOfType).values, [
        'disabled',
        'always',
        'onUserInteraction',
        'onUnfocus',
        'onUserInteractionIfError',
      ]);
      expect(formFieldSpec.locals, {
        'children': {'field'},
        'validator': {'value'},
      });
      expect(formFieldSpec.methods.keys, contains('didChange'));
      expect(formFieldSpec.events, {'saved', 'reset'});
      expect(formFieldSpec.bind, PropType.any);
      expect(textFormFieldSpec.bind, PropType.string);
      expect(textFormFieldSpec.locals['error'], {'errorText'});
      expect(textFormFieldSpec.locals['validator'], {'value'});
      expect(
        textFormFieldSpec.methods.keys,
        containsAll(['requestFocus', 'validate', 'save', 'reset']),
      );
      expect(textFormFieldSpec.events, contains('fieldSubmitted'));
      expect(dropdownButtonFormFieldSpec.listSlots, {'items', 'selectedItems'});
      expect(dropdownMenuItemSpec.parent, {
        'dropdownButton',
        'dropdownButtonFormField',
      });
      expect(dropdownMenuFormFieldSpec.methods.keys, containsAll(['open']));
      expect(inputDatePickerFormFieldSpec.bind, PropType.dateTime);
      expect(inputDatePickerFormFieldSpec.events, {
        'dateSubmitted',
        'dateSaved',
      });
    });

    test('o validator lê o local value e o estado', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'state': {'senha': ''},
        'root': {
          'type': 'form',
          'id': 'f',
          'children': [
            {
              'type': 'column',
              'children': [
                {
                  'type': 'textFormField',
                  'validator': {r'$': "value == senha ? null : 'x'"},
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

    test('a expressão de uma prop com locais lê os locais', () {
      expect(sliderSpec.locals['semanticFormatterCallback'], {'value'});
      expect(dropdownMenuSpec.locals['filterCallback'], {'entries', 'filter'});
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
      expect(
        tramaValidate(document, basicCatalog).map((issue) => issue.path),
        ['root.currentDate'],
      );
    });

    test('ações de data e hora do Material', () {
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

    test('paginação: os roláveis de itens aceitam feed, endReached e os '
        'slots de estado', () {
      for (final spec in [
        listViewSpec,
        gridViewSpec,
        pageViewSpec,
        sliverListSpec,
        sliverGridSpec,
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
      expect(customScrollViewSpec.props['feed']!.type, PropType.string);
      expect(
        customScrollViewSpec.props,
        isNot(contains('endReachedThreshold')),
      );
      expect(customScrollViewSpec.events, contains('endReached'));
      expect(customScrollViewSpec.slots, containsAll(_feedSlots));
      expect(basicCatalog.actions.keys, containsAll(['loadMore', 'refresh']));
    });

    test('nomes antigos não existem mais', () {
      for (final old in ['box', 'gap', 'scroll', 'list', 'button', 'tap']) {
        expect(basicCatalog.components[old], isNull, reason: old);
      }
      final document = TramaDocument.parse({
        'sdui': 1,
        'root': {'type': 'icon', 'icon': 'cart'},
      });
      expect(
        tramaValidate(document, basicCatalog).map((issue) => issue.code),
        ['unknown-icon'],
      );
    });
  });
}
