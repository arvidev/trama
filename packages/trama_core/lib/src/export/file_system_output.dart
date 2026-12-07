import 'dart:io';

import 'output.dart';

/// [ExportOutput] over a folder on disk (`<out>/<namespace>`), what the
/// command line writes to.
///
/// ```dart
/// final output = FileSystemOutput(Directory('build/trama/shop'));
/// final result = writeExport(plan, output, 'build/trama/shop');
/// ```
final class FileSystemOutput implements ExportOutput {
  /// Output over [directory], created on the first write.
  FileSystemOutput(this.directory);

  /// The namespace folder.
  final Directory directory;

  @override
  Set<String> list() {
    if (!directory.existsSync()) return {};
    final prefix = directory.path.length + 1;
    return {
      for (final entity in directory.listSync(
        recursive: true,
        followLinks: false,
      ))
        if (entity is File)
          entity.path.substring(prefix).replaceAll(Platform.pathSeparator, '/'),
    };
  }

  @override
  List<int>? read(String path) {
    final file = _file(path);
    return file.existsSync() ? file.readAsBytesSync() : null;
  }

  @override
  void write(String path, List<int> bytes) {
    final file = _file(path);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes, flush: true);
  }

  @override
  void delete(String path) {
    final file = _file(path);
    if (file.existsSync()) file.deleteSync();
    final parts = path.split('/')..removeLast();
    while (parts.length > 1) {
      final folder = Directory(
        [directory.path, ...parts].join(Platform.pathSeparator),
      );
      if (!folder.existsSync() || folder.listSync().isNotEmpty) return;
      folder.deleteSync();
      parts.removeLast();
    }
  }

  File _file(String path) =>
      File([directory.path, ...path.split('/')].join(Platform.pathSeparator));
}
