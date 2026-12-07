import 'package:trama/widgets.dart';

/// The question shown to the user.
final message = param<String>('message');

/// A yes/no dialog. It hands `true` or `false` back to whoever opened it.
final screen = Screen(
  id: 'shop/confirm',
  params: [message],
  build: () => Column(
    spacing: 16,
    children: [
      Text(message, key: const Key('question')),
      Row(
        mainAxisAlignment: .end,
        spacing: 8,
        children: [
          TextButton(
            key: const Key('no'),
            onPressed: Do.pop(false),
            child: const Text('No'),
          ),
          FilledButton(
            key: const Key('yes'),
            onPressed: Do.pop(true),
            child: const Text('Yes'),
          ),
        ],
      ),
    ],
  ),
);
