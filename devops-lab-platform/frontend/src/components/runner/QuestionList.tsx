import { Flag } from 'lucide-react';
import StatusLabel from './StatusLabel';
import type { Attempt } from './types';

/** Navigator: every question with its status and flag. */
export default function QuestionList({ attempt, onPick }: { attempt: Attempt; onPick: (index: number) => void }) {
  return (
    <ol className="divide-y divide-border">
      {attempt.questions.map((q, i) => (
        <li key={q.id}>
          <button
            onClick={() => onPick(i)}
            aria-current={i === attempt.current_index ? 'true' : undefined}
            className={`flex w-full items-center gap-3 border-l-2 px-4 py-2 text-left text-sm hover:bg-surface-2 ${i === attempt.current_index ? 'border-primary bg-surface-2 font-semibold' : 'border-transparent'}`}
          >
            <span className="w-6 shrink-0 text-right font-mono tabular-nums text-muted">{q.order}</span>
            <span className="min-w-0 flex-1 truncate">{q.title}</span>
            {q.flagged && (
              <span className="inline-flex items-center gap-1 text-warn"><Flag size={14} aria-hidden="true" />Flagged</span>
            )}
            <StatusLabel status={q.status} />
          </button>
        </li>
      ))}
    </ol>
  );
}
