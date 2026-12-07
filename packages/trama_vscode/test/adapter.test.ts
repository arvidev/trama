import assert from 'node:assert/strict';
import * as path from 'node:path';
import { test } from 'node:test';

import type { DebugProtocol } from '@vscode/debugprotocol';

import { TramaDebugSession } from '../src/adapter';
import { SourceMapIndex, parseSourceMap, sha256 } from '../src/source_map';
import { DapClient } from './dap_client';
import { FakeAgent } from './fake_agent';
import { cartMap } from './fixtures';

const root = path.join(path.sep, 'work', 'shop_screens');
const cart = path.join(root, 'lib', 'screens', 'cart.dart');
const helpers = path.join(root, 'lib', 'screens', 'helpers.dart');

function setUp(hashes: Record<string, string> = {}, ...capabilities: string[]) {
  const agent = new FakeAgent().withCapabilities(...capabilities);
  const maps = new SourceMapIndex();
  maps.add(parseSourceMap(JSON.stringify(cartMap)), root);
  const session = new TramaDebugSession(agent, maps, {
    hashOf: (file) => hashes[file],
    packageRoot: (name) => (name === 'shop_screens' ? root : undefined),
    packageOf: (file) =>
      file.startsWith(root + path.sep)
        ? { package: 'shop_screens', file: path.relative(root, file).split(path.sep).join('/') }
        : undefined,
  });
  return { agent, session, client: new DapClient(session) };
}

async function attach(client: DapClient) {
  await client.request('initialize', { adapterID: 'trama', linesStartAt1: true, pathFormat: 'path' });
  return client.request('attach', { isolateId: 'isolates/1' });
}

/** A pause at the step written on line 88, inside the step of line 20. */
const pause = {
  pause: 7,
  reason: 'breakpoint',
  breakpoint: '1@root.children[3].on.tap[1]',
  session: 3,
  screen: 'shop/cart',
  location: 'root.children[3].on.tap[1]',
  name: 'shop.pay',
  stack: ['root.children[3].on.tap[1]', 'root.on.init[0]', 'actions.unknown[0]'],
  frame: 7,
  args: { amount: 12, items: ['a'] },
  locals: { event: 'tap' },
};

const files = { [cart]: sha256('cart v1'), [helpers]: sha256('helpers') };

test('attach says hello, asks for a pause in course and sends initialized', async () => {
  const { agent, session, client } = setUp();
  const response = await attach(client);
  assert.equal(response.success, true);
  assert.deepEqual(agent.calls.map((call) => call.method), ['hello', 'paused']);
  assert.equal(session.agentHello?.protocol, 1);
  assert.equal(agent.listening, 1);
  assert.equal(client.named('initialized').length, 1);

  const threads = await client.request<DebugProtocol.ThreadsResponse['body']>('threads');
  assert.deepEqual(
    threads.body.threads.map((thread) => [thread.id, thread.name]),
    [[1, 'trama']],
  );
  await client.request('disconnect', {});
  assert.equal(agent.listening, 0);
});

test('attach fails on another protocol or a refused hello', async () => {
  const other = setUp();
  other.agent.replies.set('hello', { ok: true, data: { protocol: 2, capabilities: [] } });
  const response = await attach(other.client);
  assert.equal(response.success, false);
  assert.match(response.message ?? '', /protocol 2/);

  const refused = setUp();
  refused.agent.replies.set('hello', { ok: false, error: 'no agent' });
  const failed = await attach(refused.client);
  assert.equal(failed.success, false);
  assert.match(failed.message ?? '', /no agent/);
});

test('a pause already in course when attaching stops the thread', async () => {
  const { agent, client } = setUp(files, 'breakpoints');
  agent.replies.set('paused', { ok: true, data: pause });
  const stopped = client.nextEvent<DebugProtocol.StoppedEvent['body']>('stopped');
  await attach(client);
  assert.equal((await stopped).body.reason, 'breakpoint');
});

