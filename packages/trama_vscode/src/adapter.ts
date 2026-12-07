// The `trama` debug adapter: a child session of the Dart or Flutter debug
// session of the app. It runs inline in the extension host and reaches the
// app only through an [Agent]: breakpoints on the lines of the screens DSL
// (verified by the source maps, sent as step locations), the pause of a
// sequence as a stopped thread, its stack as DSL frames, the scopes and
// variables of the paused step, evaluate, setVariable on the state and the
// step commands.

import {
  Breakpoint,
  BreakpointEvent,
  ContinuedEvent,
  DebugSession,
  InitializedEvent,
  OutputEvent,
  Scope,
  Source,
  StackFrame,
  StoppedEvent,
  Thread,
} from '@vscode/debugadapter';
import type { DebugProtocol } from '@vscode/debugprotocol';

import {
  Agent,
  AgentEvent,
  AgentHello,
  AgentReply,
  agentProtocol,
  command,
  dartLiteral,
  hello,
} from './agent';
import { SourceMap, SourceMapIndex, SourcePlace, parseSourceMap } from './source_map';

/** What the adapter reads of the workspace (all optional). */
export interface Workspace {
  /** The SHA-256 of a file on disk, or undefined when it is not there. */
  hashOf?(file: string): string | undefined;
  /** The folder of the screens package [name] in the workspace. */
  packageRoot?(name: string): string | undefined;
  /** The package of the absolute [file] and its path relative to it. */
  packageOf?(file: string): { package: string; file: string } | undefined;
}

/** The arguments of the `attach` request the extension makes. */
export interface TramaAttachArguments extends DebugProtocol.AttachRequestArguments {
  /** The isolate of the app where the agent runs. */
  readonly isolateId?: string;
}

/** A breakpoint the adapter answered, with the step locations it stands for. */
export interface TramaBreakpoint {
  readonly id: number;
  readonly file: string;
  readonly line: number;
  readonly verified: boolean;
  readonly locations: readonly string[];
  readonly screens: readonly string[];
  readonly message?: string;
  readonly condition?: string;
  readonly hitCondition?: string;
  readonly logMessage?: string;
}

/** A pause of the agent (`trama:paused`), the fields the adapter reads. */
export interface Pause {
  readonly pause?: number;
  readonly reason?: string;
  readonly breakpoint?: string | null;
  readonly session?: number;
  readonly screen?: string;
  readonly location?: string;
  readonly name?: string;
  readonly stack?: readonly string[];
  readonly frame?: number;
  readonly args?: unknown;
  readonly locals?: unknown;
  readonly error?: unknown;
  readonly change?: unknown;
  readonly wholeApp?: boolean;
}

/** All sequences of the app stop together (the gate), so one thread. */
const tramaThread = 1;

/** The exception filters: breakpoints of kind `failure`. */
const failureFilters: DebugProtocol.ExceptionBreakpointsFilter[] = [
  { filter: 'failures', label: 'Failed steps', default: false },
  {
    filter: 'unhandled',
    label: 'Failed steps without onError',
    default: false,
  },
];

/** What a variables reference stands for. */
type Reference =
  | { readonly kind: 'agent'; readonly path: string }
  | { readonly kind: 'value'; readonly value: unknown };

/** What a stack frame id stands for. */
interface FrameInfo {
  readonly location: string;
  readonly top: boolean;
}

export class TramaDebugSession extends DebugSession {
  private hello?: AgentHello;
  private stopListening?: () => void;
  private nextBreakpoint = 1;
  private readonly breakpointsByFile = new Map<string, TramaBreakpoint[]>();
  private functionBreakpoints: { id: number; json: Record<string, unknown> }[] = [];
  private dataBreakpoints: { id: number; json: Record<string, unknown> }[] = [];
  private failureBreakpoint?: Record<string, unknown>;
  private pause?: Pause;
  private readonly frames = new Map<number, FrameInfo>();
  private readonly references = new Map<number, Reference>();
  private nextReference = 1;
  private lastLog = 0;
  private readonly warnedStale = new Set<string>();
  private agentBreakpointsSent: Promise<void> = Promise.resolve();
  /** Screens whose map was asked to the app (`ext.trama.sourceMap`). */
  private readonly asked = new Set<string>();
  /** Maps from the app whose package is not in the workspace. */
  private readonly elsewhere = new Map<string, SourceMap>();

