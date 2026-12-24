import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { AlertTriangle, CheckCircle2, Circle, Loader2 } from 'lucide-react';
import { Button } from '../ui';
import { isStarting, type useLabSession } from './useLabSession';
import type { LabBrief, Stage } from './types';

const STAGES: { id: Stage; label: string }[] = [
  { id: 'queued', label: 'Waiting for a free slot' },
  { id: 'creating_nodes', label: 'Creating nodes' },
  { id: 'control_plane', label: 'Starting the control plane' },
  { id: 'preparing_questions', label: 'Preparing the questions' },
];
const SLOW_AFTER_MS = 5 * 60 * 1000;

function StageList({ current }: { current: Stage }) {
  const at = current === 'ready' ? STAGES.length : STAGES.findIndex((s) => s.id === current);
  return (
    <ol className="space-y-3">
      {STAGES.map((s, i) => {
        const state = i < at ? 'done' : i === at ? 'in progress' : 'waiting';
        const Icon = i < at ? CheckCircle2 : i === at ? Loader2 : Circle;
        return (
          <li key={s.id} aria-current={i === at ? 'step' : undefined} className={`flex items-center gap-3 text-sm ${i > at ? 'text-muted' : 'text-content'}`}>
            <Icon size={18} aria-hidden="true" className={i < at ? 'text-success' : i === at ? 'animate-spin text-primary' : ''} />
            {s.label}
            <span className="sr-only">({state})</span>
          </li>
        );
      })}
    </ol>
  );
}

/** Shown until the environment runs: start, real start-up stages, errors, retry. */
export default function StartScreen({ lab, control }: {
  lab: LabBrief;
  control: ReturnType<typeof useLabSession>;
}) {
  const { session, starting, error, start } = control;
  const waiting = session !== null && isStarting(session);
  const [slow, setSlow] = useState(false);

  useEffect(() => {
    setSlow(false);
    if (!waiting) return;
    const timer = window.setTimeout(() => setSlow(true), SLOW_AFTER_MS);
    return () => window.clearTimeout(timer);
  }, [waiting, session?.id]);

  const stageError = session?.error;
  let problem: React.ReactNode = error ?? stageError;
  if (!problem && session?.stage === 'failed') problem = 'The environment did not start.';
  if (!problem && slow) problem = 'This is taking longer than five minutes. You can keep waiting or start again.';
  const ended = session !== null && !waiting && session.stage !== 'failed';
  const clusterLab = lab.id.startsWith('cka-');

  return (
    <main className="flex min-h-screen items-center justify-center bg-bg p-4 text-content sm:p-6">
      <div className="w-full max-w-lg rounded-xl border border-border bg-surface p-6 sm:p-8">
        <p className="text-sm text-muted">{lab.module}</p>
        <h1 className="mt-1 font-display text-2xl font-semibold">{lab.title}</h1>

        {waiting ? (
          <div className="mt-6" role="status">
            {clusterLab && session.stage ? <StageList current={session.stage} /> : (
              <p className="flex items-center gap-3 text-sm">
                <Loader2 size={18} aria-hidden="true" className="animate-spin text-primary" />
                Starting your environment
              </p>
            )}
            <p className="mt-4 text-sm text-muted">This usually takes one to three minutes. You can leave this page; the start continues.</p>
          </div>
        ) : (
          <p className="mt-3 text-sm text-muted">
            {ended
              ? 'Your last environment has ended. Start a new one to continue; your past results are kept.'
              : `You get your own ${clusterLab ? 'cluster' : 'machine'}. Each question is checked against its real state.`}
          </p>
        )}

        {problem && (
          <p role="alert" className="mt-5 flex gap-2.5 rounded-lg border border-danger/50 bg-danger/10 p-3 text-sm">
            <AlertTriangle size={18} aria-hidden="true" className="shrink-0 text-danger" />
            {problem}
          </p>
        )}

        <div className="mt-6 flex flex-wrap items-center gap-3">
          {(!waiting || problem) && (
            <Button onClick={start} loading={starting}>
              {session && !ended ? 'Try again' : 'Start lab'}
            </Button>
          )}
          <Link to="/dashboard" className="rounded px-2 py-2 text-sm text-primary hover:underline">Back to dashboard</Link>
        </div>
      </div>
    </main>
  );
}
