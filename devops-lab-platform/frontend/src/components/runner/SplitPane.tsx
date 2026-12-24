import React, { useRef, useState } from 'react';

const KEY = 'ops-runner-split';
const MIN = 28;
const MAX = 65;
const clamp = (n: number) => Math.min(MAX, Math.max(MIN, n));

function storedSplit(): number {
  try {
    return clamp(Number(localStorage.getItem(KEY)) || 40);
  } catch {
    return 40; // storage blocked
  }
}

/** Two panes with a draggable divider from 1024 px up; stacked below that. */
export default function SplitPane({ left, right }: { left: React.ReactNode; right: React.ReactNode }) {
  const root = useRef<HTMLDivElement>(null);
  const [split, setSplit] = useState(storedSplit);

  const save = (value: number) => {
    const next = clamp(value);
    setSplit(next);
    try { localStorage.setItem(KEY, String(next)); } catch { /* storage blocked */ }
  };

  const onPointerMove = (e: React.PointerEvent) => {
    if (!e.currentTarget.hasPointerCapture(e.pointerId) || !root.current) return;
    const box = root.current.getBoundingClientRect();
    save(((e.clientX - box.left) / box.width) * 100);
  };

  const onKeyDown = (e: React.KeyboardEvent) => {
    const to = { ArrowLeft: split - 2, ArrowRight: split + 2, Home: MIN, End: MAX }[e.key];
    if (to === undefined) return;
    e.preventDefault();
    save(to);
  };

  return (
    <div ref={root} className="flex min-h-0 flex-1 flex-col lg:flex-row" style={{ '--split': `${split}%` } as React.CSSProperties}>
      <div className="h-1/2 min-h-0 min-w-0 shrink-0 lg:h-auto lg:w-[var(--split)]">{left}</div>
      <div
        role="separator"
        aria-orientation="vertical"
        aria-label="Resize question panel"
        aria-valuenow={Math.round(split)}
        aria-valuemin={MIN}
        aria-valuemax={MAX}
        tabIndex={0}
        onPointerDown={(e) => { e.preventDefault(); e.currentTarget.focus(); e.currentTarget.setPointerCapture(e.pointerId); }}
        onPointerMove={onPointerMove}
        onKeyDown={onKeyDown}
        onDoubleClick={() => save(40)}
        className="group hidden w-2 shrink-0 cursor-col-resize touch-none items-center justify-center border-x border-border bg-surface-2 hover:bg-primary/40 active:bg-primary/60 lg:flex"
      >
        <span aria-hidden="true" className="h-8 w-0.5 rounded bg-muted" />
      </div>
      <div className="min-h-0 min-w-0 flex-1">{right}</div>
    </div>
  );
}
