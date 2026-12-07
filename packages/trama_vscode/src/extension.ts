// Entry point of the extension: loads the source maps of the workspace and
// starts a `trama` child session under each Dart or Flutter debug session
// whose app announces the trama agent (`ext.trama.hello`).

import * as fs from 'node:fs';
import * as path from 'node:path';
import * as vscode from 'vscode';

import { TramaDebugSession, Workspace } from './adapter';
import { SourceMapIndex, parseSourceMap, sha256 } from './source_map';
import { DartSessionAgent } from './vscode_agent';

const helloExtension = 'ext.trama.hello';
const excluded = '**/{node_modules,.dart_tool,.git}/**';

export function activate(context: vscode.ExtensionContext): void {
  const maps = new SourceMapIndex();
  const roots = new Map<string, string>();
  const output = vscode.window.createOutputChannel('trama');
  let loading: Promise<void> = loadSourceMaps(maps, roots, output);
  const reload = debounce(() => {
    loading = loadSourceMaps(maps, roots, output);
  }, 300);
  const workspace: Workspace = {
    hashOf: hashOnDisk,
    packageRoot: (name) => roots.get(name),
    packageOf: (file) => {
      let best: { package: string; file: string; depth: number } | undefined;
      for (const [name, root] of roots) {
        const relative = path.relative(root, file);
        if (relative.startsWith('..') || path.isAbsolute(relative)) continue;
        if (best === undefined || root.length > best.depth) {
          best = { package: name, file: relative.split(path.sep).join('/'), depth: root.length };
        }
      }
      return best && { package: best.package, file: best.file };
    },
  };
  const watcher = vscode.workspace.createFileSystemWatcher('**/*.map.json');
  watcher.onDidCreate(reload);
  watcher.onDidChange(reload);
  watcher.onDidDelete(reload);

  // The isolate each Dart session last announced, and its trama child.
  const isolates = new Map<string, string>();
  const children = new Map<string, vscode.DebugSession>();

  context.subscriptions.push(
    output,
    watcher,
    vscode.debug.registerDebugAdapterDescriptorFactory('trama', {
      async createDebugAdapterDescriptor(session) {
        const parent = session.parentSession;
        const isolateId = session.configuration.isolateId as string | undefined;
        if (parent === undefined || isolateId === undefined) {
          throw new Error('a trama session starts under a Dart debug session of a trama app');
        }
        await loading;
        const agent = new DartSessionAgent(parent, isolateId);
        return new vscode.DebugAdapterInlineImplementation(
          new TramaDebugSession(agent, maps, workspace),
        );
      },
    }),
    vscode.debug.onDidReceiveDebugSessionCustomEvent((event) => {
      const body = event.body as { extensionRPC?: string; isolateId?: string } | undefined;
      if (
        event.session.type !== 'dart' ||
        event.event !== 'dart.serviceExtensionAdded' ||
        body?.extensionRPC !== helloExtension ||
        body.isolateId === undefined ||
        isolates.get(event.session.id) === body.isolateId
      ) {
        return;
      }
      // A new isolate (first run or hot restart): one child for it.
      isolates.set(event.session.id, body.isolateId);
      const old = children.get(event.session.id);
      if (old !== undefined) void vscode.debug.stopDebugging(old);
      void vscode.debug.startDebugging(
        event.session.workspaceFolder,
        {
          type: 'trama',
          request: 'attach',
          name: `trama (${event.session.name})`,
          isolateId: body.isolateId,
        },
        { parentSession: event.session, lifecycleManagedByParent: true, compact: true },
      );
    }),
    vscode.debug.onDidStartDebugSession((session) => {
      if (session.type === 'trama' && session.parentSession !== undefined) {
        children.set(session.parentSession.id, session);
      }
    }),
    vscode.debug.onDidTerminateDebugSession((session) => {
      isolates.delete(session.id);
      children.delete(session.id);
      for (const [parent, child] of children) {
        if (child.id === session.id) children.delete(parent);
      }
    }),
  );
}

export function deactivate(): void {}

/**
 * Reads every trama source map of the workspace into [maps], newest last,
 * each against the folder of its screens package (the `pubspec.yaml` named
 * as the map's `package`); [roots] gets the folder of every package of the
 * workspace.
 */
async function loadSourceMaps(
  maps: SourceMapIndex,
  roots: Map<string, string>,
  output: vscode.OutputChannel,
): Promise<void> {
  roots.clear();
  for (const pubspec of await vscode.workspace.findFiles('**/pubspec.yaml', excluded)) {
    const name = /^name:\s*([\w]+)/m.exec(fs.readFileSync(pubspec.fsPath, 'utf8'))?.[1];
    if (name !== undefined && !roots.has(name)) roots.set(name, path.dirname(pubspec.fsPath));
  }
  const files = (await vscode.workspace.findFiles('**/*.map.json', excluded))
    .map((uri) => ({ file: uri.fsPath, time: fs.statSync(uri.fsPath).mtimeMs }))
    .sort((a, b) => a.time - b.time);
  maps.clear();
  for (const { file } of files) {
    try {
      const map = parseSourceMap(fs.readFileSync(file, 'utf8'));
      const root = roots.get(map.package);
      if (root === undefined) {
        output.appendLine(`${file}: the package ${map.package} is not in the workspace`);
        continue;
      }
      maps.add(map, root);
    } catch {
      // Another kind of .map.json (a JavaScript source map): not ours.
    }
  }
  output.appendLine(`trama: ${maps.size} screen source maps`);
}

function hashOnDisk(file: string): string | undefined {
  try {
    return sha256(fs.readFileSync(file));
  } catch {
    return undefined;
  }
}

function debounce(run: () => void, wait: number): () => void {
  let timer: NodeJS.Timeout | undefined;
  return () => {
    if (timer !== undefined) clearTimeout(timer);
    timer = setTimeout(run, wait);
  };
}
