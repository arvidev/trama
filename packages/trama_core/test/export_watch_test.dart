import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:trama_core/export.dart';

void main() {
  group('parseExportOptions --watch', () {
    test('enables watch flag and rejects combination with --check', () {
      final options = parseExportOptions(['--watch', '--out', 'dist']);
      expect(options.watch, isTrue);
      expect(options.out, 'dist');
      expect(exportUsage, contains('--watch'));
      expect(exportUsage, contains('--schema'));

      expect(
        () => parseExportOptions(['--watch', '--check']),
        throwsA(isA<ExportUsageException>()),
      );
    });
  });

  group('ExportWatcher', () {
    test('runs immediately and debounces bursts of events', () {
      fakeAsync((async) {
        final controller = StreamController<Object?>();
        var runs = 0;
        final watcher = ExportWatcher(
          events: controller.stream,
          debounce: const Duration(milliseconds: 100),
          onTrigger: () async => runs++,
        );

        unawaited(watcher.start());
        async.flushMicrotasks();
        expect(runs, 1);

        controller
          ..add('a.dart')
          ..add('b.dart')
          ..add('c.dart');
        async.elapse(const Duration(milliseconds: 50));
        expect(runs, 1);

        controller.add('d.dart');
        async.elapse(const Duration(milliseconds: 99));
        expect(runs, 1);

        async.elapse(const Duration(milliseconds: 1));
        expect(runs, 2);

        unawaited(watcher.close());
        unawaited(controller.close());
        async.flushMicrotasks();
      });
    });

    test('coalesces events arriving during an active run into one rerun', () {
      fakeAsync((async) {
        final controller = StreamController<Object?>();
        var runs = 0;
        Completer<void>? gate;
        final watcher = ExportWatcher(
          events: controller.stream,
          debounce: const Duration(milliseconds: 50),
          onTrigger: () async {
            runs++;
            if (runs == 1) {
              gate = Completer<void>();
              await gate!.future;
            }
          },
        );

        unawaited(watcher.start());
        async.flushMicrotasks();
        expect(runs, 1);

        // Multiple debounced triggers while run #1 is still in flight.
        controller.add('edit1.dart');
        async.elapse(const Duration(milliseconds: 60));
        controller.add('edit2.dart');
        async.elapse(const Duration(milliseconds: 60));
        expect(runs, 1);

        // Release run #1 -> exactly one follow-up run occurs.
        gate!.complete();
        async.flushMicrotasks();
        expect(runs, 2);

        unawaited(watcher.close());
        unawaited(controller.close());
        async.flushMicrotasks();
      });
    });

    test('stays alive after trigger errors and stops cleanly on close', () {
      fakeAsync((async) {
        final controller = StreamController<Object?>();
        var runs = 0;
        final errors = <Object>[];
        final watcher = ExportWatcher(
          events: controller.stream,
          debounce: const Duration(milliseconds: 50),
          onTrigger: () async {
            runs++;
            if (runs == 1) throw StateError('syntax error');
          },
          onError: (error, _) => errors.add(error),
        );

        unawaited(watcher.start());
        async.flushMicrotasks();
        expect(runs, 1);
        expect(errors, hasLength(1));

        controller.add('fixed.dart');
        async.elapse(const Duration(milliseconds: 60));
        expect(runs, 2);

        unawaited(watcher.close());
        async.flushMicrotasks();
        controller.add('ignored.dart');
        async.elapse(const Duration(milliseconds: 100));
        expect(runs, 2);

        unawaited(controller.close());
        async.flushMicrotasks();
      });
    });
  });
}
