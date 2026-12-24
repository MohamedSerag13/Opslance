import { Link } from 'react-router-dom';
import { CheckCircle2, ChevronDown, XCircle } from 'lucide-react';
import { Button, ProgressBar } from '../ui';
import CheckResults from './CheckResults';
import DocLinks from './DocLinks';
import StatusLabel from './StatusLabel';
import { Prose } from './QuestionPanel';
import { percent, weakestTopics } from './model';
import type { AttemptActions } from './useAttempt';
import type { Attempt, LabBrief } from './types';

/** Score against the pass mark, domains, weakest topics, then every question with its solution. */
export default function Results({ lab, attempt, actions }: { lab: LabBrief; attempt: Attempt; actions: AttemptActions }) {
  const score = percent(attempt.score_earned, attempt.score_total);
  const passedCount = attempt.questions.filter((q) => q.status === 'passed').length;
  const weakest = weakestTopics(attempt.questions);
  const Verdict = attempt.passed ? CheckCircle2 : XCircle;
  const retrying = actions.busy === 'retry';

  return (
    <main className="min-h-screen bg-bg text-content">
      <div className="mx-auto max-w-4xl space-y-8 px-4 py-6 sm:px-6">
        <header>
          <Link to="/dashboard" className="text-sm text-primary hover:underline">Dashboard</Link>
          <h1 className="mt-1 font-display text-2xl font-semibold">{lab.title}: results</h1>
          <p className="text-sm text-muted">{attempt.mode === 'exam' ? 'Exam' : 'Practice'} · {lab.module}</p>
        </header>

        <section aria-label="Score" className="rounded-xl border border-border bg-surface p-5">
          <p className={`flex items-center gap-2 font-semibold ${attempt.passed ? 'text-success' : 'text-danger'}`}>
            <Verdict size={20} aria-hidden="true" /> {attempt.passed ? 'Passed' : 'Below the pass mark'}
          </p>
          <p className="mt-2 flex flex-wrap items-baseline gap-x-3">
            <span className="font-display text-4xl font-semibold tabular-nums">{score}%</span>
            <span className="text-sm text-muted">
              pass mark {attempt.pass_mark}% · {attempt.score_earned} of {attempt.score_total} points · {passedCount} of {attempt.questions.length} questions
            </span>
          </p>
          <div className="relative mt-3">
            <ProgressBar value={score} label="Score" />
            <span aria-hidden="true" className="absolute -inset-y-1 w-0.5 bg-content" style={{ left: `${attempt.pass_mark}%` }} />
          </div>
          <div className="mt-5 flex flex-wrap items-center gap-3">
            {passedCount < attempt.questions.length && (
              <Button loading={retrying} onClick={() => actions.retry()}>Retry missed questions</Button>
            )}
            <Link to="/mistakes" className="rounded px-2 py-2 text-sm text-primary hover:underline">Open my mistakes</Link>
          </div>
        </section>

        <section>
          <h2 className="font-display text-lg font-semibold">Score by domain</h2>
          <ul className="mt-2 divide-y divide-border rounded-xl border border-border bg-surface">
            {attempt.domain_breakdown.map((d) => (
              <li key={d.domain} className="grid gap-x-4 gap-y-1.5 px-4 py-3 text-sm sm:grid-cols-[2fr_1fr_auto] sm:items-center">
                <span>{d.domain}</span>
                <ProgressBar value={d.earned} max={d.total || 1} label={d.domain} />
                <span className="tabular-nums text-muted sm:w-36 sm:text-right">{percent(d.earned, d.total)}% · {d.earned} of {d.total}</span>
              </li>
            ))}
          </ul>
        </section>

        {weakest.length > 0 && (
          <section>
            <h2 className="font-display text-lg font-semibold">Weakest topics</h2>
            <ul className="mt-2 divide-y divide-border rounded-xl border border-border bg-surface">
              {weakest.map((t) => (
                <li key={t.topic} className="flex flex-wrap items-center gap-x-4 gap-y-2 px-4 py-3 text-sm">
                  <span className="min-w-0 flex-1 break-words font-semibold">{t.topic}</span>
                  <span className="text-muted">{t.missed} of {t.total} missed</span>
                  <Button size="sm" variant="secondary" className="!text-sm" disabled={retrying} aria-label={`Retry ${t.topic}`} onClick={() => actions.retry(t.firstMissed)}>Retry</Button>
                </li>
              ))}
            </ul>
          </section>
        )}

        <section>
          <h2 className="font-display text-lg font-semibold">Questions</h2>
          <div className="mt-2 divide-y divide-border rounded-xl border border-border bg-surface">
            {attempt.questions.map((q) => (
              <details key={q.id} className="group">
                <summary className="flex cursor-pointer list-none items-center gap-3 px-4 py-3 text-sm hover:bg-surface-2 [&::-webkit-details-marker]:hidden">
                  <span className="w-5 shrink-0 text-right font-mono tabular-nums text-muted">{q.order}</span>
                  <span className="min-w-0 flex-1 break-words font-medium">{q.title}</span>
                  <StatusLabel status={q.status} />
                  <ChevronDown size={16} aria-hidden="true" className="shrink-0 text-muted group-open:rotate-180" />
                </summary>
                <div className="space-y-5 border-t border-border p-4">
                  {q.prompt !== q.title && <Prose q={q} text={q.prompt} />}
                  {q.checks.length > 0 && (
                    <div>
                      <h3 className="mb-1.5 text-sm font-semibold">Your checks</h3>
                      <CheckResults checks={q.checks} />
                    </div>
                  )}
                  {q.explanation && <p className="whitespace-pre-wrap text-sm">{q.explanation}</p>}
                  {q.solution && (
                    <div>
                      <h3 className="mb-1.5 text-sm font-semibold">Solution</h3>
                      {q.v3 ? <Prose q={q} text={q.solution} /> : (
                        <pre tabIndex={0} className="overflow-x-auto whitespace-pre-wrap rounded-lg border border-border bg-surface-2 p-3 font-mono text-sm">{q.solution}</pre>
                      )}
                    </div>
                  )}
                  <DocLinks docs={q.docs} />
                </div>
              </details>
            ))}
          </div>
        </section>
      </div>
    </main>
  );
}
