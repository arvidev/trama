import 'package:trama/widgets.dart';

/// The `app.toast` action of the fixture.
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

final contracts = TramaCatalog(actions: [actionSpecOf(Toast.fromJson)]);

Action toast(String message) => Toast(message: message);
