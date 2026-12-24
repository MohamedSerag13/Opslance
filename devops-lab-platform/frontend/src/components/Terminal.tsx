import { useEffect, useRef } from 'react';
import { Terminal as XTerm, type ITheme } from '@xterm/xterm';
import { FitAddon } from '@xterm/addon-fit';
import '@xterm/xterm/css/xterm.css';
import { openTerminal, type TerminalState } from '../lib/terminalConnection';

/** xterm needs real colours, so read the current values of the theme tokens. */
function themeFromTokens(): ITheme {
  const css = getComputedStyle(document.documentElement);
  const token = (name: string, alpha = 1) =>
    `rgba(${css.getPropertyValue(name).trim().split(/\s+/).join(', ')}, ${alpha})`;
  return {
    background: token('--c-bg'),
    foreground: token('--c-text'),
    cursor: token('--c-text'),
    cursorAccent: token('--c-bg'),
    selectionBackground: token('--c-primary', 0.35),
  };
}

interface TerminalProps {
  sessionId: string;
  tab: number;
  onState: (tab: number, state: TerminalState) => void;
  /** receives the function behind the Reconnect button */
  onReady: (tab: number, retry: () => void) => void;
}

/** One terminal tab. `onState` and `onReady` must be stable: a new identity reconnects. */
export default function Terminal({ sessionId, tab, onState, onReady }: TerminalProps) {
  const hostRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const host = hostRef.current;
    if (!host) return;

    const xterm = new XTerm({
      cursorBlink: !window.matchMedia('(prefers-reduced-motion: reduce)').matches,
      fontFamily: '"JetBrains Mono", Menlo, monospace',
      fontSize: 14,
      scrollback: 5000,
      theme: themeFromTokens(),
      // keeps ANSI colours readable on the light background
      minimumContrastRatio: 4.5,
    });
    const fit = new FitAddon();
    xterm.loadAddon(fit);
    xterm.open(host);
    // F6 leaves the terminal (handled by the page); every other key belongs to the shell
    xterm.attachCustomKeyEventHandler((e) => e.key !== 'F6');

    const refit = () => { if (host.offsetWidth > 0) fit.fit(); };
    refit();

    let opened = false;
    const connection = openTerminal({
      sessionId,
      tab,
      size: () => ({ cols: xterm.cols, rows: xterm.rows }),
      onOutput: (data) => xterm.write(data),
      onState: (state) => {
        // a new shell or tmux client repaints; leftovers such as vim's alternate screen must go
        if (state === 'open' && opened) xterm.reset();
        if (state === 'open') opened = true;
        onState(tab, state);
      },
    });
    onReady(tab, connection.retry);
    xterm.onData(connection.input);
    xterm.onResize(connection.sendSize);

    // cell size is measured with the fallback font until the web font arrives
    let disposed = false;
    void document.fonts?.load('14px "JetBrains Mono"').then(() => {
      if (disposed) return;
      xterm.options.fontFamily = '"JetBrains Mono", monospace';
      refit();
    });

    const resize = new ResizeObserver(refit);
    resize.observe(host);
    const theme = new MutationObserver(() => { xterm.options.theme = themeFromTokens(); });
    theme.observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] });

    return () => {
      disposed = true;
      resize.disconnect();
      theme.disconnect();
      connection.dispose();
      xterm.dispose();
    };
  }, [sessionId, tab, onState, onReady]);

  return <div ref={hostRef} className="h-full w-full overflow-hidden" />;
}
