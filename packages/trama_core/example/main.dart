import 'dart:convert';
import 'dart:io';

import 'package:trama/export.dart';
import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';

import 'app.dart';
import 'design_system.dart' as ds;
import 'screens/confirm.dart' as confirm;
import 'screens/order_details.dart' as order_details;
import 'shop_module.dart';

/// How a page is built, exported, loaded and run, end to end, without
/// Flutter: `dart run example/main.dart`.
Future<void> main() async {
  await runWalkthrough(stdout);
}

/// What the walkthrough left behind, for the tests.
final class Walkthrough {
  Walkthrough._(this.app, this.plan, this.state, this.reopenedNote);

  /// The app that ran the pages.
  final ShopApp app;

  /// The export of the two screens.
  final ExportPlan plan;

  /// The state of the order page right before it closed.
  final Map<String, Object?> state;

  /// The note restored by `PersistedState` when the page was reopened.
  final Object? reopenedNote;
}

/// Runs every step, writing what happens to [out].
Future<Walkthrough> runWalkthrough(StringSink out) async {
  var step = 0;
  void title(String text) => out
    ..writeln()
    ..writeln('== ${++step}. $text');
  void line(Object? text) => out.writeln('   $text');
  const pretty = JsonEncoder.withIndent('  ');

  title('Contracts of the design system (example/design_system.dart)');
  final orderLine = specOf(ds.OrderLine.fromJson);
  final toast = actionSpecOf(ds.ShowToast.fromJson);
  line('component ${orderLine.name} props ${orderLine.props.keys}');
  line('action    ${toast.name} args ${toast.args.keys}');
  line('function  ${ds.moneySpec.name}(amount, currency?)');
  line(
    'service   ${ds.ordersApi.name} timeout ${ds.ordersApi.timeout!.inSeconds}s',
  );

  title('A page written with the DSL (example/screens/order_details.dart)');
  line('params:  orderId (required string), fromPush (optional boolean)');
  line('state:   order, loading, failure, note, cancelling');
  line('reads:   env.user.name, env.currency');
  line('logic:   DocFunction lineTotal/statusLabel, NamedAction loadOrder');
  line('effects: fetch, push (screen and route), pop, shop.toast, emit');

  title('The JSON of the page: screen.toJson()');
  final json = order_details.OrderDetailsScreen().toJson();
  out.writeln(pretty.convert(json));
  final confirmJson = confirm.ConfirmScreen().toJson();
  line('shop/confirm: ${jsonEncode(confirmJson)}');

  title('Validation against the catalog: tramaValidate');
  final catalog = TramaCatalog.merge([basicCatalog, ds.shopCatalog]);
  final document = TramaDocument.parse(jsonDecode(jsonEncode(json)) as Object);
  final confirmDocument = TramaDocument.parse(
    jsonDecode(jsonEncode(confirmJson)) as Object,
  );
  final issues = tramaValidate(
    document,
    catalog,
    screens: {confirmDocument.id!: confirmDocument.params},
  );
  line('shop/order_details: ${issues.isEmpty ? 'no issues' : issues}');
  final broken = TramaDocument.parse({
    'sdui': 1,
    'id': 'shop/broken',
    'root': {
      'type': 'filledButton',
      'colour': 'red',
      'on': {
        'pressed': [
          {'do': 'shop.toast'},
        ],
      },
      'children': [
        {
          'type': 'text',
          'data': {r'$': 'count + 1'},
        },
      ],
    },
  });
  line('a broken document reports stable codes:');
  for (final issue in tramaValidate(broken, catalog)) {
    line('  $issue');
  }

  title('Export: what `trama export` plans and writes');
  // `trama export` finds the classes scanning lib/ and says where each one
  // is, for the `source` of the manifest.
  final plan = ExportPlanner(
    ShopModule(),
    base: basicCatalog,
    declared: [
      DeclaredClass.screen(
        'example/screens/order_details.dart',
        'OrderDetailsScreen',
        type: order_details.OrderDetailsScreen,
      ),
      DeclaredClass.screen(
        'example/screens/confirm.dart',
        'ConfirmScreen',
        type: confirm.ConfirmScreen,
      ),
    ],
    package: 'shop_screens',
  ).plan();
  for (final diagnostic in plan.diagnostics) {
    line(diagnostic.format());
  }
  for (final path in plan.files.keys) {
    line('build/trama/${plan.namespace}/$path');
  }
  summarize(plan.manifest!, null).lines().forEach(line);
  out.writeln(pretty.convert(plan.manifest!.toJson()));

  final cdn = MapSource({
    for (final MapEntry(:key, :value) in plan.files.entries)
      '${plan.namespace}/$key': value,
  });

  title('The app: registry, capabilities and compatibility');
  final app = ShopApp(cdn: cdn);
  final requires = requirementsOf(document, catalog);
  line('the page requires ${requires.toJson()}');
  line(
    'this app lacks: '
    '${requires.missingFrom(app.snapshot.capabilities).join(', ').ifEmpty('nothing')}',
  );
  final apps = [
    AppVersion('app 2.0', app.snapshot.capabilities),
    AppVersion('app 1.0', Capabilities.of(basicCatalog)),
  ];
  compatibilityLines(compatibility(plan.manifest!, apps), apps).forEach(line);
  final forOld = plan.manifest!.select(apps.last.capabilities);
  line(
    'a server that picks the screens answers app 1.0 (header '
    'x-trama-capabilities ${apps.last.capabilities.hash.substring(0, 12)}) '
    'with ${forOld.screens.length} screens, one candidate each; the app '
    'shows its update screen for the ones it cannot open',
  );

  const id = 'A-1001';
  final orderJson = {
    'id': id,
    'status': 'preparing',
    'total': 41.5,
    'items': [
      {'sku': 'coffee', 'name': 'Coffee beans', 'quantity': 2, 'price': 12.5},
      {'sku': 'mug', 'name': 'Mug', 'quantity': 1, 'price': 16.5},
    ],
  };
  app.api
    ..replyJson('GET', '/orders/$id', 200, orderJson)
    ..replyJson('GET', '/orders/$id', 503, {'error': 'maintenance'})
    ..replyJson('GET', '/orders/$id', 200, {...orderJson, 'status': 'shipped'})
    ..replyJson('PUT', '/orders/$id/note', 204)
    ..replyJson('POST', '/orders/$id/cancel', 200, {'status': 'cancelled'});

  final answers = <bool>[];
  app.navigator.answer('shop/confirm', (request) async {
    final target = (request as Push).target as ScreenTarget;
    final dialog = await app.open(target.id.value, params: target.params);
    final dialogNavigator = FakeNavigator();
    final view = ConsoleView(dialog, dialogNavigator.context)..render();
    final choice = answers.removeAt(0);
    line(
      '   [shop/confirm] "${dialog.params['message']}" → '
      '${choice ? 'Yes' : 'No'}',
    );
    await view.fire(choice ? 'yes' : 'no', 'pressed');
    view.dispose();
    dialog.dispose();
    return dialogNavigator.popped.single;
  });

  title('Load from the CDN and open the page with params');
  final loaded = await app.repository.load(
    ScreenId.parse('shop/order_details'),
  );
  line(
    'loaded ${loaded.id.value} from ${loaded.origin.name}, '
    'hash ${loaded.hash.substring(0, 12)}',
  );
  final session = await app.open(
    'shop/order_details',
    params: {'orderId': id, 'fromPush': true},
  );
  final view = ConsoleView(session, app.navigator.context);
  line('before init: loading=${session.read('loading')}');

  title('Lifecycle: start runs on.init (emit, then run loadOrder → fetch)');
  await session.start(context: app.navigator.context);
  final first = app.api.requests.first;
  line(
    '${first.method} ${first.path} '
    'authorization=${first.headers['authorization']}',
  );
  line('emitted: ${app.events.map((e) => '${e.name} ${e.data}').join(', ')}');
  line('state.order.status = ${session.read('order.status')}');
  view.render().forEach(line);
  line('the render read ${view.dependencies} paths');

  title('Events from the user');
  await view.fireOn(view.ofType('shop.orderLine').first, 'tap');
  line('tap on the first line → toast "${app.toasts.last}"');
  await Future.wait([
    view.type('note', 'R'),
    view.type('note', 'Ring'),
    view.type('note', 'Ring the bell'),
  ]);
  final puts = app.api.requestsTo('PUT', '/orders/$id/note');
  line(
    'typed 3 times: note="${session.read('note')}", ${puts.length} PUT '
    '(debounce) with ${puts.single.body}',
  );
  line('canPop: ${session.canPop()} (the note is not empty)');
  answers.add(false);
  final left = await session.requestPop(context: app.navigator.context);
  line('back button → popRequest → closes: $left');
  await view.fire('help', 'pressed');
  line('Help → push route ${app.navigator.pushed.last}');

  title('Events from the app: dispatch("refresh") with policy restart');
  await session.dispatch('refresh', {'reason': 'push'});
  line('GET answered 503 → onError → failure="${session.read('failure')}"');
  line('writes that touched what the screen shows: ${view.dirty} (rebuild)');
  line('loading=${session.read('loading')} (whenComplete always runs)');
  view.render().where((text) => text.contains('failure')).forEach(line);
  await view.fire('retry', 'pressed');
  line('Retry → status "${session.read('order.status')}"');
  view.render().where((text) => text.contains('#status')).forEach(line);

  title('Cancel: push the confirm screen, POST, toast and pop');
  answers.add(true);
  view.render();
  await view.fire('cancel', 'pressed');
  final post = app.api.requestsTo('POST', '/orders/$id/cancel').single;
  line('POST ${post.path} ${post.body}');
  line('toast "${app.toasts.last}"');
  line('pop → ${app.navigator.popped.single}');
  final state = {
    for (final key in document.initialState.keys) key: session.read(key),
  };
  view.dispose();
  session.dispose();
  line('disposed: ${session.isDisposed}');

  title('Persistence: reopening restores the note (PersistedState)');
  final again = await app.open('shop/order_details', params: {'orderId': id});
  await again.start(context: app.navigator.context);
  final reopenedNote = again.read('note');
  line('note="$reopenedNote"');
  answers.add(true);
  line(
    'back button → closes: '
    '${await again.requestPop(context: app.navigator.context)}',
  );
  again.dispose();

  title('What the observer saw');
  final counts = <String, int>{};
  for (final event in app.observer.events) {
    counts.update('${event.runtimeType}', (n) => n + 1, ifAbsent: () => 1);
  }
  line(counts.entries.map((e) => '${e.key} ×${e.value}').join(', '));
  line('errors reported: ${app.errors.length}');

  title('Exporting for real');
  line('a screens package is a pure Dart package that depends on trama:');
  line('  pubspec.yaml');
  line('  lib/shop_module.dart      class ShopModule extends TramaModule');
  line('  lib/orders/order_details_screen.dart');
  line('                            class OrderDetailsScreen extends Screen');
  line('  lib/orders/confirm_screen.dart');
  line('                            class ConfirmScreen extends Screen');
  line('  (any folder of lib/: trama export finds the modules by scanning it)');
  line('then, at its root:');
  line('  trama export --out build/trama');
  line('  trama check                    (CI: fails when stale)');
  line('  trama export --previous published/shop/manifest.json \\');
  line('      --capabilities app-1.0.json,app-2.0.json --summary summary.md');
  line('  trama export --previous published/shop/manifest.json \\');
  line('      --keep-for app-1.0.json,app-2.0.json --require-compatible');
  line('      (keeps what each served version opens; exit 3 if one loses a');
  line('      screen)');
  line('and copy build/trama/shop/ to the CDN the app reads.');

  return Walkthrough._(app, plan, state, reopenedNote);
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}