test('setBreakpoints verifies DSL lines from the map and sends their locations', async () => {
  const { agent, session, client } = setUp(files, 'breakpoints', 'conditions');
  agent.replies.set('setBreakpoints', { ok: true, data: [] });
  await attach(client);
  const response = await client.request<DebugProtocol.SetBreakpointsResponse['body']>(
    'setBreakpoints',
    {
      source: { path: cart },
      breakpoints: [{ line: 85, condition: 'args.amount > 10', hitCondition: '%2' }, { line: 90 }, { line: 500 }],
    },
  );
  assert.deepEqual(
    response.body.breakpoints.map((b) => [b.verified, b.line]),
    [
      [true, 88],
      [true, 90],
      [false, 500],
    ],
  );
  const [first, second] = response.body.breakpoints;
  await session.settled;
  const sent = JSON.parse(agent.paramsOf('setBreakpoints').at(-1)!.breakpoints);
  assert.deepEqual(sent, [
    {
      id: `${first.id}@root.children[3].on.tap[1]`,
      kind: 'action',
      location: 'root.children[3].on.tap[1]',
      screen: 'shop/cart',
      condition: 'args.amount > 10',
      hitCondition: '%2',
    },
    {
      id: `${second.id}@root.children[3].on.tap[2]`,
      kind: 'action',
      location: 'root.children[3].on.tap[2]',
      screen: 'shop/cart',
    },
  ]);
});

test('without the conditions capability, conditions are not sent', async () => {
  const { agent, session, client } = setUp(files, 'breakpoints');
  agent.replies.set('setBreakpoints', { ok: true, data: [] });
  await attach(client);
  await client.request('setBreakpoints', {
    source: { path: cart },
    breakpoints: [{ line: 88, logMessage: 'paid ${args.amount}' }],
  });
  await session.settled;
  const [sent] = JSON.parse(agent.paramsOf('setBreakpoints').at(-1)!.breakpoints);
  assert.equal(sent.logMessage, undefined);
});

test('function breakpoints are actions by name or nodes; filters are failed steps', async () => {
  const { agent, session, client } = setUp(files, 'breakpoints', 'conditions');
  agent.replies.set('setBreakpoints', { ok: true, data: [] });
  await attach(client);
  const functions = await client.request<DebugProtocol.SetFunctionBreakpointsResponse['body']>(
    'setFunctionBreakpoints',
    { breakpoints: [{ name: 'shop.pay' }, { name: 'node:checkout', condition: 'x' }] },
  );
  assert.deepEqual(
    functions.body.breakpoints.map((b) => b.verified),
    [true, true],
  );
  await client.request('setExceptionBreakpoints', { filters: ['unhandled'] });
  await session.settled;
  const sent = JSON.parse(agent.paramsOf('setBreakpoints').at(-1)!.breakpoints);
  assert.deepEqual(sent, [
    { id: `${functions.body.breakpoints[0].id}`, kind: 'action', name: 'shop.pay' },
    { id: `${functions.body.breakpoints[1].id}`, kind: 'node', node: 'checkout', condition: 'x' },
    { id: 'failure', kind: 'failure', unhandledOnly: true },
  ]);
});

test('a stale map still verifies, with a message', async () => {
  const { client } = setUp({ [cart]: sha256('cart v2') });
  await attach(client);
  const response = await client.request<DebugProtocol.SetBreakpointsResponse['body']>(
    'setBreakpoints',
    { source: { path: cart }, breakpoints: [{ line: 88 }] },
  );
  const [breakpoint] = response.body.breakpoints;
  assert.equal(breakpoint.verified, true);
  assert.match(breakpoint.message ?? '', /out of date/);
});

test('breakpoints in Dart files of the app are left to the Dart session', async () => {
  const { session, client } = setUp();
  await attach(client);
  const main = path.join(root, '..', 'app', 'lib', 'main.dart');
  const response = await client.request<DebugProtocol.SetBreakpointsResponse['body']>(
    'setBreakpoints',
    { source: { path: main }, breakpoints: [{ line: 3 }] },
  );
  const [breakpoint] = response.body.breakpoints;
  assert.equal(breakpoint.verified, false);
  assert.equal(breakpoint.message, undefined);
  assert.equal(session.breakpoints.has(main), false);
});

