import React, { useCallback, useRef, useState } from 'react';
import { Loader2, Plug, Plus, Unplug } from 'lucide-react';
import type { TerminalState } from '../../lib/terminalConnection';
import Terminal from '../Terminal';

const MAX_TABS = 4;
const STATE = {
  connecting: { Icon: Loader2, text: 'Connecting', color: 'text-muted' },
  open: { Icon: Plug, text: 'Connected', color: 'text-success' },
  reconnecting: { Icon: Loader2, text: 'Connection lost, reconnecting', color: 'text-warn' },
  closed: { Icon: Unplug, text: 'Disconnected', color: 'text-danger' },
} as const;

/** Up to four terminals. Tabs stay mounted, so their screens and connections survive switching. */
export default function TerminalTabs({ sessionId }: { sessionId: string }) {
  const storageKey = `ops-term-tabs:${sessionId}`;
  const [count, setCount] = useState(() => {
    try {
      return Math.min(MAX_TABS, Math.max(1, Number(sessionStorage.getItem(storageKey)) || 1));
    } catch {
      return 1; // storage blocked
    }
  });
  const [active, setActive] = useState(1);
  const [states, setStates] = useState<Record<number, TerminalState>>({});
  const retries = useRef<Record<number, () => void>>({});
  const tabs = Array.from({ length: count }, (_, i) => i + 1);
  const state = states[active] ?? 'connecting';
  const { Icon, text, color } = STATE[state];

  const onState = useCallback((tab: number, s: TerminalState) => setStates((all) => ({ ...all, [tab]: s })), []);
  const onReady = useCallback((tab: number, retry: () => void) => { retries.current[tab] = retry; }, []);

  const add = () => {
    setCount(count + 1);
    setActive(count + 1);
    try { sessionStorage.setItem(storageKey, String(count + 1)); } catch { /* storage blocked */ }
  };

  const onKeyDown = (e: React.KeyboardEvent) => {
    const step = { ArrowLeft: -1, ArrowRight: 1 }[e.key];
    if (!step) return;
    const next = ((active - 1 + step + count) % count) + 1;
    setActive(next);
    document.getElementById(`term-tab-${next}`)?.focus();
  };

  return (
    <section aria-label="Terminal" className="flex h-full flex-col bg-bg">
      <div className="flex h-10 shrink-0 items-stretch gap-1 border-b border-border bg-surface px-2">
        <div role="tablist" aria-label="Terminals" onKeyDown={onKeyDown} className="flex">
          {tabs.map((tab) => (
            <button
              key={tab}
              id={`term-tab-${tab}`}
              role="tab"
              aria-selected={tab === active}
              aria-controls={`term-panel-${tab}`}
              tabIndex={tab === active ? 0 : -1}
              onClick={() => setActive(tab)}
              className={`border-b-2 px-3 text-sm ${tab === active ? 'border-primary font-semibold text-content' : 'border-transparent text-muted hover:text-content'}`}
            >
              <span className="hidden xl:inline">Terminal </span>{tab}
            </button>
          ))}
        </div>
        {count < MAX_TABS && (
          <button onClick={add} aria-label="New terminal" title="New terminal" className="self-center rounded p-1.5 text-muted hover:bg-surface-2 hover:text-content">
            <Plus size={16} aria-hidden="true" />
          </button>
        )}
        <div className="ml-auto flex items-center gap-3 whitespace-nowrap text-sm">
          <span role="status" className={`inline-flex items-center gap-1.5 ${color}`}>
            <Icon size={14} aria-hidden="true" className={Icon === Loader2 ? 'animate-spin' : ''} />
            {text}
          </span>
          {state === 'closed' && (
            <button onClick={() => retries.current[active]?.()} className="rounded px-1 font-semibold text-primary hover:underline">Reconnect</button>
          )}
          <span className="hidden text-muted xl:inline"><kbd className="font-mono">F6</kbd> leaves the terminal</span>
        </div>
      </div>
      {tabs.map((tab) => (
        <div
          key={tab}
          id={`term-panel-${tab}`}
          role="tabpanel"
          aria-labelledby={`term-tab-${tab}`}
          hidden={tab !== active}
          data-terminal-active={tab === active || undefined}
          className="min-h-0 flex-1 p-2"
        >
          <Terminal sessionId={sessionId} tab={tab} onState={onState} onReady={onReady} />
        </div>
      ))}
    </section>
  );
}
