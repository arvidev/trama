import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

/// What the e-mail field holds.
final email = state('email', '');

/// What the password field holds. Sensitive: observers see `[REDACTED]`.
final password = state('password', '', sensitive: true);

/// The errors of the last `422`, by field (`email`, `password`).
final serverErrors = state<Map<String, Object?>>('serverErrors', {});

/// The message over the button: why the last attempt failed.
final message = state<String?>('message', null);

/// While the request runs.
final sending = state('sending', false);

const _form = Key('login-form');

/// The validator of a required field.
Object? Function(Expr<Object?> value) _required(String text) =>
    (value) =>
        when(value.cast<String?>().orElse('').trim().isEmpty, text, null);

/// Validates the form, posts the credentials and hands the session to the
/// app. A `422` puts the errors of the server under each field.
Action _submit() {
  final valid = local<bool?>('valid');
  final session = local<HttpResult>('session');
  return Do.all([
    Do.set(serverErrors, const <String, Object?>{}),
    Do.set(message, null),
    Do.method(_form, 'validate', const {}, valid),
    Do.when(
      valid,
      then: Do.set(sending, true)
          .then(
            Do.post(
              marketApi,
              '/auth/login',
              body: {'email': email.trim(), 'password': password},
              into: session,
            ),
          )
          .onError(
            (e) => Do.when(
              e.status.eq(422),
              then: Do.set(
                serverErrors,
                e.body['errors'],
              ).then(Do.set(message, e.body['message'])),
              orElse: Do.set(message, 'Could not sign in (${e.type})'),
            ),
          )
          .whenComplete(Do.set(sending, false))
          .then(
            Do.when(
              session.ok,
              then: signInWith(
                token: session.body['token'],
                user: session.body['user'],
              ).then(Do.pushReplacementNamed('/shell')),
            ),
          ),
    ),
  ]);
}

final screen = Screen(
  id: 'market/login',
  build: () => SingleChildScrollView(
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
            forceErrorText: serverErrors['email'],
          ),
          TextFormField(
            key: const Key('password'),
            bind: password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password'),
            validator: _required('Enter your password'),
            forceErrorText: serverErrors['password'],
          ),
          Visibility(
            visible: message.neq(null),
            child: Text(
              message.orElse(''),
              key: const Key('login-message'),
              style: const TextStyle(color: Color.token('error')),
            ),
          ),
          FilledButton(
            key: const Key('sign-in'),
            enabled: sending.not(),
            onPressed: _submit(),
            child: Text(when(sending, 'Signing in...', 'Sign in')),
          ),
        ],
      ),
    ),
  ),
);