  /**
   * A session that calls [agent] and verifies breakpoints with [maps] (the
   * source maps of the workspace) and with the maps the app read; the
   * [workspace] tells which files are on disk (and their hash, to tell a
   * map is out of date) and where the screens packages are.
   */
  constructor(
    private readonly agent: Agent,
    private readonly maps: SourceMapIndex,
    private readonly workspace: Workspace = {},
  ) {
    super();
    this.setDebuggerLinesStartAt1(true);
    this.setDebuggerColumnsStartAt1(true);
  }

  private hashOf(file: string): string | undefined {
    return this.workspace.hashOf?.(file);
  }

  /** What the agent said in `hello`, after `attach`. */
  get agentHello(): AgentHello | undefined {
    return this.hello;
  }

  /** Every line breakpoint answered, by file. */
  get breakpoints(): ReadonlyMap<string, readonly TramaBreakpoint[]> {
    return this.breakpointsByFile;
  }

  /** Waits for the last `setBreakpoints` sent to the agent (tests). */
  get settled(): Promise<void> {
    return this.agentBreakpointsSent;
  }

  private can(capability: string): boolean {
    return this.hello?.capabilities.includes(capability) ?? false;
  }

  protected override initializeRequest(
    response: DebugProtocol.InitializeResponse,
    _args: DebugProtocol.InitializeRequestArguments,
  ): void {
    response.body = {
      ...response.body,
      supportsConfigurationDoneRequest: true,
      supportsFunctionBreakpoints: true,
      supportsSetVariable: true,
      supportsEvaluateForHovers: true,
      // Conditions, hit counts, logpoints and failed steps reach apps whose
      // agent lists `conditions`; older apps stop at every hit.
      supportsConditionalBreakpoints: true,
      supportsHitConditionalBreakpoints: true,
      supportsLogPoints: true,
      exceptionBreakpointFilters: failureFilters,
      // "Break on Value Change" on a state variable: a `state` breakpoint.
      supportsDataBreakpoints: true,
    };
    this.sendResponse(response);
  }

  protected override async attachRequest(
    response: DebugProtocol.AttachResponse,
    _args: TramaAttachArguments,
  ): Promise<void> {
    try {
      const said = await hello(this.agent);
      if (said.protocol !== agentProtocol) {
        this.sendErrorResponse(
          response,
          1,
          `the app speaks trama protocol ${said.protocol}; this extension speaks ${agentProtocol}`,
        );
        return;
      }
      this.hello = said;
      this.stopListening = this.agent.onEvent((event) => this.onAgentEvent(event));
    } catch (error) {
      this.sendErrorResponse(response, 2, message(error));
      return;
    }
    this.sendResponse(response);
    this.sendEvent(new InitializedEvent());
    try {
      // A sequence may be paused already (by the tab, or before a restart
      // of this session).
      const paused = await this.agent.call('paused');
      if (paused.ok && paused.data) this.stopped(paused.data as Pause);
    } catch (error) {
      this.sendEvent(new OutputEvent(`trama: ${message(error)}\n`, 'stderr'));
    }
  }

  // Breakpoints.

