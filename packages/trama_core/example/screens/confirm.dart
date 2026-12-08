import 'package:trama/widgets.dart';

/// A yes/no dialog. It hands `true` or `false` back to whoever opened it.
final class ConfirmScreen extends Screen {
  ConfirmScreen() : super('shop/confirm');

  /// The question shown to the user.
  late final message = param<String>('message');

  @override
  List<ParamRef<Object?>> get params => [message];

  @override
  Widget build() => Column(
    spacing: 16,
    children: [
      Text(message.asText, key: const Key('question')),
      Row(
        mainAxisAlignment: .end,
        spacing: 8,
        children: [
          TextButton(
            key: const Key('no'),
            onPressed: Do.pop(const .literal(false)),
            child: const Text('No'),
          ),
          FilledButton(
            key: const Key('yes'),
            onPressed: Do.pop(const .literal(true)),
            child: const Text('Yes'),
          ),
        ],
      ),
    ],
  );
}
