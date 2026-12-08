import 'package:trama/trama.dart' show basicCatalog;
import 'package:trama_core/widgets.dart';

/// The `example.card` component of the fixtures.
final class InfoCard extends TramaWidget {
  const InfoCard({
    super.key,
    required this.title,
    this.description,
    this.onTap,
  });

  factory InfoCard.fromJson(NodeReader r) => InfoCard(
    title: r.requireText('title'),
    description: r.text('description'),
    onTap: r.event('tap'),
  );

  final String title;
  final String? description;
  final Action? onTap;

  @override
  String get type => 'example.card';

  @override
  void encode(NodeWriter w) => w
    ..text('title', title)
    ..text('description', description)
    ..event('tap', onTap);
}

/// The `app.navigate` action of the fixtures.
final class Navigate extends TramaAction {
  Navigate({required this.screen});

  factory Navigate.fromJson(ArgsReader r) =>
      Navigate(screen: r.requireText('screen'));

  final String screen;

  @override
  String get name => 'app.navigate';

  @override
  void encode(ArgsWriter w) => w.text('screen', screen);
}

/// The `app.toast` action of the fixtures.
final class Toast extends TramaAction {
  Toast({required this.message});

  factory Toast.fromJson(ArgsReader r) =>
      Toast(message: r.requireText('message'));

  final String message;

  @override
  String get name => 'app.toast';

  @override
  void encode(ArgsWriter w) => w.text('message', message);
}

const brlSpec = FunctionSpec('app.brl', minArgs: 1, maxArgs: 1);

final catalog = TramaCatalog.merge([
  basicCatalog,
  TramaCatalog(
    components: [specOf(InfoCard.fromJson)],
    actions: [actionSpecOf(Navigate.fromJson), actionSpecOf(Toast.fromJson)],
    functions: const [brlSpec],
  ),
]);

Action navigate(String screen) => Navigate(screen: screen);

Action toast(String message) => Toast(message: message);

Expr<String> brl(Value<num?> value) => invoke(brlSpec.name, [value]);