  protected override async setBreakPointsRequest(
    response: DebugProtocol.SetBreakpointsResponse,
    args: DebugProtocol.SetBreakpointsArguments,
  ): Promise<void> {
    const file = args.source.path;
    const requested = args.breakpoints ?? [];
    const lines = requested.map((breakpoint) => breakpoint.line);
    const verified =
      file === undefined
        ? undefined
        : this.maps.covers(file)
          ? this.maps.verify(file, lines, this.hashOf(file))
          : await this.verifyInApp(file, lines);
    if (file === undefined || verified === undefined) {
      // A file trama knows nothing about (Dart code of the app): say
      // nothing, so the Dart session alone decides how it is drawn.
      if (file !== undefined) this.breakpointsByFile.delete(file);
      response.body = {
        breakpoints: requested.map((breakpoint) => {
          const answer = new Breakpoint(false, breakpoint.line) as DebugProtocol.Breakpoint;
          answer.id = this.nextBreakpoint++;
          return answer;
        }),
      };
      this.sendResponse(response);
      return;
    }
    const answered: TramaBreakpoint[] = verified.map((line, i) => ({
      id: this.nextBreakpoint++,
      file,
      ...line,
      condition: requested[i].condition,
      hitCondition: requested[i].hitCondition,
      logMessage: requested[i].logMessage,
    }));
    this.breakpointsByFile.set(file, answered);
    response.body = { breakpoints: answered.map((breakpoint) => this.dapBreakpoint(breakpoint)) };
    this.sendResponse(response);
    this.sendAgentBreakpoints();
  }

  /**
   * Verifies [lines] of a file no map of the workspace covers with the
   * maps the app read (`ext.trama.locationsAt`), or undefined when the app
   * has no step in it (Dart code of the app).
   */
  private async verifyInApp(
    file: string,
    lines: readonly number[],
  ): Promise<{ verified: boolean; line: number; locations: string[]; screens: string[] }[] | undefined> {
    const where = this.workspace.packageOf?.(file);
    if (where === undefined || !this.can('sourceMap')) return undefined;
    const answers = await Promise.all(
      lines.map(async (line) => {
        try {
          const found = (await command(this.agent, 'locationsAt', {
            file: where.file,
            line: `${line}`,
          })) as { screen: string; location: string }[] | null;
          return found ?? [];
        } catch {
          return [];
        }
      }),
    );
    if (answers.every((found) => found.length === 0)) return undefined;
    return answers.map((found, i) => ({
      verified: found.length > 0,
      line: lines[i],
      locations: found.map((item) => item.location),
      screens: [...new Set(found.map((item) => item.screen))],
    }));
  }

  protected override setFunctionBreakPointsRequest(
    response: DebugProtocol.SetFunctionBreakpointsResponse,
    args: DebugProtocol.SetFunctionBreakpointsArguments,
  ): void {
    // `shop.pay` stops at every step that runs that action; `node:checkout`
    // before the first step of any handler of the node `checkout`.
    this.functionBreakpoints = args.breakpoints.map((breakpoint) => {
      const id = this.nextBreakpoint++;
      const node = /^node:(.+)$/.exec(breakpoint.name)?.[1];
      return {
        id,
        json: {
          ...(node === undefined
            ? { kind: 'action', name: breakpoint.name }
            : { kind: 'node', node }),
          ...this.conditions(breakpoint),
        },
      };
    });
    response.body = {
      breakpoints: this.functionBreakpoints.map(({ id }) => ({ id, verified: true })),
    };
    this.sendResponse(response);
    this.sendAgentBreakpoints();
  }

  protected override setExceptionBreakPointsRequest(
    response: DebugProtocol.SetExceptionBreakpointsResponse,
    args: DebugProtocol.SetExceptionBreakpointsArguments,
  ): void {
    const filters = args.filters;
    this.failureBreakpoint =
      filters.includes('failures') || filters.includes('unhandled')
        ? {
            kind: 'failure',
            unhandledOnly: !filters.includes('failures'),
          }
        : undefined;
    this.sendResponse(response);
    this.sendAgentBreakpoints();
  }

  protected override dataBreakpointInfoRequest(
    response: DebugProtocol.DataBreakpointInfoResponse,
    args: DebugProtocol.DataBreakpointInfoArguments,
  ): void {
    const target =
      args.variablesReference === undefined ? undefined : this.references.get(args.variablesReference);
    const parent = target?.kind === 'agent' ? target.path : undefined;
    if (parent === 'state' || parent?.startsWith('state.')) {
      const path = [...parent.split('.').slice(1), args.name].join('.');
      response.body = {
        dataId: path,
        description: `state ${path} changes`,
        accessTypes: ['write'],
        canPersist: true,
      };
    } else {
      response.body = { dataId: null, description: 'only the state of the screen can be watched' };
    }
    this.sendResponse(response);
  }

