import 'package:args/command_runner.dart';

import '../context.dart';

/// A command of `trama` that writes through its [context] instead of
/// `print`.
abstract class TramaCommand extends Command<int> {
  /// A command over [context].
  TramaCommand(this.context);

  /// Where the command runs and writes.
  final CliContext context;

  @override
  void printUsage() => context.out.writeln(usage);
}
