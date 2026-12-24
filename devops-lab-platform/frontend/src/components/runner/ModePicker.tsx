import { GraduationCap, Timer } from 'lucide-react';
import type { Mode } from './types';

const MODES = [
  {
    mode: 'practice', Icon: GraduationCap, title: 'Practice',
    text: 'No timer. Check a question as often as you like, open hints, and see the solution when you need it.',
  },
  {
    mode: 'exam', Icon: Timer, title: 'Exam',
    text: 'Timed if the lab has a limit. No hints and no results until you finish. When the time is up, your work is graded as it is.',
  },
] as const;

export default function ModePicker({ busy, onPick }: { busy: string | null; onPick: (mode: Mode) => void }) {
  return (
    <div className="h-full space-y-3 overflow-y-auto p-5">
      <h2 className="font-display text-lg font-semibold">How do you want to work?</h2>
      {MODES.map(({ mode, Icon, title, text }) => (
        <button
          key={mode}
          onClick={() => onPick(mode)}
          disabled={busy !== null}
          className="flex w-full gap-3 rounded-lg border border-border bg-surface-2 p-4 text-left hover:border-primary disabled:opacity-60"
        >
          <Icon size={20} aria-hidden="true" className="mt-0.5 shrink-0 text-primary" />
          <span>
            <span className="block font-semibold">{busy === mode ? `Starting ${mode}…` : title}</span>
            <span className="mt-1 block text-sm text-muted">{text}</span>
          </span>
        </button>
      ))}
    </div>
  );
}
