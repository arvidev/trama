import 'package:trama/widgets.dart';

/// A helper that writes a step: the map points here, then to its caller.
Action reset(StateRef<int> count) => Do.set(count, const .literal(0)); // @reset
