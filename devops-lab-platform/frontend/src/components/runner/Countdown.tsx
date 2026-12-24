import { useEffect, useRef, useState } from 'react';
import { AlertTriangle, Clock } from 'lucide-react';
import { clock } from '../../lib/time';

const WARN_AT_MINUTES = [1, 5, 15];
const EXPIRE_RETRY_MS = 5000;

const secondsUntil = (deadline: number) => Math.max(0, Math.ceil((deadline - Date.now()) / 1000));

/** Time left. Ticks on its own so the workspace does not re-render every second. */
export default function Countdown({ deadline, label, onExpire }: {
  deadline: number;
  label: string;
  /** called at zero, then again every few seconds until the deadline changes */
  onExpire: () => void;
}) {
  const [left, setLeft] = useState(() => secondsUntil(deadline));
  const expire = useRef(onExpire);
  useEffect(() => { expire.current = onExpire; });

  useEffect(() => {
    const tick = () => setLeft(secondsUntil(deadline));
    tick();
    const timer = window.setInterval(tick, 1000);
    return () => window.clearInterval(timer);
  }, [deadline]);

  const over = left === 0;
  useEffect(() => {
    if (!over) return;
    expire.current();
    const timer = window.setInterval(() => expire.current(), EXPIRE_RETRY_MS);
    return () => window.clearInterval(timer);
  }, [over]);

  const threshold = WARN_AT_MINUTES.find((m) => left <= m * 60);
  const urgent = left <= 300;
  const Icon = urgent ? AlertTriangle : Clock;
  return (
    <span className={`inline-flex items-center gap-1.5 whitespace-nowrap text-sm ${urgent ? 'font-semibold text-danger' : 'text-content'}`}>
      <Icon size={16} aria-hidden="true" />
      <span className="text-muted">{label}</span>
      <span role="timer" className="font-mono tabular-nums">{clock(left)}</span>
      {/* the text changes only when a threshold is crossed, so it is read out once */}
      <span role="status" className="sr-only">
        {over ? `${label}: time is up.` : threshold ? `${label}: ${threshold} ${threshold === 1 ? 'minute' : 'minutes'} left.` : ''}
      </span>
    </span>
  );
}