test('a pause shows as stopped, with DSL frames, scopes and variables', async () => {
  const { agent, client } = setUp(files, 'breakpoints');
  await attach(client);
  const stopped = client.nextEvent<DebugProtocol.StoppedEvent['body']>('stopped');
  agent.emit({ kind: 'trama:paused', data: pause });
  const event = await stopped;
  assert.equal(event.body.reason, 'breakpoint');
  assert.equal(event.body.threadId, 1);
  assert.deepEqual(event.body.hitBreakpointIds, [1]);
  assert.match(event.body.description ?? '', /shop\.pay/);

  const stack = await client.request<DebugProtocol.StackTraceResponse['body']>('stackTrace', {
    threadId: 1,
  });
  assert.deepEqual(
    stack.body.stackFrames.map((frame) => [frame.name, frame.source?.path, frame.line]),
    [
      ['shop.pay', helpers, 14],
      ['shop.pay (called from)', cart, 88],
      ['root.on.init[0]', cart, 20],
      ['actions.unknown[0]', undefined, 0],
    ],
  );

  const scopes = await client.request<DebugProtocol.ScopesResponse['body']>('scopes', {
    frameId: stack.body.stackFrames[0].id,
  });
  assert.deepEqual(
    scopes.body.scopes.map((scope) => scope.name),
    ['Arguments', 'Locals', 'State', 'Env', 'Params'],
  );
  const lower = await client.request<DebugProtocol.ScopesResponse['body']>('scopes', {
    frameId: stack.body.stackFrames[2].id,
  });
  assert.deepEqual(lower.body.scopes, []);

  const args = await client.request<DebugProtocol.VariablesResponse['body']>('variables', {
    variablesReference: scopes.body.scopes[0].variablesReference,
  });
  assert.deepEqual(
    args.body.variables.map((variable) => [variable.name, variable.value]),
    [
      ['amount', '12'],
      ['items', 'List(1)'],
    ],
  );

  agent.replies.set('variables', {
    ok: true,
    data: {
      path: 'state',
      total: 2,
      variables: [
        { name: 'cart', path: 'state.cart', value: 'Map(2)', expandable: true },
        { name: 'name', path: 'state.name', value: 'Ana', expandable: false },
      ],
    },
  });
  const state = await client.request<DebugProtocol.VariablesResponse['body']>('variables', {
    variablesReference: scopes.body.scopes[2].variablesReference,
  });
  assert.deepEqual(agent.paramsOf('variables').at(-1), {
    frame: '7',
    path: 'state',
    offset: '0',
    count: '100',
  });
  assert.deepEqual(
    state.body.variables.map((variable) => [variable.name, variable.value, variable.variablesReference > 0]),
    [
      ['cart', 'Map(2)', true],
      ['name', '"Ana"', false],
    ],
  );
  assert.deepEqual(
    state.body.variables.map((variable) => variable.evaluateName),
    ['cart', 'name'],
  );
  agent.replies.set('variables', { ok: true, data: { path: 'state.cart', total: 0, variables: [] } });
  await client.request('variables', { variablesReference: state.body.variables[0].variablesReference });
  assert.equal(agent.paramsOf('variables').at(-1)!.path, 'state.cart');
});

test('setVariable writes the state; evaluate runs in the paused frame', async () => {
  const { agent, client } = setUp(files, 'breakpoints');
  await attach(client);
  agent.emit({ kind: 'trama:paused', data: pause });
  const stack = await client.request<DebugProtocol.StackTraceResponse['body']>('stackTrace', { threadId: 1 });
  const scopes = await client.request<DebugProtocol.ScopesResponse['body']>('scopes', {
    frameId: stack.body.stackFrames[0].id,
  });
  agent.replies.set('variables', {
    ok: true,
    data: { variables: [{ name: 'cart', path: 'state.cart', value: 'Map(1)', expandable: true }] },
  });
  const state = await client.request<DebugProtocol.VariablesResponse['body']>('variables', {
    variablesReference: scopes.body.scopes[2].variablesReference,
  });
  agent.replies.set('write', { ok: true, data: { state: { cart: { total: 30 } } } });
  const written = await client.request<DebugProtocol.SetVariableResponse['body']>('setVariable', {
    variablesReference: state.body.variables[0].variablesReference,
    name: 'total',
    value: '30',
  });
  assert.equal(written.success, true);
  assert.equal(written.body.value, '30');
  assert.deepEqual(agent.paramsOf('write').at(-1), { session: '3', path: 'cart.total', value: '30' });

  const locals = await client.request('setVariable', {
    variablesReference: scopes.body.scopes[1].variablesReference,
    name: 'event',
    value: '"x"',
  });
  assert.equal(locals.success, false);

  agent.replies.set('eval', { ok: true, data: { value: { a: 1 } } });
  const evaluated = await client.request<DebugProtocol.EvaluateResponse['body']>('evaluate', {
    expression: 'cart',
    context: 'watch',
  });
  assert.equal(evaluated.body.result, 'Map(1)');
  assert.ok(evaluated.body.variablesReference > 0);
  assert.deepEqual(agent.paramsOf('eval').at(-1), { expression: 'cart', frame: '7', session: '3' });

  agent.replies.set('eval', { ok: false, error: 'unknown name nope' });
  const failed = await client.request('evaluate', { expression: 'nope' });
  assert.equal(failed.success, false);
  assert.match(failed.message ?? '', /unknown name nope/);
});

