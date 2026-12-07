// End to end: the adapter against a real trama screen running on the
// headless `flutter-tester` device (`flutter run -d flutter-tester`) with
// the DevTools agent, over the VM service. It needs Flutter; it runs with `npm run test:e2e`
// (TRAMA_E2E=1, FLUTTER=<flutter binary> when `flutter` is not on PATH).

import assert from 'node:assert/strict';
import { ChildProcess, execFileSync, spawn } from 'node:child_process';
import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';
import { test } from 'node:test';

import type { DebugProtocol } from '@vscode/debugprotocol';

import { TramaDebugSession } from '../src/adapter';
import { SourceMapIndex, sha256 } from '../src/source_map';
import { DapClient } from './dap_client';
import { VmServiceAgent } from './vm_agent';

const flutter = process.env.FLUTTER ?? 'flutter';
const trace = (text: string) => {
  if (process.env.TRAMA_E2E_TRACE === '1') console.error(`e2e: ${text}`);
};
const packages = path.resolve(__dirname, '..', '..', '..');

/** The screen of the test, as its DSL would be written: one step per line. */
const screensSource = `// shop_screens/lib/screens/cart.dart
final cart = Screen(
  id: 'e2e/cart',
  on: {
    'go': [
      total.set(total + 12),
      paid.set(true),
      runs.set(runs + 1),
    ],
  },
);
`;

const hostApp = `import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:trama_flutter/trama_flutter.dart';

Map<String, Object?> _set(String path, Object? value) =>
    {'do': 'set', 'path': path, 'value': value};

void main() {
  final controller = TramaController(
    document: TramaDocument.parse({
      'sdui': 1,
      'id': 'e2e/cart',
      'state': {'total': 0, 'paid': false, 'runs': 0, 'stop': false},
      'on': {
        'go': [
          _set('total', {r'$': 'total + 12'}),
          _set('paid', true),
          _set('runs', {r'$': 'runs + 1'}),
        ],
      },
      'root': {'type': 'column', 'children': []},
    }),
    registry: (TramaWidgets()..use(coreWidgets)).freeze(),
  );
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: TramaView(controller: controller),
    ),
  );
  Timer.periodic(const Duration(milliseconds: 100), (timer) {
    if (controller.read('stop') == true) {
      timer.cancel();
      // ignore: avoid_print
      print('TRAMA_E2E_DONE');
      return;
    }
    unawaited(controller.dispatch('go'));
  });
}
`;

function hostPackage(): string {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'trama-vscode-e2e-'));
  fs.mkdirSync(path.join(dir, 'lib'));
  fs.writeFileSync(
    path.join(dir, 'pubspec.yaml'),
    `name: trama_vscode_e2e
publish_to: none
environment:
  sdk: ^3.14.0
dependencies:
  flutter:
    sdk: flutter
  trama_flutter:
    path: ${path.join(packages, 'trama_flutter')}
dependency_overrides:
  trama_core:
    path: ${path.join(packages, 'trama_core')}
`,
  );
  fs.writeFileSync(path.join(dir, 'lib', 'main.dart'), hostApp);
  fs.mkdirSync(path.join(dir, 'screens', 'lib', 'screens'), { recursive: true });
  fs.writeFileSync(path.join(dir, 'screens', 'lib', 'screens', 'cart.dart'), screensSource);
  execFileSync(flutter, ['pub', 'get'], { cwd: dir, stdio: 'ignore' });
  return dir;
}

function startHost(
  dir: string,
): Promise<{ child: ChildProcess; uri: string; done: Promise<void>; exit: Promise<number> }> {
  const child = spawn(flutter, ['run', '-d', 'flutter-tester', '--start-paused'], { cwd: dir });
  const exit = new Promise<number>((resolve) => child.on('exit', (code) => resolve(code ?? -1)));
  let output = '';
  let seen = '';
  const done = new Promise<void>((resolve) =>
    child.stdout.on('data', (chunk: Buffer) => {
      seen += chunk.toString();
      if (seen.includes('TRAMA_E2E_DONE')) resolve();
    }),
  );
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error(`no VM service:\n${output}`)), 180000);
    child.stdout.on('data', (chunk: Buffer) => {
      output += chunk.toString();
      const match = /(?:listening on|available at:) (http:\/\/\S+)/.exec(output);
      if (match !== null) {
        clearTimeout(timer);
        resolve({ child, uri: match[1], done, exit });
      }
    });
    child.stderr.on('data', (chunk: Buffer) => (output += chunk.toString()));
  });
}

