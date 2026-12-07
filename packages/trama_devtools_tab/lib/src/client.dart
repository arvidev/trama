import 'package:devtools_extensions/devtools_extensions.dart';
import 'package:dtd/dtd.dart';
import 'package:vm_service/vm_service.dart';

import 'protocol.dart';

/// The [TabClient] of the tab inside DevTools, over the VM service of the
/// connected app.
final class ServiceTabClient implements TabClient {
  /// Creates the client; it reaches `serviceManager` only when used.
  const ServiceTabClient();

  @override
  Future<Object?> call(String command, [Map<String, String>? args]) async {
    await serviceManager.onServiceAvailable;
    final response = await serviceManager.callServiceExtensionOnMainIsolate(
      'ext.trama.$command',
      args: args,
    );
    final json = response.json ?? const {};
    if (json['ok'] != true) throw StateError('${json['error']}');
    return json['data'];
  }

  @override
  Stream<TabEvent> get events async* {
    final service = await serviceManager.onServiceAvailable;
    try {
      await service.streamListen(EventStreams.kExtension);
    } on RPCError {
      // DevTools already listens to it.
    }
    await for (final event in service.onExtensionEvent) {
      final kind = event.extensionKind;
      final data = event.extensionData?.data;
      if (kind != null && kind.startsWith('trama:') && data != null) {
        yield TabEvent(kind, Map<String, Object?>.from(data));
      }
    }
  }
}

/// The [SourceOpener] of the tab inside DevTools: through the Dart Tooling
/// Daemon, with the `Editor` service of the IDE (VS Code registers it). The
/// file of a source is looked for in the workspace roots of the IDE, in the
/// folder whose `pubspec.yaml` names the screens package.
final class DtdSourceOpener implements SourceOpener {
  /// Creates the opener; it reaches `dtdManager` only when used.
  DtdSourceOpener();

  final Map<String, Uri?> _packages = {};

  @override
  Future<bool> available() async {
    final dtd = dtdManager.connection.value;
    if (dtd == null) return false;
    try {
      final services = await dtd.getRegisteredServices();
      return services.clientServices.any(
        (service) =>
            service.name == 'Editor' &&
            service.methods.containsKey('navigateToCode'),
      );
    } on Object {
      return false;
    }
  }

  @override
  Future<void> open(Map<String, Object?> source) async {
    final dtd = dtdManager.connection.value;
    if (dtd == null) throw StateError('no Dart Tooling Daemon');
    final package = '${source['package']}';
    final root = _packages.containsKey(package)
        ? _packages[package]
        : _packages[package] = await _find(dtd, package);
    if (root == null) {
      throw StateError('the package $package is not in the workspace');
    }
    await dtd.call(
      'Editor',
      'navigateToCode',
      params: {
        'uri': root.resolve('${source['file']}').toString(),
        'line': source['line'],
        'column': source['column'] ?? 1,
      },
    );
  }

  static const _skip = {'build', 'node_modules', '.dart_tool', '.git'};

  /// The folder of [package], up to three levels under the workspace roots.
  static Future<Uri?> _find(DartToolingDaemon dtd, String package) async {
    final roots = (await dtdManager.workspaceRoots())?.ideWorkspaceRoots;
    var level = [
      for (final root in roots ?? const <Uri>[])
        root.path.endsWith('/') ? root : root.replace(path: '${root.path}/'),
    ];
    final name = RegExp(
      '^name:\\s*${RegExp.escape(package)}\\s*\$',
      multiLine: true,
    );
    for (var depth = 0; depth < 4 && level.isNotEmpty; depth++) {
      final next = <Uri>[];
      for (final folder in level) {
        try {
          final pubspec = await dtd.readFileAsString(
            folder.resolve('pubspec.yaml'),
          );
          if (name.hasMatch(pubspec.content ?? '')) return folder;
        } on Object {
          // No pubspec here.
        }
        try {
          final listed = await dtd.listDirectoryContents(folder);
          for (final uri in listed.uris ?? const <Uri>[]) {
            final segments = uri.pathSegments.where((s) => s.isNotEmpty);
            if (uri.path.endsWith('/') &&
                segments.isNotEmpty &&
                !_skip.contains(segments.last) &&
                !segments.last.startsWith('.')) {
              next.add(uri);
            }
          }
        } on Object {
          // Not readable.
        }
      }
      level = next;
    }
    return null;
  }
}