test('continue, next, stepIn, stepOut and pause call the agent', async () => {
  const { agent, client } = setUp(files, 'breakpoints');
  agent.replies.set('resume', { ok: true, data: true });
  agent.replies.set('pauseAll', { ok: true, data: true });
  await attach(client);
  for (const [request, mode] of [
    ['continue', 'continue'],
    ['next', 'next'],
    ['stepIn', 'in'],
    ['stepOut', 'out'],
  ]) {
    agent.emit({ kind: 'trama:paused', data: pause });
    const continued = client.nextEvent('continued');
    const response = await client.request(request, { threadId: 1 });
    assert.equal(response.success, true);
    await continued;
    assert.equal(agent.paramsOf('resume').at(-1)!.mode, mode);
  }
  await client.request('pause', { threadId: 1 });
  assert.equal(agent.paramsOf('pauseAll').length, 1);
});

test('a whole-app pause reads through the statics of the agent and resumes through Dart', async () => {
  const { agent, client } = setUp(files, 'breakpoints', 'wholeApp');
  await attach(client);
  agent.emit({ kind: 'trama:paused', data: { ...pause, wholeApp: true } });
  const stack = await client.request<DebugProtocol.StackTraceResponse['body']>('stackTrace', { threadId: 1 });
  const scopes = await client.request<DebugProtocol.ScopesResponse['body']>('scopes', {
    frameId: stack.body.stackFrames[0].id,
  });
  assert.deepEqual(
    scopes.body.scopes.map((scope) => scope.name),
    ['Arguments', 'Locals', 'State', 'Env', 'Params'],
  );
  agent.wholeAppReplies.set('variablesJson("locals")', {
    ok: true,
    data: { variables: [{ name: 'event', path: 'locals.event', value: 'tap' }] },
  });
  const locals = await client.request<DebugProtocol.VariablesResponse['body']>('variables', {
    variablesReference: scopes.body.scopes[1].variablesReference,
  });
  assert.deepEqual(locals.body.variables.map((variable) => variable.name), ['event']);
  agent.wholeAppReplies.set('evalJson("\\${total} + 1")', { ok: true, data: { value: 3 } });
  const evaluated = await client.request<DebugProtocol.EvaluateResponse['body']>('evaluate', {
    expression: '${total} + 1',
  });
  assert.equal(evaluated.body.result, '3');
  assert.equal(agent.paramsOf('variables').length, 0);
  assert.equal(agent.paramsOf('eval').length, 0);
  const write = await client.request('setVariable', {
    variablesReference: scopes.body.scopes[2].variablesReference,
    name: 'total',
    value: '1',
  });
  assert.equal(write.success, false);
  await client.request('next', { threadId: 1 });
  assert.deepEqual(agent.wholeAppResumes, ['next']);
  assert.equal(agent.paramsOf('resume').length, 0);
});

