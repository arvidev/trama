// A fake trama agent for the tests: programmed answers by command, the
// calls it got, and events the test pushes.

import { Agent, AgentEvent, AgentReply } from '../src/agent';

export class FakeAgent implements Agent {
  /** The answer of each command, by method; `hello` answers protocol 1 by default. */
  readonly replies = new Map<string, AgentReply>([
    ['hello', { ok: true, data: { protocol: 1, trama: '0.1.0', capabilities: [] } }],
    ['paused', { ok: true, data: null }],
  ]);

  /** Answers `hello` with [capabilities]. */
  withCapabilities(...capabilities: string[]): this {
    this.replies.set('hello', { ok: true, data: { protocol: 1, trama: '0.1.0', capabilities } });
    return this;
  }

  /** The params of the calls to [method], in order. */
  paramsOf(method: string): Readonly<Record<string, string>>[] {
    return this.calls.filter((call) => call.method === method).map((call) => call.params);
  }

  /** The commands received, in order. */
  readonly calls: { method: string; params: Readonly<Record<string, string>> }[] = [];

  private readonly listeners = new Set<(event: AgentEvent) => void>();

  /** Runs before each answer, as the app doing something meanwhile. */
  beforeReply?: (method: string) => void;

  async call(method: string, params: Readonly<Record<string, string>> = {}): Promise<AgentReply> {
    this.calls.push({ method, params });
    this.beforeReply?.(method);
    return this.replies.get(method) ?? { ok: false, error: `unknown command ${method}` };
  }

  /** The modes of the whole-app resumes asked, in order. */
  readonly wholeAppResumes: string[] = [];

  async resumeWholeApp(mode: string): Promise<void> {
    this.wholeAppResumes.push(mode);
  }

  /** The statics called while the whole app was stopped, in order. */
  readonly wholeAppCalls: string[] = [];

  /** The answer of the whole-app statics, by call. */
  readonly wholeAppReplies = new Map<string, AgentReply>();

  async wholeAppJson(call: string): Promise<AgentReply> {
    this.wholeAppCalls.push(call);
    return this.wholeAppReplies.get(call) ?? { ok: false, error: `no answer for ${call}` };
  }

  onEvent(listener: (event: AgentEvent) => void): () => void {
    this.listeners.add(listener);
    return () => this.listeners.delete(listener);
  }

  /** How many listeners are on. */
  get listening(): number {
    return this.listeners.size;
  }

  /** Sends [event] to the listeners, as the app posting on `ToolEvent`. */
  emit(event: AgentEvent): void {
    for (const listener of this.listeners) listener(event);
  }
}