  protected override setDataBreakpointsRequest(
    response: DebugProtocol.SetDataBreakpointsResponse,
    args: DebugProtocol.SetDataBreakpointsArguments,
  ): void {
    this.dataBreakpoints = args.breakpoints.map((breakpoint) => ({
      id: this.nextBreakpoint++,
      json: { kind: 'state', path: breakpoint.dataId, ...this.conditions(breakpoint) },
    }));
    response.body = {
      breakpoints: this.dataBreakpoints.map(({ id }) => ({
        id,
        verified: this.can('conditions'),
        ...(this.can('conditions') ? {} : { message: 'this app does not watch state changes' }),
      })),
    };
    this.sendResponse(response);
    this.sendAgentBreakpoints();
  }

  private conditions(breakpoint: {
    condition?: string;
    hitCondition?: string;
    logMessage?: string;
  }): Record<string, string> {
    if (!this.can('conditions')) return {};
    const out: Record<string, string> = {};
    if (breakpoint.condition) out.condition = breakpoint.condition;
    if (breakpoint.hitCondition) out.hitCondition = breakpoint.hitCondition;
    if (breakpoint.logMessage) out.logMessage = breakpoint.logMessage;
    return out;
  }

  private dapBreakpoint(breakpoint: TramaBreakpoint): DebugProtocol.Breakpoint {
    const answer = new Breakpoint(breakpoint.verified, breakpoint.line) as DebugProtocol.Breakpoint;
    answer.id = breakpoint.id;
    if (breakpoint.message !== undefined) answer.message = breakpoint.message;
    return answer;
  }

  /**
   * Sends every breakpoint to the agent, each line breakpoint as one
   * `action` breakpoint per step location (id `<dap id>@<location>`).
   */
  private sendAgentBreakpoints(): void {
    if (!this.can('breakpoints')) return;
    const list: Record<string, unknown>[] = [];
    for (const breakpoints of this.breakpointsByFile.values()) {
      for (const breakpoint of breakpoints) {
        if (!breakpoint.verified) continue;
        const screen = breakpoint.screens.length === 1 ? breakpoint.screens[0] : undefined;
        for (const location of breakpoint.locations) {
          list.push({
            id: `${breakpoint.id}@${location}`,
            kind: 'action',
            location,
            ...(screen === undefined ? {} : { screen }),
            ...this.conditions(breakpoint),
          });
        }
      }
    }
    for (const { id, json } of this.functionBreakpoints) list.push({ id: `${id}`, ...json });
    if (this.can('conditions')) {
      for (const { id, json } of this.dataBreakpoints) list.push({ id: `${id}`, ...json });
    }
    if (this.failureBreakpoint !== undefined && this.can('conditions')) {
      list.push({ id: 'failure', ...this.failureBreakpoint });
    }
    const previous = this.agentBreakpointsSent;
    this.agentBreakpointsSent = previous.then(async () => {
      try {
        await command(this.agent, 'setBreakpoints', { breakpoints: JSON.stringify(list) });
      } catch (error) {
        this.sendEvent(new OutputEvent(`trama: breakpoints not set: ${message(error)}\n`, 'stderr'));
      }
    });
  }

  /** The DAP id of the agent breakpoint [id] (`12@root.on.tap[0]` is 12). */
  private static dapId(id: string | null | undefined): number | undefined {
    const value = id === null || id === undefined ? NaN : Number.parseInt(id, 10);
    return Number.isNaN(value) ? undefined : value;
  }

  // Events of the agent.

  private onAgentEvent(event: AgentEvent): void {
    switch (event.kind) {
      case 'trama:paused':
        this.stopped(event.data as Pause);
        return;
      case 'trama:resumed':
        this.resumed((event.data as { pause?: number } | undefined)?.pause);
        return;
      case 'trama:breakpoint': {
        // A condition or expression that failed turned it off.
        const data = event.data as { id?: string; error?: string; enabled?: boolean };
        const id = TramaDebugSession.dapId(data.id);
        if (id !== undefined && (data.enabled === false || data.error)) {
          const breakpoint: DebugProtocol.Breakpoint = {
            id,
            verified: false,
            message: data.error ?? 'turned off by an error',
          };
          this.sendEvent(new BreakpointEvent('changed', breakpoint as never));
        }
        return;
      }
      case 'trama:log':
        this.logpoints(event.data as { entries?: readonly Record<string, unknown>[] });
        return;
    }
  }

