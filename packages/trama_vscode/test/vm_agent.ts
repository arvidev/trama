// An [Agent] straight over the VM service of a running app (JSON-RPC on its
// WebSocket), for the end-to-end test: the same `ext.trama.*` commands and
// `ToolEvent` events the parent Dart session carries in VS Code.

import { Agent, AgentEvent, AgentReply } from '../src/agent';

interface RpcReply {
  id?: string;
  result?: Record<string, unknown>;
  error?: { message: string; data?: unknown };
  method?: string;
  params?: { streamId: string; event: Record<string, unknown> };
}

export class VmServiceAgent implements Agent {
  private nextId = 1;
  private readonly waiting = new Map<string, (reply: RpcReply) => void>();
  private readonly listeners = new Set<(event: AgentEvent) => void>();
  private readonly streamListeners = new Set<(streamId: string, event: Record<string, unknown>) => void>();
  isolateId = '';

  private constructor(private readonly socket: WebSocket) {
    socket.addEventListener('message', (message) => {
      const reply = JSON.parse(`${message.data}`) as RpcReply;
      if (reply.id !== undefined) {
        this.waiting.get(reply.id)?.(reply);
        this.waiting.delete(reply.id);
        return;
      }
      if (reply.method === 'streamNotify' && reply.params !== undefined) {
        const { streamId, event } = reply.params;
        for (const listener of this.streamListeners) listener(streamId, event);
        if (streamId === 'ToolEvent' && typeof event.extensionKind === 'string') {
          for (const listener of this.listeners) {
            listener({ kind: event.extensionKind, data: event.extensionData });
          }
        }
      }
    });
  }

  /** Connects to the VM service at [uri] (`http://127.0.0.1:port/token/`). */
  static async connect(uri: string): Promise<VmServiceAgent> {
    const ws = `${uri.replace(/^http/, 'ws').replace(/\/?$/, '/')}ws`;
    const socket = new WebSocket(ws);
    await new Promise<void>((resolve, reject) => {
      socket.addEventListener('open', () => resolve(), { once: true });
      socket.addEventListener('error', () => reject(new Error(`cannot connect to ${ws}`)), {
        once: true,
      });
    });
    return new VmServiceAgent(socket);
  }

  /** Calls the VM service [method]. */
  rpc(method: string, params: Record<string, unknown> = {}): Promise<Record<string, unknown>> {
    const id = `${this.nextId++}`;
    return new Promise((resolve, reject) => {
      this.waiting.set(id, (reply) =>
        reply.error === undefined
          ? resolve(reply.result ?? {})
          : reject(new Error(`${method}: ${reply.error.message} ${JSON.stringify(reply.error.data ?? '')}`)),
      );
      this.socket.send(JSON.stringify({ jsonrpc: '2.0', id, method, params }));
    });
  }

  /**
   * Resumes the isolates paused at start and waits for the one that
   * registers `ext.trama.hello`.
   */
  async attach(timeoutMs = 60000): Promise<void> {
    const registered = new Promise<string>((resolve) => {
      this.streamListeners.add((streamId, event) => {
        if (streamId === 'Isolate' && event.extensionRPC === 'ext.trama.hello') {
          resolve((event.isolate as { id: string }).id);
        }
      });
    });
    await this.rpc('streamListen', { streamId: 'Isolate' });
    await this.rpc('streamListen', { streamId: 'ToolEvent' });
    const vm = await this.rpc('getVM');
    for (const isolate of vm.isolates as { id: string }[]) {
      const details = await this.rpc('getIsolate', { isolateId: isolate.id });
      if ((details.extensionRPCs as string[] | undefined)?.includes('ext.trama.hello')) {
        this.isolateId = isolate.id;
      }
      if ((details.pauseEvent as { kind?: string } | undefined)?.kind === 'PauseStart') {
        await this.rpc('resume', { isolateId: isolate.id });
      }
    }
    if (this.isolateId === '') {
      this.isolateId = await Promise.race([
        registered,
        new Promise<string>((_, reject) =>
          setTimeout(() => reject(new Error('the app never registered ext.trama.hello')), timeoutMs),
        ),
      ]);
    }
  }

  async call(method: string, params: Readonly<Record<string, string>> = {}): Promise<AgentReply> {
    const result = await this.rpc(`ext.trama.${method}`, { isolateId: this.isolateId, ...params });
    return result as unknown as AgentReply;
  }

  onEvent(listener: (event: AgentEvent) => void): () => void {
    this.listeners.add(listener);
    return () => this.listeners.delete(listener);
  }

  async resumeWholeApp(): Promise<void> {
    throw new Error('not used by the end-to-end test');
  }

  async wholeAppJson(): Promise<AgentReply> {
    throw new Error('not used by the end-to-end test');
  }

  close(): void {
    this.socket.close();
  }
}
