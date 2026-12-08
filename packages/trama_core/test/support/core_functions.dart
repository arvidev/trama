import 'package:trama_core/trama.dart';

/// The built-in functions as the runtime gets them from the frozen registry.
final Map<String, TramaFunction> coreFunctionMap =
    (TramaRegistry<void>()..use(coreFunctions)).freeze().functions;
