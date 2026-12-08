import 'package:trama/widgets.dart';

import '../shared/counter_body.dart';
import '../shared/shared_count.dart';

/// The counter as a fragment: no app bar, only the counter, for a Flutter
/// page to show inside itself ("Flutter with trama").
final class CounterFragment extends Screen with SharedCount {
  /// The screen `counter/fragment`.
  CounterFragment() : super('counter/fragment');

  @override
  Widget build() => CounterBody(count: count);
}
