import 'package:trama_core/trama.dart';

/// As funções embutidas como o runtime as recebe do registro congelado.
final Map<String, TramaFunction> coreFunctionMap =
    (TramaRegistry<void>()..use(coreFunctions)).freeze().functions;
