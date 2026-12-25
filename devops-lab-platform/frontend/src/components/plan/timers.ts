import { useEffect, useState } from 'react';
import { localDate } from './dates';

const KEY = 'ops-plan-timer';

export type Block = 'course' | 'lab';
/** `endsAt` (clock time) while it runs or once it is over, `left` while it is paused; both in ms. */
export type Timer = { endsAt: number; left?: undefined } | { left: number; endsAt?: undefined };
type Stored = { day: string; date: string } & Partial<Record<Block, Timer>>;

export const timeLeft = (t: Timer) => t.left ?? Math.max(0, t.endsAt - Date.now());
const isRunning = (t?: Timer) => t?.endsAt !== undefined && timeLeft(t) > 0;
const paused = (t?: Timer): Timer | undefined => (t && isRunning(t) ? { left: timeLeft(t) } : t);

function read(): Stored | null {
  try {
    return JSON.parse(localStorage.getItem(KEY) ?? 'null');
  } catch {
    return null; // storage blocked or unreadable
  }
}

/** The day to show: a block that runs past midnight still belongs to the day it was started on. */
export function studyDate(): string {
  const stored = read();
  return stored && (isRunning(stored.course) || isRunning(stored.lab)) ? stored.date : localDate();
}

/** The block timers of one plan day. They are kept as end times in the browser, so they survive a refresh or a closed tab. */
export function useTimers(day: string, date: string) {
  const [stored, setStored] = useState(read);
  const timers: Stored = stored?.day === day ? stored : { day, date };

  useEffect(() => {
    // keeps a second tab in step
    const sync = (e: StorageEvent) => { if (e.key === KEY || e.key === null) setStored(read()); };
    window.addEventListener('storage', sync);
    return () => window.removeEventListener('storage', sync);
  }, []);

  const save = (next: Stored | null) => {
    setStored(next);
    try { localStorage.setItem(KEY, JSON.stringify(next)); } catch { /* storage blocked: lasts until the page closes */ }
  };

  return {
    timers,
    /** Starts, resumes or starts again. Only one block runs at a time, so the other one is paused. */
    start(block: Block, minutes: number) {
      const other = block === 'course' ? 'lab' : 'course';
      const endsAt = Date.now() + (timers[block]?.left ?? minutes * 60_000);
      save({ ...timers, date, [other]: paused(timers[other]), [block]: { endsAt } });
    },
    pause(block: Block) { save({ ...timers, [block]: paused(timers[block]) }); },
    reset(block: Block) { save({ ...timers, [block]: undefined }); },
    clear() { save(null); },
  };
}
