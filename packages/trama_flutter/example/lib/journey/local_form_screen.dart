/// Step 4 of the journey: a trama screen written in the app and turned
/// into a document on the spot, with no server and no export.
///
/// It uses the same DSL as the server screen (`package:trama/widgets.dart`)
/// and the same JSON protocol: `Screen(...).toJson()` makes the JSON and
/// `TramaDocument.parse` reads it. Useful for screens built from data the
/// app already has, for a debug override of a server screen, and for
/// tests.
///
/// The DSL reuses Flutter names (`Text`, `Column`, `TextField`...), so this
/// file imports no Flutter library; the page that shows the document lives
/// in `details_page.dart`.
library;

import 'package:trama/trama.dart' show TramaDocument;
import 'package:trama/widgets.dart';

/// The id of the local screen. Ids always have a namespace; `local` makes
/// it clear in logs and errors that it did not come from the server.
const localFormId = 'local/receipt_email';

/// The text the form closes with: `local form: <email>`.
const localFormResultPrefix = 'local form: ';

/// The form as a DSL [Screen], for [customer].
///
/// [customer] is plain Dart: it is written into the document as a literal,
/// because the screen is built at the moment it is needed.
///
/// The validation is an expression evaluated on every change of `email`:
/// the confirm button is enabled only while it holds, and the field shows
/// an error once something invalid was typed.
Screen localFormScreen({required String customer}) {
  final email = state('email', '');
  final typed = email.trim();
  final valid = typed.contains('@').and(typed.contains('.'));
  return Screen(
    id: localFormId,
    build: () => Padding(
      padding: const .all(24),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 16,
        children: [
          Text(
            'Where should we send the receipt, $customer?',
            key: const Key('question'),
            style: const TextStyle(fontSize: 20, fontWeight: .bold),
          ),
          const Text(
            'This form was built in code on the device a moment ago.',
            key: Key('origin'),
            style: TextStyle(color: Color(0xFF616161)),
          ),
          TextField(
            key: const Key('email'),
            bind: email,
            keyboardType: .emailAddress,
            decoration: InputDecoration(
              labelText: 'Email',
              errorText: when(
                email.isEmpty.or(valid),
                null,
                'Type an email such as ada@example.com',
              ),
            ),
          ),
          FilledButton(
            key: const Key('confirm'),
            enabled: valid,
            onPressed: Do.pop('$localFormResultPrefix$typed'),
            child: const Text('Confirm'),
          ),
        ],
      ),
    ),
  );
}

/// The form of [customer] as a [TramaDocument], ready for
/// `TramaScreen.document`.
///
/// The round trip through JSON is the same one a server screen makes, so
/// the document is checked exactly like a downloaded one.
TramaDocument buildLocalForm({required String customer}) =>
    TramaDocument.parse(localFormScreen(customer: customer).toJson());
