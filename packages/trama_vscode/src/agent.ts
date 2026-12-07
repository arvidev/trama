// The link between the `trama` debug adapter and the trama agent of the
// app (`ext.trama.*` service extensions, protocol 1, described in
// `packages/trama_flutter/doc/devtools_protocol.md`). The adapter only sees
// this interface: in VS Code it goes through the parent Dart session
// (`vscode_agent.ts`); in tests, a fake or a real app answers.

/** The answer of a command of the agent: `{ok: true, data}` or `{ok: false, error}`. */
export interface AgentReply {
  readonly ok: boolean;
  readonly data?: unknown;
  readonly error?: string;
}

/** An event of the agent (`trama:paused`, `trama:resumed`, `trama:log`...). */
export interface AgentEvent {
  readonly kind: string;
  readonly data: unknown;
}

/** What `ext.trama.hello` answers. */
export interface AgentHello {
  readonly protocol: number;
  readonly trama?: string;
  readonly capabilities: readonly string[];
}

/** The trama agent of one isolate of the app. */
export interface Agent {
  /**
   * Calls `ext.trama.<method>`. Every param reaches the app as text, so
   * lists and maps go JSON-encoded (the VM service passes strings).
   */
  call(method: string, params?: Readonly<Record<string, string>>): Promise<AgentReply>;

  /** Listens to the events of the agent; returns a function that stops. */
  onEvent(listener: (event: AgentEvent) => void): () => void;

  /**
   * Ends a pause of the whole app (a `wholeApp` breakpoint): while the
   * isolate is stopped in the Dart debugger the service extensions wait,
   * so the command goes through the parent Dart session ([mode] is
   * `continue`, `next`, `in` or `out`).
   */
  resumeWholeApp(mode: string): Promise<void>;

  /**
   * While the whole app is stopped, calls a static of `TramaDevToolsAgent`
   * that answers JSON text (`evalJson('total')`, `variablesJson('state')`)
   * by evaluating it in the stopped `_tramaBreak` frame, and decodes it.
   */
  wholeAppJson(call: string): Promise<AgentReply>;
}

/** The protocol this extension speaks. */
export const agentProtocol = 1;

/** Says hello and reads the protocol and capabilities of the agent. */
export async function hello(agent: Agent): Promise<AgentHello> {
  const reply = await agent.call('hello');
  if (!reply.ok) throw new Error(`the trama agent refused hello: ${reply.error ?? 'no reason'}`);
  const data = (reply.data ?? {}) as Partial<AgentHello>;
  return {
    protocol: typeof data.protocol === 'number' ? data.protocol : 0,
    trama: typeof data.trama === 'string' ? data.trama : undefined,
    capabilities: Array.isArray(data.capabilities)
      ? data.capabilities.filter((item): item is string => typeof item === 'string')
      : [],
  };
}

/** Calls [method] and gives its `data`, or throws with the error of the agent. */
export async function command(
  agent: Agent,
  method: string,
  params?: Readonly<Record<string, string>>,
): Promise<unknown> {
  const reply = await agent.call(method, params);
  if (!reply.ok) throw new Error(reply.error ?? `ext.trama.${method} failed`);
  return reply.data;
}

/** The text of a Dart string literal as the Dart debug adapter shows it. */
export function dartString(literal: string): string {
  const quote = literal[0];
  const body = literal.slice(1, literal.endsWith(quote) ? -1 : undefined);
  return body.replace(/\\(u\{[0-9a-fA-F]+\}|u[0-9a-fA-F]{4}|.)/g, (_, escape: string) => {
    switch (escape[0]) {
      case 'n':
        return '\n';
      case 't':
        return '\t';
      case 'r':
        return '\r';
      case 'u':
        return String.fromCodePoint(Number.parseInt(escape.replace(/[u{}]/g, ''), 16));
      default:
        return escape;
    }
  });
}

/** [text] as a Dart string literal, for an expression evaluated in the app. */
export function dartLiteral(text: string): string {
  return JSON.stringify(text).replace(/\$/g, '\\$');
}