test('Break on Value Change on a state variable sets a state breakpoint', async () => {
  const { agent, session, client } = setUp(files, 'breakpoints', 'conditions');
  agent.replies.set('setBreakpoints', { ok: true, data: [] });
  await attach(client);
  agent.emit({ kind: 'trama:paused', data: pause });
  const stack = await client.request<DebugProtocol.StackTraceResponse['body']>('stackTrace', { threadId: 1 });
  const scopes = await client.request<DebugProtocol.ScopesResponse['body']>('scopes', {
    frameId: stack.body.stackFrames[0].id,
  });
  agent.replies.set('variables', {
    ok: true,
    data: { variables: [{ name: 'cart', path: 'state.cart', value: 'Map(1)', expandable: true }] },
  });
  const state = await client.request<DebugProtocol.VariablesResponse['body']>('variables', {
    variablesReference: scopes.body.scopes[2].variablesReference,
  });
  const info = await client.request<DebugProtocol.DataBreakpointInfoResponse['body']>('dataBreakpointInfo', {
    variablesReference: state.body.variables[0].variablesReference,
    name: 'total',
  });
  assert.equal(info.body.dataId, 'cart.total');
  const locals = await client.request<DebugProtocol.DataBreakpointInfoResponse['body']>('dataBreakpointInfo', {
    variablesReference: scopes.body.scopes[1].variablesReference,
    name: 'event',
  });
  assert.equal(locals.body.dataId, null);
  const set = await client.request<DebugProtocol.SetDataBreakpointsResponse['body']>('setDataBreakpoints', {
    breakpoints: [{ dataId: 'cart.total', accessType: 'write' }],
  });
  assert.equal(set.body.breakpoints[0].verified, true);
  await session.settled;
  const sent = JSON.parse(agent.paramsOf('setBreakpoints').at(-1)!.breakpoints);
  assert.deepEqual(sent, [{ id: `${set.body.breakpoints[0].id}`, kind: 'state', path: 'cart.total' }]);
});

test('a pause that arrives before the answer to next stays', async () => {
  const { agent, client } = setUp(files, 'breakpoints');
  agent.replies.set('resume', { ok: true, data: true });
  await attach(client);
  agent.emit({ kind: 'trama:paused', data: pause });
  agent.beforeReply = (method) => {
    if (method !== 'resume') return;
    agent.emit({ kind: 'trama:resumed', data: { pause: 7, reason: 'next' } });
    agent.emit({
      kind: 'trama:paused',
      data: { ...pause, pause: 8, frame: 8, reason: 'step', location: 'root.children[3].on.tap[2]', stack: ['root.children[3].on.tap[2]'] },
    });
  };
  await client.request('next', { threadId: 1 });
  const stack = await client.request<DebugProtocol.StackTraceResponse['body']>('stackTrace', { threadId: 1 });
  assert.equal(stack.body.stackFrames[0].line, 90);
});

test('the agent resuming on its own continues the thread', async () => {
  const { agent, client } = setUp(files, 'breakpoints');
  await attach(client);
  agent.emit({ kind: 'trama:paused', data: pause });
  const continued = client.nextEvent<DebugProtocol.ContinuedEvent['body']>('continued');
  agent.emit({ kind: 'trama:resumed', data: { ...pause, reason: 'cancelled' } });
  assert.equal((await continued).body.allThreadsContinued, true);
});

test('stale frames warn once; logpoints and failed conditions reach the editor', async () => {
  const { agent, client } = setUp({ ...files, [cart]: sha256('cart v2') }, 'breakpoints', 'conditions');
  await attach(client);
  agent.emit({ kind: 'trama:paused', data: pause });
  await client.request('stackTrace', { threadId: 1 });
  await client.request('stackTrace', { threadId: 1 });
  const warnings = client
    .named<DebugProtocol.OutputEvent['body']>('output')
    .filter((event) => /out of date/.test(event.body.output));
  assert.equal(warnings.length, 1);

  agent.emit({
    kind: 'trama:log',
    data: {
      entries: [
        { seq: 4, kind: 'log', message: 'paid 12', location: 'root.children[3].on.tap[2]' },
        { seq: 5, kind: 'step', name: 'set' },
        { seq: 4, kind: 'log', message: 'paid 12' },
      ],
    },
  });
  const logs = client
    .named<DebugProtocol.OutputEvent['body']>('output')
    .filter((event) => event.body.output === 'paid 12\n');
  assert.equal(logs.length, 1);
  assert.equal(logs[0].body.line, 90);

  const changed = client.nextEvent<DebugProtocol.BreakpointEvent['body']>('breakpoint');
  agent.emit({
    kind: 'trama:breakpoint',
    data: { id: '9@root.on.init[0]', enabled: false, error: 'unknown name totl' },
  });
  const event = await changed;
  assert.equal(event.body.breakpoint.id, 9);
  assert.equal(event.body.breakpoint.verified, false);
  assert.match(event.body.breakpoint.message ?? '', /totl/);
});

