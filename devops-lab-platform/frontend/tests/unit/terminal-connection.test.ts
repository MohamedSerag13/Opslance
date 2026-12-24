import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

vi.mock('@/api/client', () => ({ fetchWsTicket: vi.fn() }));
import { fetchWsTicket } from '@/api/client';
import { openTerminal, type TerminalState } from '@/lib/terminalConnection';
const ticket = vi.mocked(fetchWsTicket);

class FakeSocket {
  static OPEN = 1;
  static all: FakeSocket[] = [];
  readyState = 0;
  sent: unknown[] = [];
  onopen: (() => void) | null = null;
  onclose: (() => void) | null = null;
  onmessage: ((e: { data: unknown }) => void) | null = null;
  constructor(public url: string) { FakeSocket.all.push(this); }
  send(frame: string) { this.sent.push(JSON.parse(frame)); }
  accept() { this.readyState = 1; this.onopen?.(); }
  close() { this.readyState = 3; this.onclose?.(); }
}
const last = () => FakeSocket.all[FakeSocket.all.length - 1];
const flush = (ms = 0) => vi.advanceTimersByTimeAsync(ms);

let states: TerminalState[];
let output: unknown[];
let size: { cols: number; rows: number };
const start = () => openTerminal({ sessionId: 's1', tab: 2, size: () => size, onOutput: (d) => output.push(d), onState: (s) => states.push(s) });

beforeEach(() => {
  vi.useFakeTimers();
  vi.stubGlobal('WebSocket', FakeSocket);
  FakeSocket.all = [];
  states = [];
  output = [];
  size = { cols: 120, rows: 40 };
  let n = 0;
  ticket.mockReset().mockImplementation(async () => `t${++n}`);
});
afterEach(() => { vi.useRealTimers(); vi.unstubAllGlobals(); });

describe('terminal protocol', () => {
  it('sends the size on open and on resize, and input as JSON', async () => {
    const c = start();
    await flush();
    expect(last().url).toContain('/api/ws/terminal/s1?ticket=t1&tab=2');
    last().accept();
    c.input(':wq\r');
    size = { cols: 90, rows: 30 };
    c.sendSize();
    expect(last().sent).toEqual([{ t: 'r', cols: 120, rows: 40 }, { t: 'i', d: ':wq\r' }, { t: 'r', cols: 90, rows: 30 }]);
    last().onmessage?.({ data: '\u001b[2J' });
    expect(output).toEqual(['\u001b[2J']);
  });

  it('reconnects with a new ticket and a growing delay, and writes nothing into the terminal', async () => {
    start();
    await flush();
    last().accept();
    last().close();
    expect(states).toEqual(['connecting', 'open', 'reconnecting']);
    await flush(1000);
    expect(last().url).toContain('ticket=t2');
    last().accept();
    last().close(); // dropped before it was stable: the delay keeps growing
    await flush(1000);
    expect(FakeSocket.all).toHaveLength(2);
    await flush(1000);
    expect(FakeSocket.all).toHaveLength(3);
    expect(output).toEqual([]);
  });

  it('gives up after repeated failures until asked to retry', async () => {
    ticket.mockRejectedValue(new Error('offline'));
    const c = start();
    await flush(200_000);
    expect(states[states.length - 1]).toBe('closed');
    expect(ticket).toHaveBeenCalledTimes(9);
    ticket.mockResolvedValue('fresh');
    c.retry();
    await flush();
    last().accept();
    expect(states[states.length - 1]).toBe('open');
  });

  it('does not reconnect after dispose', async () => {
    const c = start();
    await flush();
    last().accept();
    c.dispose();
    await flush(60_000);
    expect(FakeSocket.all).toHaveLength(1);
  });
});
