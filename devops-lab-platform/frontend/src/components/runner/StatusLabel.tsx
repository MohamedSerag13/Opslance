import { CheckCircle2, Circle, CircleDot, XCircle } from 'lucide-react';
import type { QuestionStatus } from './types';

const LOOK = {
  passed: { Icon: CheckCircle2, text: 'Passed', color: 'text-success' },
  failed: { Icon: XCircle, text: 'Not passed', color: 'text-danger' },
  answered: { Icon: CircleDot, text: 'Submitted', color: 'text-primary' },
  unanswered: { Icon: Circle, text: 'Not checked', color: 'text-muted' },
} as const;

/** Question status as icon plus word, never colour alone. */
export default function StatusLabel({ status, iconOnly }: { status: QuestionStatus; iconOnly?: boolean }) {
  const { Icon, text, color } = LOOK[status];
  return (
    <span className={`inline-flex shrink-0 items-center gap-1.5 text-sm ${color}`}>
      <Icon size={16} aria-hidden="true" />
      <span className={iconOnly ? 'sr-only' : ''}>{text}</span>
    </span>
  );
}