  /** Shows the logpoint entries of a `trama:log` batch in the debug console. */
  private logpoints(data: { entries?: readonly Record<string, unknown>[] }): void {
    for (const entry of data.entries ?? []) {
      const seq = typeof entry.seq === 'number' ? entry.seq : 0;
      if (entry.kind !== 'log' || seq <= this.lastLog) continue;
      this.lastLog = seq;
      const output = new OutputEvent(`${entry.message ?? ''}\n`, 'console');
      const place = this.place(this.pause?.screen, `${entry.location ?? ''}`);
      if (place !== undefined) {
        (output as DebugProtocol.OutputEvent).body.source = place.source;
        (output as DebugProtocol.OutputEvent).body.line = place.line;
      }
      this.sendEvent(output);
    }
  }

  private stopped(pause: Pause): void {
    this.pause = pause;
    this.frames.clear();
    this.references.clear();
    const reason = switch_(pause.reason, {
      breakpoint: 'breakpoint',
      step: 'step',
      pause: 'pause',
      failure: 'exception',
      state: 'data breakpoint',
    });
    const event = new StoppedEvent(reason, tramaThread) as DebugProtocol.StoppedEvent;
    event.body.allThreadsStopped = true;
    event.body.description = `${pause.wholeApp ? 'whole app paused' : 'paused'} before ${
      pause.name ?? pause.location ?? 'a step'
    }`;
    const hit = TramaDebugSession.dapId(pause.breakpoint);
    if (hit !== undefined) event.body.hitBreakpointIds = [hit];
    if (pause.reason === 'failure') event.body.text = `${pause.error ?? 'failed'}`;
    this.sendEvent(event);
  }

  /**
   * The pause [pauseId] ended (any pause when undefined); a later pause
   * that already arrived stays.
   */
  private resumed(pauseId?: number): void {
    if (this.pause === undefined) return;
    if (pauseId !== undefined && this.pause.pause !== undefined && this.pause.pause !== pauseId) {
      return;
    }
    this.pause = undefined;
    this.frames.clear();
    this.references.clear();
    this.sendEvent(new ContinuedEvent(tramaThread, true));
  }

  // Threads, stack, scopes and variables.

  protected override threadsRequest(response: DebugProtocol.ThreadsResponse): void {
    const name = this.pause?.screen === undefined ? 'trama' : `trama (${this.pause.screen})`;
    response.body = { threads: [new Thread(tramaThread, name)] };
    this.sendResponse(response);
  }

  protected override async stackTraceRequest(
    response: DebugProtocol.StackTraceResponse,
    _args: DebugProtocol.StackTraceArguments,
  ): Promise<void> {
    const pause = this.pause;
    const frames: StackFrame[] = [];
    if (pause?.screen !== undefined) await this.readMap(pause.screen);
    if (pause !== undefined) {
      const stack = pause.stack ?? (pause.location === undefined ? [] : [pause.location]);
      stack.forEach((location, depth) => {
        const places = this.places(pause.screen, location);
        const name = depth === 0 ? pause.name ?? location : location;
        if (places.length === 0) {
          frames.push(this.frame({ location, top: depth === 0 }, name));
          return;
        }
        // The line that wrote the step, then the helpers that called it.
        places.forEach((place, i) => {
          const title = i === 0 ? name : `${name} (called from)`;
          frames.push(
            this.frame(
              { location, top: depth === 0 && i === 0 },
              place.label === undefined ? title : `${title} ${place.label}`,
              place,
            ),
          );
        });
      });
      if (frames.length === 0 && pause.reason === 'state') {
        frames.push(this.frame({ location: 'state', top: true }, 'state changed outside a step'));
      }
    }
    response.body = { stackFrames: frames, totalFrames: frames.length };
    this.sendResponse(response);
  }

