import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'counter/shared_counter.dart';
import 'trama/host.dart';

void main() =>
    runApp(CounterApp(trama: buildTrama(), counter: SharedCounter()));
