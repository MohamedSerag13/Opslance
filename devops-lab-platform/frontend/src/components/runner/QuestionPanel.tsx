import React, { useEffect, useRef, useState } from 'react';
import { ChevronLeft, ChevronRight, Flag, Lightbulb, List, Loader2, RotateCcw, ScrollText } from 'lucide-react';
import { Badge, Button, Modal } from '../ui';
import Markdown from '../Markdown';
import CheckResults from './CheckResults';
import DocLinks from './DocLinks';
import QuestionList from './QuestionList';
import StatusLabel from './StatusLabel';
import type { AttemptActions } from './useAttempt';
import type { Attempt, Question } from './types';

/** v2 labs hold plain text, v3 labs hold Markdown. */
export const Prose = ({ q, text }: { q: Question; text: string }) =>
  q.v3 ? <Markdown source={text} className="prose-task" /> : <p className="whitespace-pre-wrap break-words text-[15px] leading-relaxed">{text}</p>;

export default function QuestionPanel({ attempt, actions }: { attempt: Attempt; actions: AttemptActions }) {
  const [listOpen, setListOpen] = useState(false);
  const [confirm, setConfirm] = useState<'reset' | 'solution' | null>(null);
  const { busy, goTo } = actions;
  const exam = attempt.mode === 'exam';
  const index = attempt.current_index;
  const q = attempt.questions[index];
  // the cluster is being changed for a question: stay on it until that is done
  const locked = busy === 'open' || busy === 'reset';
  const failing = q.checks.filter((c) => !c.passed).length;

  // the result sits below the task, often out of view when Check is pressed
  const resultRef = useRef<HTMLDivElement>(null);
  useEffect(() => {
    if (q.checked_at) resultRef.current?.scrollIntoView?.({ block: 'nearest' });
  }, [q.checked_at]);

  const pick = (i: number) => {
    setListOpen(false);
    goTo(i);
  };

  return (
    <section aria-label="Question" className="flex h-full min-h-0 flex-col bg-surface">
      <div className="flex h-10 shrink-0 items-center gap-1 border-b border-border px-2">
        <button
          onClick={() => setListOpen(!listOpen)}
          aria-expanded={listOpen}
          className="inline-flex items-center gap-2 rounded px-2 py-1.5 text-sm font-semibold hover:bg-surface-2"
        >
          <List size={16} aria-hidden="true" />
          <span aria-live="polite">Question {index + 1} of {attempt.questions.length}</span>
        </button>
        <button
          onClick={() => actions.toggleFlag(q)}
          aria-pressed={q.flagged}
          className={`ml-auto inline-flex items-center gap-1.5 rounded px-2 py-1.5 text-sm hover:bg-surface-2 ${q.flagged ? 'font-semibold text-warn' : 'text-muted'}`}
        >
          <Flag size={16} aria-hidden="true" fill={q.flagged ? 'currentColor' : 'none'} />
          {q.flagged ? 'Flagged' : 'Flag'}
        </button>
        <button onClick={() => pick(index - 1)} disabled={index === 0 || locked} aria-label="Previous question" title="Previous question" className="rounded p-1.5 hover:bg-surface-2 disabled:opacity-40">
          <ChevronLeft size={18} aria-hidden="true" />
        </button>
        <button onClick={() => pick(index + 1)} disabled={index === attempt.questions.length - 1 || locked} aria-label="Next question" title="Next question" className="rounded p-1.5 hover:bg-surface-2 disabled:opacity-40">
          <ChevronRight size={18} aria-hidden="true" />
        </button>
      </div>

      {listOpen ? (
        <nav aria-label="All questions" className="min-h-0 flex-1 overflow-y-auto">
          <QuestionList attempt={attempt} onPick={locked ? () => {} : pick} />
        </nav>
      ) : (
        // keyed by question: a new question starts at the top
        <div key={q.id} className="min-h-0 flex-1 space-y-5 overflow-y-auto p-5">
          <header className="space-y-2">
            <h2 className="break-words font-display text-lg font-semibold leading-snug">{q.title}</h2>
            <p className="flex flex-wrap items-center gap-x-3 gap-y-1 text-sm text-muted">
              <StatusLabel status={q.status} />
              <span>{q.domain}</span>
              <span>{q.weight} points</span>
              {q.difficulty && <span className="capitalize">{q.difficulty}</span>}
              {q.minutes && <span>about {q.minutes} min</span>}
            </p>
          </header>

          {busy === 'open' && (
            <p role="status" className="flex items-center gap-2 text-sm text-muted">
              <Loader2 size={16} aria-hidden="true" className="animate-spin" /> Preparing the cluster for this question
            </p>
          )}

          {/* a v2 prompt that is only its first line is already the title */}
          {q.prompt !== q.title && <Prose q={q} text={q.prompt} />}

          <div ref={resultRef} role="status" className="space-y-2">
            {exam && q.status === 'answered' && (
              <p className="text-sm">Submitted. You can change your work and submit again; it is graded when you finish.</p>
            )}
            {q.checks.length > 0 && (
              <>
                <h3 className={`text-sm font-semibold ${failing ? 'text-danger' : 'text-success'}`}>
                  {failing ? `${failing} of ${q.checks.length} checks failed` : 'All checks passed'}
                  {q.checked_at && <span className="ml-2 font-normal text-muted">{new Date(q.checked_at).toLocaleTimeString()}</span>}
                </h3>
                <CheckResults checks={q.checks} />
              </>
            )}
          </div>

          {!exam && <DocLinks docs={q.docs} />}

          {q.hints.map((h) => (
            <div key={h.number} className="border-l-2 border-primary pl-3">
              <h3 className="mb-1 text-sm font-semibold">Hint {h.number}{h.title ? `: ${h.title}` : ''}</h3>
              <Prose q={q} text={h.content} />
            </div>
          ))}

          {!exam && q.solution && (
            <div className="border-l-2 border-border pl-3">
              <h3 className="mb-1 text-sm font-semibold">Solution</h3>
              <Prose q={q} text={q.solution} />
            </div>
          )}

          {!exam && (
            <div className="flex flex-wrap gap-2">
              {q.hints.length < q.hints_total && (
                <Button size="sm" variant="secondary" className="!text-sm" loading={busy === 'hint'} disabled={busy !== null} onClick={() => actions.revealHint(q)}>
                  <Lightbulb size={16} aria-hidden="true" /> Show hint {q.hints.length + 1} of {q.hints_total}
                </Button>
              )}
              {q.v3 && !q.solution && (
                <Button
                  size="sm" variant="secondary" className="!text-sm" loading={busy === 'solution'} disabled={busy !== null}
                  onClick={() => (q.solution_viewed ? actions.viewSolution(q) : setConfirm('solution'))}
                >
                  <ScrollText size={16} aria-hidden="true" /> Show solution
                </Button>
              )}
            </div>
          )}
          {!exam && q.solution_viewed && <Badge>Solution viewed (recorded)</Badge>}
        </div>
      )}

      {!listOpen && (
        <div className="flex shrink-0 gap-2 border-t border-border p-3">
          <Button className="flex-1 !rounded-lg" loading={busy === 'check'} disabled={busy !== null} onClick={() => actions.check(q)}>
            {busy === 'check' ? 'Checking the cluster' : exam ? 'Submit answer' : 'Check'}
          </Button>
          {q.v3 && (
            <Button variant="secondary" className="!rounded-lg" loading={busy === 'reset'} disabled={busy !== null} onClick={() => setConfirm('reset')}>
              <RotateCcw size={16} aria-hidden="true" /> Reset question
            </Button>
          )}
        </div>
      )}

      <ConfirmModal
        open={confirm === 'reset'}
        title="Reset this question?"
        action="Reset question"
        onClose={() => setConfirm(null)}
        onConfirm={() => actions.reset(q)}
      >
        Everything you changed for question {q.order} is removed and its starting state is set up again.
        Your other questions stay as they are.
      </ConfirmModal>
      <ConfirmModal
        open={confirm === 'solution'}
        title="Show the solution?"
        action="Show solution"
        onClose={() => setConfirm(null)}
        onConfirm={() => actions.viewSolution(q)}
      >
        This is recorded. You can still solve and check the question, but it will not count towards your exam readiness.
      </ConfirmModal>
    </section>
  );
}

export function ConfirmModal({ open, title, action, danger, onClose, onConfirm, children }: {
  open: boolean;
  title: string;
  action: string;
  danger?: boolean;
  onClose: () => void;
  onConfirm: () => void;
  children: React.ReactNode;
}) {
  return (
    <Modal open={open} onClose={onClose} title={title}>
      <div className="space-y-3 text-sm text-content">{children}</div>
      <div className="mt-5 flex flex-wrap justify-end gap-3">
        <Button variant="secondary" onClick={onClose}>Cancel</Button>
        <Button variant={danger ? 'danger' : 'primary'} onClick={() => { onClose(); onConfirm(); }}>{action}</Button>
      </div>
    </Modal>
  );
}