  private frame(info: FrameInfo, name: string, place?: PlacedSource): StackFrame {
    const id = this.frames.size + 1;
    this.frames.set(id, info);
    const frame = new StackFrame(id, name, place?.source, place?.line ?? 0, place?.column ?? 0);
    if (place === undefined || place.source === undefined) {
      (frame as DebugProtocol.StackFrame).presentationHint = 'label';
    }
    return frame;
  }

  protected override scopesRequest(
    response: DebugProtocol.ScopesResponse,
    args: DebugProtocol.ScopesArguments,
  ): void {
    const pause = this.pause;
    const scopes: Scope[] = [];
    if (pause !== undefined && this.frames.get(args.frameId)?.top) {
      if (pause.args !== undefined && pause.args !== null) {
        scopes.push(new Scope('Arguments', this.reference({ kind: 'value', value: pause.args }), false));
      }
      if (pause.change !== undefined) {
        scopes.push(new Scope('Change', this.reference({ kind: 'value', value: pause.change }), false));
      }
      if (pause.location !== undefined) {
        scopes.push(new Scope('Locals', this.reference({ kind: 'agent', path: 'locals' }), false));
      }
      scopes.push(new Scope('State', this.reference({ kind: 'agent', path: 'state' }), false));
      scopes.push(new Scope('Env', this.reference({ kind: 'agent', path: 'env' }), true));
      scopes.push(new Scope('Params', this.reference({ kind: 'agent', path: 'params' }), true));
    }
    response.body = { scopes };
    this.sendResponse(response);
  }

  protected override async variablesRequest(
    response: DebugProtocol.VariablesResponse,
    args: DebugProtocol.VariablesArguments,
  ): Promise<void> {
    const target = this.references.get(args.variablesReference);
    try {
      if (target === undefined) {
        response.body = { variables: [] };
      } else if (target.kind === 'value') {
        response.body = { variables: this.valueVariables(target.value) };
      } else {
        const data = (await this.ask(
          'variables',
          {
            ...this.frameParam(),
            path: target.path,
            offset: `${args.start ?? 0}`,
            count: `${args.count ?? 100}`,
          },
          `variablesJson(${dartLiteral(target.path)})`,
        )) as {
          variables?: readonly { name: string; path: string; value: unknown; expandable?: boolean }[];
        };
        response.body = {
          variables: (data.variables ?? []).map((variable) => ({
            name: variable.name,
            // A map or list comes as its summary (`Map(2)`), not a value.
            value:
              variable.expandable && typeof variable.value === 'string'
                ? variable.value
                : shown(variable.value),
            evaluateName: expressionOf(variable.path),
            variablesReference: variable.expandable
              ? this.reference({ kind: 'agent', path: variable.path })
              : 0,
          })),
        };
      }
      this.sendResponse(response);
    } catch (error) {
      this.sendErrorResponse(response, 3, message(error));
    }
  }

  /** The children of a value the adapter already has (args, a whole-app pause). */
  private valueVariables(value: unknown): DebugProtocol.Variable[] {
    const entries: [string, unknown][] = Array.isArray(value)
      ? value.map((item, i) => [`${i}`, item])
      : isObject(value)
        ? Object.entries(value)
        : [];
    return entries.map(([name, item]) => ({
      name,
      value: shown(item),
      variablesReference:
        Array.isArray(item) || isObject(item) ? this.reference({ kind: 'value', value: item }) : 0,
    }));
  }

  private reference(target: Reference): number {
    const id = this.nextReference++;
    this.references.set(id, target);
    return id;
  }

  /**
   * Calls [method] of the agent; while the whole app is stopped (its
   * service extensions wait), the static [wholeApp] of the agent instead.
   */
  private async ask(
    method: string,
    params: Record<string, string>,
    wholeApp: string,
  ): Promise<unknown> {
    if (!this.pause?.wholeApp) return command(this.agent, method, params);
    const reply: AgentReply = await this.agent.wholeAppJson(wholeApp);
    if (!reply.ok) throw new Error(reply.error ?? `${method} failed`);
    return reply.data;
  }

