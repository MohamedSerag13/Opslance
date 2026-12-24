import { fetchWsTicket } from '../api/client';

export type TerminalState = 'connecting' | 'open' | 'reconnecting' | 'closed';

interface Options {
  sessionId: string;
  tab: number;
  size: () => { cols: number; rows: number };
  onOutput: (data: string | Uint8Array) => void;
  onState: (state: TerminalState) => void;
}

const MAX_RETRIES = 8;
const STABLE_MS = 5000;

/**
 * Terminal WebSocket, protocol in docs/v3/API.md. Tickets work once, so every
 * connection attempt fetches its own. Gives up after MAX_RETRIES; `retry` starts again.
 */
export function openTerminal({ sessionId, tab, size, onOutput, onState }: Options) {
  let ws: WebSocket | null = null;
  let timer: number | undefined;
  let failures = 0;
  let disposed = false;

  const sendFrame = (frame: object) => {
    if (ws?.readyState === WebSocket.OPEN) ws.send(JSON.stringify(frame));
  };
  const sendSize = () => sendFrame({ t: 'r', ...size() });

  const scheduleRetry = () => {
    if (disposed) return;
    if (failures >= MAX_RETRIES) return onState('closed');
    onState('reconnecting');
    timer = window.setTimeout(connect, Math.min(1000 * 2 ** failures, 15000));
    failures += 1;
  };

  async function connect() {
    let ticket: string;
    try {
      ticket = await fetchWsTicket('terminal', sessionId);
    } catch {
      return scheduleRetry();
    }
    if (disposed) return;
    const scheme = window.location.protocol === 'https:' ? 'wss' : 'ws';
    const socket = new WebSocket(
      `${scheme}://${window.location.host}/api/ws/terminal/${sessionId}?ticket=${encodeURIComponent(ticket)}&tab=${tab}`);
    ws = socket;
    socket.binaryType = 'arraybuffer';
    let stable: number | undefined;
    socket.onopen = () => {
      onState('open');
      sendSize();
      // a server that accepts and then hangs up must still run into the backoff
      stable = window.setTimeout(() => { failures = 0; }, STABLE_MS);
    };
    socket.onmessage = (e: MessageEvent<string | ArrayBuffer>) =>
      onOutput(typeof e.data === 'string' ? e.data : new Uint8Array(e.data));
    socket.onclose = () => {
      window.clearTimeout(stable);
      scheduleRetry();
    };
  }

  onState('connecting');
  void connect();

  return {
    input: (d: string) => sendFrame({ t: 'i', d }),
    sendSize,
    retry: () => {
      window.clearTimeout(timer);
      failures = 0;
      onState('connecting');
      void connect();
    },
    dispose: () => {
      disposed = true;
      window.clearTimeout(timer);
      if (ws) ws.onclose = ws.onmessage = ws.onopen = null;
      ws?.close();
    },
  };
}