test('disconnect clears the breakpoints of the app and lets it go', async () => {
  const { agent, client } = setUp(files, 'breakpoints');
  await attach(client);
  agent.emit({ kind: 'trama:paused', data: pause });
  await client.request('disconnect', {});
  assert.equal(agent.paramsOf('setBreakpoints').at(-1)!.breakpoints, '[]');
  assert.equal(agent.paramsOf('resume').at(-1)!.mode, 'continue');
});

test('a screen without a map in the workspace takes the map the app read', async () => {
  const { agent, client } = setUp(files, 'breakpoints', 'sourceMap');
  await attach(client);
  // Its package is in the workspace: the frames open its files.
  agent.replies.set('sourceMap', {
    ok: true,
    data: { ...cartMap, screen: 'shop/promo', locations: { 'on.init[0]': [['lib/screens/cart.dart', 20, 9]] } },
  });
  agent.emit({
    kind: 'trama:paused',
    data: { ...pause, screen: 'shop/promo', location: 'on.init[0]', stack: ['on.init[0]'], name: 'set' },
  });
  const here = await client.request<DebugProtocol.StackTraceResponse['body']>('stackTrace', { threadId: 1 });
  assert.deepEqual([here.body.stackFrames[0].source?.path, here.body.stackFrames[0].line], [cart, 20]);
  assert.deepEqual(agent.paramsOf('sourceMap'), [{ screen: 'shop/promo' }]);

  // A package of another team: the lines show as text.
  agent.replies.set('sourceMap', {
    ok: true,
    data: { ...cartMap, screen: 'team/banner', package: 'team_screens', locations: { 'on.tap[0]': [['lib/banner.dart', 7, 3]] } },
  });
  agent.emit({
    kind: 'trama:paused',
    data: { ...pause, screen: 'team/banner', location: 'on.tap[0]', stack: ['on.tap[0]'], name: 'emit' },
  });
  const there = await client.request<DebugProtocol.StackTraceResponse['body']>('stackTrace', { threadId: 1 });
  assert.equal(there.body.stackFrames[0].source, undefined);
  assert.equal(there.body.stackFrames[0].name, 'emit (team_screens lib/banner.dart:7)');
  await client.request('stackTrace', { threadId: 1 });
  assert.equal(agent.paramsOf('sourceMap').length, 2);
});

test('a screens file no workspace map covers is verified by the app', async () => {
  const { agent, session, client } = setUp(files, 'breakpoints', 'sourceMap');
  agent.replies.set('setBreakpoints', { ok: true, data: [] });
  await attach(client);
  const promo = path.join(root, 'lib', 'screens', 'promo.dart');
  agent.call = async (method, params = {}) => {
    agent.calls.push({ method, params });
    if (method === 'locationsAt') {
      return {
        ok: true,
        data: params.line === '5' ? [{ screen: 'shop/promo', location: 'on.init[0]' }] : [],
      };
    }
    return agent.replies.get(method) ?? { ok: false, error: 'unknown' };
  };
  const response = await client.request<DebugProtocol.SetBreakpointsResponse['body']>(
    'setBreakpoints',
    { source: { path: promo }, breakpoints: [{ line: 5 }, { line: 9 }] },
  );
  assert.deepEqual(
    response.body.breakpoints.map((b) => b.verified),
    [true, false],
  );
  assert.deepEqual(agent.paramsOf('locationsAt')[0], { file: 'lib/screens/promo.dart', line: '5' });
  await session.settled;
  const sent = JSON.parse(agent.paramsOf('setBreakpoints').at(-1)!.breakpoints);
  assert.deepEqual(sent.map((b: { location: string; screen: string }) => [b.location, b.screen]), [
    ['on.init[0]', 'shop/promo'],
  ]);

  // Dart code of the app: the app has no step there, trama says nothing.
  const main = path.join(root, 'lib', 'main.dart');
  const app = await client.request<DebugProtocol.SetBreakpointsResponse['body']>('setBreakpoints', {
    source: { path: main },
    breakpoints: [{ line: 3 }],
  });
  assert.equal(app.body.breakpoints[0].message, undefined);
  assert.equal(session.breakpoints.has(main), false);
});
