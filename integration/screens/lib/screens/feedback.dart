import 'package:trama/widgets.dart';

/// How many stars, 1 to 5.
final stars = state('stars', 5);

/// What the user writes.
final comment = state('comment', '');

/// A screen the native profile page opens in a bottom sheet with
/// `showTramaModalBottomSheet`; it pops `{stars, comment}`.
final screen = Screen(
  id: 'market/feedback',
  build: () => Padding(
    padding: const .fromLTRB(24, 0, 24, 24),
    child: Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        const Text('Rate Tramarket', style: TextStyle.token('titleLarge')),
        Text('$stars stars', key: const Key('stars-label')),
        Slider(
          key: const Key('stars'),
          bind: stars,
          min: 1,
          max: 5,
          divisions: 4,
        ),
        TextField(
          key: const Key('comment'),
          bind: comment,
          decoration: const InputDecoration(labelText: 'Comment'),
        ),
        FilledButton(
          key: const Key('send-feedback'),
          onPressed: Do.pop({'stars': stars, 'comment': comment}),
          child: const Text('Send'),
        ),
      ],
    ),
  ),
);
