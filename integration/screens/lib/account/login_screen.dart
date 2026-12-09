import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

const _form = Key('login-form');

/// The validator of a required field.
Value<String?> Function(Expr<Object?> value) _required(String text) =>
    (value) => when(
      value.cast<String?>().orElse(const .literal('')).trim().isEmpty,
      .literal(text),
      const .literal(null),
    );

final class LoginScreen extends Screen {
  LoginScreen() : super('market/login');

  /// What the e-mail field holds.
  late final email = state('email', '');

  /// What the password field holds. Sensitive: observers see `[REDACTED]`.
  late final password = state('password', '', sensitive: true);

  /// The errors of the last `422`, by field (`email`, `password`).
  late final serverErrors = state<Map<String, Object?>>('serverErrors', {});

  /// The message over the button: why the last attempt failed.
  late final message = state<String?>('message', null);

  /// While the request runs.
  late final sending = state('sending', false);

  /// Debug builds started with `--dart-define=MARKET_EMAIL=...` and
  /// `MARKET_PASSWORD` (as `./run.sh project` does) put them in
  /// `env.devLogin`: the form opens filled. Release builds never do.
  @override
  Action get onInit => Do.when(
    env['devLogin'].isNotNull,
    then: Do.set(
      email,
      env['devLogin']['email'].cast<String?>().orElse(const .literal('')),
    ).then(
      Do.set(
        password,
        env['devLogin']['password'].cast<String?>().orElse(const .literal('')),
      ),
    ),
  );

  @override
  Widget build() => SingleChildScrollView(
    padding: const .all(24),
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 16,
        children: [
          const Text(
            'Tramarket',
            style: TextStyle.token('headlineLarge'),
          ),
          const Text('Sign in to order fresh groceries.'),
          TextFormField(
            key: const Key('email'),
            bind: email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'E-mail'),
            validator: _required('Enter your e-mail'),
            forceErrorText: serverErrors['email'].asText,
          ),
          TextFormField(
            key: const Key('password'),
            bind: password,
            obscureText: const .literal(true),
            decoration: const InputDecoration(labelText: 'Password'),
            validator: _required('Enter your password'),
            forceErrorText: serverErrors['password'].asText,
          ),
          Visibility(
            visible: message.isNotNull,
            child: Text(
              message.orElse(const .literal('')).asText,
              key: const Key('login-message'),
              style: const TextStyle(color: Color.token('error')),
            ),
          ),
          FilledButton(
            key: const Key('sign-in'),
            enabled: sending.not(),
            onPressed: _submit(),
            child: Text(
              when(
                sending,
                const .literal('Signing in...'),
                const .literal('Sign in'),
              ).asText,
            ),
          ),
        ],
      ),
    ),
  );

  /// Validates the form, posts the credentials and hands the session to the
  /// app. A `422` puts the errors of the server under each field.
  Action _submit() {
    final valid = local<bool?>('valid');
    final session = local<HttpResult>('session');
    return Do.all([
      Do.set(serverErrors, const .literal(<String, Object?>{})),
      Do.set(message, const .literal(null)),
      Do.method(_form, 'validate', const {}, valid),
      Do.when(
        valid,
        then: Do.set(sending, const .literal(true))
            .then(
              Do.post(
                marketApi,
                '/auth/login',
                body: .literal({'email': email.trim(), 'password': password}),
                into: session,
              ),
            )
            .onError(
              (e) => Do.when(
                e.status.eq(const .literal(422)),
                then: Do.set(
                  serverErrors,
                  e.body['errors'],
                ).then(Do.set(message, e.body['message'])),
                orElse: Do.set(
                  message,
                  .literal('Could not sign in (${e.type})'),
                ),
              ),
            )
            .whenComplete(Do.set(sending, const .literal(false)))
            .then(
              Do.when(
                session.ok,
                then: SignIn(
                  token: session.body.field<String>('token'),
                  user: session.body.field<Map<String, Object?>>('user'),
                ).then(Do.pushReplacementNamed('/shell')),
              ),
            ),
      ),
    ]);
  }
}