  private frameParam(): Record<string, string> {
    const frame = this.pause?.frame;
    return frame === undefined ? {} : { frame: `${frame}` };
  }

  protected override async setVariableRequest(
    response: DebugProtocol.SetVariableResponse,
    args: DebugProtocol.SetVariableArguments,
  ): Promise<void> {
    const target = this.references.get(args.variablesReference);
    const parent = target?.kind === 'agent' ? target.path : undefined;
    if (parent === undefined || (parent !== 'state' && !parent.startsWith('state.'))) {
      this.sendErrorResponse(response, 4, 'only the state of the screen can be written');
      return;
    }
    const path = `${parent.substring('state'.length).replace(/^\./, '')}${
      parent === 'state' ? '' : '.'
    }${args.name}`;
    let value: unknown;
    try {
      value = JSON.parse(args.value);
    } catch {
      value = args.value;
    }
    try {
      const session = this.pause?.session;
      if (session === undefined) throw new Error('no paused screen to write to');
      if (this.pause?.wholeApp) throw new Error('the whole app is stopped; continue to write the state');
      const data = (await command(this.agent, 'write', {
        session: `${session}`,
        path,
        value: JSON.stringify(value),
      })) as { state?: unknown };
      response.body = { value: shown(at(data.state, path)) };
      this.sendResponse(response);
    } catch (error) {
      this.sendErrorResponse(response, 5, message(error));
    }
  }

  protected override async evaluateRequest(
    response: DebugProtocol.EvaluateResponse,
    args: DebugProtocol.EvaluateArguments,
  ): Promise<void> {
    try {
      const data = (await this.ask(
        'eval',
        {
          expression: args.expression,
          ...this.frameParam(),
          ...(this.pause === undefined || this.pause.session === undefined
            ? {}
            : { session: `${this.pause.session}` }),
        },
        `evalJson(${dartLiteral(args.expression)})`,
      )) as { value?: unknown };
      const value = data.value;
      response.body = {
        result: shown(value),
        variablesReference:
          Array.isArray(value) || isObject(value) ? this.reference({ kind: 'value', value }) : 0,
      };
      this.sendResponse(response);
    } catch (error) {
      this.sendErrorResponse(response, 6, message(error));
    }
  }

  // Execution.

  protected override continueRequest(
    response: DebugProtocol.ContinueResponse,
    _args: DebugProtocol.ContinueArguments,
  ): Promise<void> {
    response.body = { allThreadsContinued: true };
    return this.resume(response, 'continue');
  }

  protected override nextRequest(response: DebugProtocol.NextResponse): Promise<void> {
    return this.resume(response, 'next');
  }

  protected override stepInRequest(response: DebugProtocol.StepInResponse): Promise<void> {
    return this.resume(response, 'in');
  }

  protected override stepOutRequest(response: DebugProtocol.StepOutResponse): Promise<void> {
    return this.resume(response, 'out');
  }

  private async resume(response: DebugProtocol.Response, mode: string): Promise<void> {
    const pause = this.pause;
    try {
      if (pause?.wholeApp) {
        await this.agent.resumeWholeApp(mode);
      } else {
        await command(this.agent, 'resume', { mode });
      }
      this.sendResponse(response);
      // The next pause (after `next`) may arrive before this answer.
      if (this.pause === pause) this.resumed(pause?.pause);
    } catch (error) {
      this.sendErrorResponse(response, 7, message(error));
    }
  }

  protected override async pauseRequest(response: DebugProtocol.PauseResponse): Promise<void> {
    try {
      await command(this.agent, 'pauseAll');
      this.sendResponse(response);
    } catch (error) {
      this.sendErrorResponse(response, 8, message(error));
    }
  }

