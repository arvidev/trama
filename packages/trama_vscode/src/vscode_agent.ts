// The [Agent] of VS Code: commands go through the `callService` custom
// request of the parent Dart session, and events arrive as its
// `dart.toolEvent` custom events (the agent posts them on the `ToolEvent`
// stream; the Dart adapter does not forward the `Extension` stream).

import * as vscode from 'vscode';

import { Agent, AgentEvent, AgentReply, dartString } from './agent';

export class DartSessionAgent implements Agent {
  constructor(
    private readonly parent: vscode.DebugSession,
    private readonly isolateId: string,
  ) {}

  async call(method: string, params: Readonly<Record<string, string>> = {}): Promise<AgentReply> {
    const reply: unknown = await this.parent.customRequest('callService', {
      method: `ext.trama.${method}`,
      params: { isolateId: this.isolateId, ...params },
    });
    if (typeof reply !== 'object' || reply === null || !('ok' in reply)) {
      return { ok: false, error: `unexpected answer to ext.trama.${method}` };
    }
    return reply as AgentReply;
  }

  async resumeWholeApp(mode: string): Promise<void> {
    // The isolate is stopped in `_tramaBreak` of the agent: leave the
    // command in `TramaDevToolsAgent.command` and resume the isolate (a
    // Dart step over would go into the interpreter).
    const { threadId, frameId } = await this.breakFrame();
    if (mode !== 'continue') {
      await this.parent.customRequest('evaluate', {
        expression: `TramaDevToolsAgent.command = '${mode}'`,
        frameId,
        context: 'repl',
      });
    }
    await this.parent.customRequest('continue', { threadId });
  }

  async wholeAppJson(call: string): Promise<AgentReply> {
    const { frameId } = await this.breakFrame();
    // `clipboard` gives the whole string, not a shortened one.
    const { result } = (await this.parent.customRequest('evaluate', {
      expression: `TramaDevToolsAgent.${call}`,
      frameId,
      context: 'clipboard',
    })) as { result: string };
    const text = result.startsWith('"') || result.startsWith("'") ? dartString(result) : result;
    return JSON.parse(text) as AgentReply;
  }

  /** The Dart thread stopped in `_tramaBreak` and that frame. */
  private async breakFrame(): Promise<{ threadId: number; frameId: number }> {
    const { threads } = (await this.parent.customRequest('threads')) as {
      threads: { id: number }[];
    };
    for (const thread of threads) {
      const { stackFrames } = (await this.parent.customRequest('stackTrace', {
        threadId: thread.id,
        levels: 8,
      })) as { stackFrames: { id: number; name: string }[] };
      const frame = stackFrames.find((candidate) => candidate.name.includes('_tramaBreak'));
      if (frame !== undefined) return { threadId: thread.id, frameId: frame.id };
    }
    throw new Error('the app is not stopped in a trama breakpoint');
  }

  onEvent(listener: (event: AgentEvent) => void): () => void {
    const subscription = vscode.debug.onDidReceiveDebugSessionCustomEvent((event) => {
      if (event.session.id !== this.parent.id || event.event !== 'dart.toolEvent') return;
      const body = event.body as { kind?: unknown; data?: unknown } | undefined;
      if (typeof body?.kind === 'string' && body.kind.startsWith('trama:')) {
        listener({ kind: body.kind, data: body.data });
      }
    });
    return () => subscription.dispose();
  }
}

