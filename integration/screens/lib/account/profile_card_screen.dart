import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

/// A trama fragment inside the native profile page. The page dispatches
/// `refresh`, writes `note` and hears `profile.orders`.
final class ProfileCardScreen extends Screen {
  ProfileCardScreen() : super('market/profile_card');

  /// The profile of `GET /me`; until it loads, the user of `env`.
  late final profile = state<Map<String, Object?>?>('profile', null);

  /// A line the native page writes, such as the rating the user gave.
  late final note = state('note', '');

  @override
  Map<String, Action> get on => {'refresh': _refresh().policy(.restart)};

  @override
  Widget build() {
    final sure = local<bool?>('sure');
    return Card(
      child: Padding(
        padding: const .all(16),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 8,
          children: [
            Text(
              '${profile['name'].orElse(env['user']['name'].cast())}',
              key: const Key('profile-name'),
              style: const TextStyle.token('titleLarge'),
            ),
            Text(
              '${profile['email'].orElse(env['user']['email'].cast())}',
              key: const Key('profile-email'),
            ),
            Visibility(
              visible: profile.isNotNull,
              child: Text(
                'Member since ${profile['memberSince']}',
                key: const Key('profile-since'),
              ),
            ),
            Visibility(
              visible: note.isNotEmpty,
              child: Text(note.asText, key: const Key('profile-note')),
            ),
            Row(
              spacing: 8,
              children: [
                OutlinedButton(
                  key: const Key('profile-orders'),
                  onPressed: Do.emit('profile.orders'),
                  child: const Text('My orders'),
                ),
                TextButton(
                  key: const Key('sign-out'),
                  onPressed:
                      Do.showDialog(
                        child: AlertDialog(
                          title: const Text('Sign out?'),
                          actions: [
                            TextButton(
                              onPressed: Do.pop(const .literal(false)),
                              child: const Text('No'),
                            ),
                            FilledButton(
                              key: const Key('confirm-sign-out'),
                              onPressed: Do.pop(const .literal(true)),
                              child: const Text('Sign out'),
                            ),
                          ],
                        ),
                        into: sure,
                      ).then(
                        Do.when(sure.eq(const .literal(true)), then: SignOut()),
                      ),
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Reads the profile again. No `onError` on purpose: a failure goes to the
  /// `onError` of the app, which shows it in a native snack bar.
  Action _refresh() {
    final me = local<HttpResult>('me');
    // ignore: trama_lint/unhandled_request_error
    return Do.get(marketApi, '/me', into: me).then(Do.set(profile, me.body));
  }
}
