import { useEffect, useReducer, useRef } from 'react';
import { Pause, Play } from 'lucide-react';
import { clock } from '../../lib/time';
import { Button } from '../ui';
import { timeLeft, type Timer } from './timers';

/** Counts a study block down. Ticks on its own, so the page around it does not render every second. */
export default function BlockTimer({ name, minutes, timer, onStart, onPause, onReset }: {
  name: string;
  minutes: number;
  timer?: Timer;
  onStart: () => void;
  onPause: () => void;
  onReset: () => void;
}) {
  const [, render] = useReducer((n: number) => n + 1, 0);
  const toggle = useRef<HTMLButtonElement>(null);
  const left = timer ? timeLeft(timer) : minutes * 60_000;
  const over = left === 0;
  const running = timer?.endsAt !== undefined && !over;

  useEffect(() => {
    if (!running) return;
    const id = window.setInterval(render, 1000);
    return () => window.clearInterval(id);
  }, [running]);

  const action = over ? 'Start again' : running ? 'Pause' : timer ? 'Resume' : 'Start timer';
  const Icon = running ? Pause : Play;
  return (
    <div className="flex flex-wrap items-center gap-x-3 gap-y-2">
      <p>
        <span role="timer" aria-label={`${name}, time left`} className="font-mono text-base tabular-nums">{clock(Math.ceil(left / 1000))}</span>
        {/* always there, so that its text is read out when it appears */}
        <span role="status" className="text-sm font-semibold text-warn">
          {over && <span className="ml-2"><span className="sr-only">{name}: </span>Time is up</span>}
        </span>
      </p>
      <Button ref={toggle} size="sm" variant="secondary" className="!text-sm" aria-label={`${action}: ${name}`} onClick={running ? onPause : onStart}>
        <Icon size={14} aria-hidden="true" /> {action}
      </Button>
      {timer && (
        <Button size="sm" variant="ghost" className="!text-sm" aria-label={`Reset timer: ${name}`} onClick={() => { onReset(); toggle.current?.focus(); }}>
          Reset
        </Button>
      )}
    </div>
  );
}
