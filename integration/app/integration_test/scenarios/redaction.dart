// Personal data and secrets never reach an observer, a log line or onError.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '../support/harness.dart';
import 'flows.dart' show waitForController;

/// Every value an observer can read in [event], as text.
String dump(TramaObservation event) {
  Object? requestOf(TramaRequest r) => {
    'method': r.method,
    'path': r.path,
    'query': r.query,
    'headers': r.headers,
    'body': r.body,
  };
  final fields = switch (event) {
    ScreenOpened(:final params) => {'params': params},
    ActionStarted(:final name, :final args) => {'name': name, 'args': args},
    ActionCompleted(:final name, :final result) => {
      'name': name,
      'result': result,
    },
    ActionFailed(:final name, :final error) => {'name': name, 'error': error},
    StateChanged(:final path, :final old, :final value) => {
      'path': path,
      'old': old,
      'value': value,
    },
    EventEmitted(:final name, :final data) => {'name': name, 'data': data},
    Navigated(:final request, :final result, :final error) => {
      'request': request,
      'result': result,
      'error': error,
    },
    ServiceRequested(:final request) => {'request': requestOf(request)},
    ServiceResponded(:final request, :final response, :final error) => {
      'request': requestOf(request),
      'status': response?.status,
      'body': response?.body,
      'headers': response?.headers,
      'error': error,
    },
    ErrorReported(:final error) => {'error': error.message},
    _ => <String, Object?>{},
  };
  return '${event.runtimeType} '
      '${jsonEncode(fields, toEncodable: (value) => '$value')}';
}

void redactionScenarios() {
  group('redaction', () {
    setUp(server.reset);

    testWidgets('no observer, log line or error sees the password or the '
        'token', (tester) async {
      final run = AppRun();
      await run.launch(tester);

      // A failed attempt first: the error path carries the password too.
      await enter(tester, 'email', adaEmail);
      await enter(tester, 'password', 'wrong-but-long');
      await tapKey(tester, 'sign-in', expected: find.text('Wrong password'));
      await enter(tester, 'password', adaPassword);
      await tapKey(tester, 'sign-in', expected: find.text('Hi, Ada'));

      // A request after sign-in carries the token in its header.
      await openTab(tester, 'Cart');
      await waitFor(tester, byKey('cart-empty'));
      // An unhandled failure reaches onError with its message.
      server.faults = const TestFaults(status: 500, path: '/api/me');
      await tapKey(tester, 'open-profile', expected: byKey('profile-name'));
      await waitForController(tester);
      await tapKey(tester, 'profile-refresh');
      await waitUntil(
        tester,
        () => run.host.errors.isNotEmpty,
        reason: 'the refresh fails',
      );

      final token = run.host.session.token!;
      expect(token, startsWith('eyJ'));
      final seen = [
        for (final event in run.observer.events) dump(event),
        ...run.host.logs,
        for (final error in run.host.errors) '$error ${error.message}',
      ].join('\n');

      for (final secret in [adaPassword, 'wrong-but-long', token]) {
        expect(seen, isNot(contains(secret)), reason: 'leaked "$secret"');
      }
      // The parts of the token are hidden too, not only the whole of it.
      for (final part in token.split('.')) {
        expect(seen, isNot(contains(part)));
      }
      expect(seen, contains('[REDACTED]'));
      // What is not secret stays readable.
      expect(seen, contains(adaEmail));
      expect(seen, contains('/auth/login'));
      // Observers see the request as the screen made it, before the
      // service middleware adds the token.
      expect(
        run.observer.of<ServiceRequested>().map((e) => e.request.headers),
        everyElement(isNot(contains('authorization'))),
      );
      // The app itself got the real values.
      expect(run.host.session.signedIn, isTrue);
    });
  });
}
