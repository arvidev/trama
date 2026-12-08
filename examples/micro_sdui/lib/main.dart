import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'micro_apps.dart';
import 'trama/host.dart';

void main() => runApp(BaseApp(trama: buildTrama(), apps: microApps));