test(
  'breakpoint, stack, variables, evaluate, setVariable and stepping on a real screen',
  { skip: process.env.TRAMA_E2E !== '1' && 'set TRAMA_E2E=1 (needs Flutter)', timeout: 300000 },
  async () => {
    const dir = hostPackage();
    const host = await startHost(dir);
    trace('host started');
    const agent = await VmServiceAgent.connect(host.uri);
    try {
      await agent.attach();
      trace('agent attached');
      const screens = path.join(dir, 'screens');
      const cart = path.join(screens, 'lib', 'screens', 'cart.dart');
      const maps = new SourceMapIndex();
      maps.add(
        {
          screen: 'e2e/cart',
          hash: 'e2e',
          package: 'shop_screens',
          sourceHash: { 'lib/screens/cart.dart': sha256(screensSource) },
          locations: {
            'on.go[0]': [{ file: 'lib/screens/cart.dart', line: 6, column: 7 }],
            'on.go[1]': [{ file: 'lib/screens/cart.dart', line: 7, column: 7 }],
            'on.go[2]': [{ file: 'lib/screens/cart.dart', line: 8, column: 7 }],
          },
        },
        screens,
      );
      const session = new TramaDebugSession(agent, maps, {
        hashOf: (file) => (fs.existsSync(file) ? sha256(fs.readFileSync(file)) : undefined),
      });
      const client = new DapClient(session);
      await client.request('initialize', { adapterID: 'trama', linesStartAt1: true, pathFormat: 'path' });
      const attached = await client.request('attach', { isolateId: agent.isolateId });
      assert.equal(attached.success, true, attached.message);
      assert.ok(session.agentHello?.capabilities.includes('breakpoints'));
      trace('adapter attached');

      const stopped = client.nextEvent<DebugProtocol.StoppedEvent['body']>('stopped');
      const set = await client.request<DebugProtocol.SetBreakpointsResponse['body']>(
        'setBreakpoints',
        { source: { path: cart }, breakpoints: [{ line: 7 }] },
      );
      assert.deepEqual(set.body.breakpoints.map((b) => [b.verified, b.line]), [[true, 7]]);
      await session.settled;
      assert.equal((await stopped).body.reason, 'breakpoint');
      trace('stopped at the breakpoint');

      const stack = await client.request<DebugProtocol.StackTraceResponse['body']>('stackTrace', {
        threadId: 1,
      });
      const top = stack.body.stackFrames[0];
      assert.equal(top.source?.path, cart);
      assert.equal(top.line, 7);

      const scopes = await client.request<DebugProtocol.ScopesResponse['body']>('scopes', {
        frameId: top.id,
      });
      const state = scopes.body.scopes.find((scope) => scope.name === 'State')!;
      const variables = await client.request<DebugProtocol.VariablesResponse['body']>('variables', {
        variablesReference: state.variablesReference,
      });
      const total = variables.body.variables.find((variable) => variable.name === 'total');
      assert.ok(total !== undefined && Number(total.value) >= 12);

      const evaluated = await client.request<DebugProtocol.EvaluateResponse['body']>('evaluate', {
        expression: 'total + 1',
        context: 'watch',
      });
      assert.equal(Number(evaluated.body.result), Number(total.value) + 1);

      const written = await client.request<DebugProtocol.SetVariableResponse['body']>('setVariable', {
        variablesReference: state.variablesReference,
        name: 'total',
        value: '1000',
      });
      assert.equal(written.success, true, written.message);
      assert.equal(written.body.value, '1000');
      trace('variable written');

      // F10: the next step of the same list, on line 8.
      const stepped = client.nextEvent<DebugProtocol.StoppedEvent['body']>('stopped');
      await client.request('next', { threadId: 1 });
      assert.equal((await stepped).body.reason, 'step');
      const next = await client.request<DebugProtocol.StackTraceResponse['body']>('stackTrace', {
        threadId: 1,
      });
      assert.equal(next.body.stackFrames[0].line, 8);

      // Clear the breakpoints, let it go and stop the host.
      await client.request('setBreakpoints', { source: { path: cart }, breakpoints: [] });
      await session.settled;
      await client.request('continue', { threadId: 1 });
      const sessions = (await agent.call('sessions')).data as { sessions: { id: number }[] };
      await agent.call('write', {
        session: `${sessions.sessions[0].id}`,
        path: 'stop',
        value: 'true',
      });
      await host.done;
      host.child.stdin?.write('q');
      assert.equal(await host.exit, 0);
    } finally {
      agent.close();
      host.child.kill();
      fs.rmSync(dir, { recursive: true, force: true });
    }
  },
);