  protected override disconnectRequest(
    response: DebugProtocol.DisconnectResponse,
    _args: DebugProtocol.DisconnectArguments,
  ): void {
    this.stopListening?.();
    this.stopListening = undefined;
    // Leave the app running: no breakpoints, no pause.
    if (this.can('breakpoints')) {
      void this.agent.call('setBreakpoints', { breakpoints: '[]' });
      if (this.pause !== undefined && !this.pause.wholeApp) {
        void this.agent.call('resume', { mode: 'continue' });
      }
    }
    this.sendResponse(response);
  }

  // Source places.

  /**
   * Asks the app for the map of [screen] once, when the workspace has
   * none: a screen of another team still shows its lines, as text when its
   * package is not here.
   */
  private async readMap(screen: string): Promise<void> {
    if (this.maps.mapOf(screen) !== undefined || this.asked.has(screen) || !this.can('sourceMap')) {
      return;
    }
    this.asked.add(screen);
    try {
      const data = await command(this.agent, 'sourceMap', { screen });
      if (data === null || data === undefined) return;
      const map = parseSourceMap(JSON.stringify(data));
      const root = this.workspace.packageRoot?.(map.package);
      if (root === undefined) {
        this.elsewhere.set(screen, map);
      } else {
        this.maps.add(map, root);
      }
    } catch {
      // No map: the frames show the locations.
    }
  }

  /** The places of the step [location] of [screen], innermost first, as sources. */
  private places(screen: string | undefined, location: string): PlacedSource[] {
    if (screen === undefined) return [];
    const remote = this.elsewhere.get(screen);
    if (remote !== undefined) {
      return (remote.locations[location] ?? []).map((place) => ({
        line: place.line,
        column: place.column,
        label: `(${remote.package} ${place.file}:${place.line})`,
      }));
    }
    const map = this.maps.mapOf(screen);
    if (map === undefined) return [];
    return (map.locations[location] ?? []).map((place) => this.placed(screen, place));
  }

  private place(screen: string | undefined, location: string): PlacedSource | undefined {
    return this.places(screen, location)[0];
  }

  private placed(screen: string, place: SourcePlace): PlacedSource {
    const map = this.maps.mapOf(screen)!;
    const file = this.maps.absolutePath(screen, place);
    const hash = file === undefined ? undefined : this.hashOf(file);
    if (file === undefined || hash === undefined) {
      // Not on disk: text only.
      return {
        line: place.line,
        column: place.column,
        label: `(${map.package} ${place.file}:${place.line})`,
      };
    }
    const known = map.sourceHash[place.file];
    if (known !== undefined && known !== hash && !this.warnedStale.has(file)) {
      this.warnedStale.add(file);
      this.sendEvent(
        new OutputEvent(
          `trama: the source map of ${screen} is out of date for ${place.file}; run the export\n`,
          'stderr',
        ),
      );
    }
    return {
      source: new Source(place.file.split('/').pop() ?? place.file, file),
      line: place.line,
      column: place.column,
    };
  }
}

interface PlacedSource {
  readonly source?: Source;
  /** Where it is, as text, when there is no source to open. */
  readonly label?: string;
  readonly line: number;
  readonly column: number;
}

function switch_(value: string | undefined, cases: Record<string, string>): string {
  return (value !== undefined && cases[value]) || 'pause';
}

function shown(value: unknown): string {
  if (typeof value === 'string') return JSON.stringify(value);
  if (Array.isArray(value)) return `List(${value.length})`;
  if (isObject(value)) return `Map(${Object.keys(value).length})`;
  return `${value}`;
}

/** The expression that reads the variable at [path]: state keys and locals by name. */
function expressionOf(path: string): string {
  const segments = path.split('.');
  const named = segments[0] === 'state' || segments[0] === 'locals' ? segments.slice(1) : segments;
  return named
    .map((segment, i) => (/^\d+$/.test(segment) ? `[${segment}]` : i === 0 ? segment : `.${segment}`))
    .join('');
}

function at(value: unknown, path: string): unknown {
  let current = value;
  for (const segment of path.split('.')) {
    if (Array.isArray(current)) current = current[Number(segment)];
    else if (isObject(current)) current = current[segment];
    else return undefined;
  }
  return current;
}

function isObject(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function message(error: unknown): string {
  return error instanceof Error ? error.message : `${error}`;
}
