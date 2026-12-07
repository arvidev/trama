/// The `trama_lint` analyzer plugin. The analysis server loads it from
/// `lib/main.dart`; enable it with a preset in `analysis_options.yaml`:
///
/// ```yaml
/// include: package:trama_lint/strict.yaml
/// ```
library;

export 'main.dart' show TramaLintPlugin, plugin;
