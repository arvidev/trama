// Drives a debug adapter as VS Code does, over DAP messages.

import type { DebugProtocol } from '@vscode/debugprotocol';
import type * as vscode from 'vscode';

/** The DAP side of an inline debug adapter. */
type Adapter = Pick<vscode.DebugAdapter, 'handleMessage' | 'onDidSendMessage'>;

export class DapClient {
  private seq = 1;
  readonly events: DebugProtocol.Event[] = [];
  private readonly waiting = new Map<number, (response: DebugProtocol.Response) => void>();
  private readonly eventWaiters: { name: string; resolve: (event: DebugProtocol.Event) => void }[] =
    [];

  /**
   * Takes the one message listener of [adapter] (`@vscode/debugadapter`
   * keeps a single listener: a second one would replace this).
   */
  constructor(readonly adapter: Adapter) {
    adapter.onDidSendMessage((message) => {
      const sent = message as DebugProtocol.ProtocolMessage;
      if (process.env.TRAMA_E2E_TRACE === '1') {
        const named = sent as { event?: string; command?: string; success?: boolean; body?: unknown };
        if (named.event !== 'output') {
          console.error(`dap ${sent.type} ${named.event ?? named.command} ${named.success ?? ''} ${JSON.stringify(named.body ?? {}).slice(0, 160)}`);
        }
      }
      if (sent.type === 'event') {
        const event = sent as DebugProtocol.Event;
        this.events.push(event);
        for (const waiter of [...this.eventWaiters]) {
          if (waiter.name !== event.event) continue;
          this.eventWaiters.splice(this.eventWaiters.indexOf(waiter), 1);
          waiter.resolve(event);
        }
      }
      if (sent.type === 'response') {
        const response = sent as DebugProtocol.Response;
        this.waiting.get(response.request_seq)?.(response);
      }
    });
  }

  /** Sends [command] and waits for its response. */
  request<T = unknown>(command: string, args?: unknown): Promise<Omit<DebugProtocol.Response, 'body'> & { body: T }> {
    const seq = this.seq++;
    return new Promise((resolve) => {
      this.waiting.set(seq, resolve as (response: DebugProtocol.Response) => void);
      const request: DebugProtocol.Request = { seq, type: 'request', command, arguments: args };
      this.adapter.handleMessage(request);
    });
  }

  /** The next event named [name] (from now on). */
  nextEvent<T = unknown>(name: string): Promise<Omit<DebugProtocol.Event, 'body'> & { body: T }> {
    return new Promise((resolve) =>
      this.eventWaiters.push({ name, resolve: resolve as (event: DebugProtocol.Event) => void }),
    );
  }

  /** The events named [name] received so far. */
  named<T = unknown>(name: string): (Omit<DebugProtocol.Event, 'body'> & { body: T })[] {
    return this.events.filter((event) => event.event === name) as (Omit<
      DebugProtocol.Event,
      'body'
    > & { body: T })[];
  }
}
