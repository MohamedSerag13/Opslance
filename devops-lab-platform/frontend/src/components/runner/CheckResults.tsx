import { CheckCircle2, XCircle } from 'lucide-react';
import type { SubCheck } from './types';

const Value = ({ label, value }: { label: string; value?: string | null }) =>
  value == null || value === '' ? null : (
    <span className="min-w-0">
      <span className="text-muted">{label} </span>
      <code className="break-words font-mono text-[13px]">{value}</code>
    </span>
  );

/** One line per sub-check: what was tested, what was expected, what the cluster has, and why it matters. */
export default function CheckResults({ checks }: { checks: SubCheck[] }) {
  return (
    <ul className="divide-y divide-border rounded-lg border border-border">
      {checks.map((c, i) => {
        const Icon = c.passed ? CheckCircle2 : XCircle;
        return (
          <li key={i} className="flex gap-2.5 px-3 py-2 text-sm">
            <Icon size={16} aria-hidden="true" className={`mt-0.5 shrink-0 ${c.passed ? 'text-success' : 'text-danger'}`} />
            <div className="min-w-0 flex-1">
              <p className="break-words font-medium">
                <span className="sr-only">{c.passed ? 'Passed: ' : 'Failed: '}</span>
                {c.name}
              </p>
              <p className="flex flex-wrap gap-x-4">
                <Value label="expected" value={c.expected} />
                <Value label="actual" value={c.actual} />
              </p>
              {c.message && !c.passed && <p className="text-content">{c.message}</p>}
            </div>
          </li>
        );
      })}
    </ul>
  );
}
