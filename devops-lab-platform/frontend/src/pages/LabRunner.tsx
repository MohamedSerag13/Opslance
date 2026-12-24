import { useEffect, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { AlertTriangle, Loader2 } from 'lucide-react';
import { api } from '../api/client';
import { apiError } from '../lib/apiError';
import { Button, EmptyState, useToast } from '../components/ui';
import ModePicker from '../components/runner/ModePicker';
import QuestionPanel, { ConfirmModal } from '../components/runner/QuestionPanel';
import Results from '../components/runner/Results';
import SplitPane from '../components/runner/SplitPane';
import StartScreen from '../components/runner/StartScreen';
import TerminalTabs from '../components/runner/TerminalTabs';
import WorkspaceHeader from '../components/runner/WorkspaceHeader';
import { useAttempt } from '../components/runner/useAttempt';
import { useLabSession } from '../components/runner/useLabSession';
import type { LabBrief } from '../components/runner/types';

const Centered = ({ children }: { children: React.ReactNode }) => (
  <div className="flex min-h-screen items-center justify-center bg-bg p-4 text-content">{children}</div>
);

const Loading = ({ text }: { text: string }) => (
  <p role="status" className="flex items-center gap-2 p-5 text-sm text-muted">
    <Loader2 size={18} aria-hidden="true" className="animate-spin" /> {text}
  </p>
);

/** F6 moves between the question panel and the terminal, which keeps Tab for itself. */
function useF6() {
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key !== 'F6') return;
      e.preventDefault();
      const inTerminal = document.activeElement?.closest('[data-terminal-active]');
      document.querySelector<HTMLElement>(inTerminal ? '#question-panel' : '[data-terminal-active] textarea')?.focus();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, []);
}

/** The lab player: start screen, workspace, then results. All state lives on the server. */
export default function LabRunner() {
  const { id = '' } = useParams();
  const navigate = useNavigate();
  const { toast } = useToast();
  const [lab, setLab] = useState<LabBrief | null>(null);
  const [labError, setLabError] = useState<string | null>(null);
  const [confirm, setConfirm] = useState<'finish' | 'exit' | null>(null);
  const [extending, setExtending] = useState(false);
  const control = useLabSession(id);
  const { session, running } = control;
  const actions = useAttempt(session?.id, running);
  const { attempt } = actions;
  useF6();

  useEffect(() => {
    let alive = true;
    api.get<LabBrief>(`/labs/${id}`)
      .then((res) => { if (alive) setLab(res.data); })
      .catch((err) => { if (alive) setLabError(apiError(err, 'Could not load this lab.')); });
    return () => { alive = false; };
  }, [id]);

  if (labError) {
    return (
      <Centered>
        <EmptyState icon={<AlertTriangle />} title="This lab cannot be opened" description={labError}
          action={<Link to="/dashboard" className="text-sm text-primary underline">Back to dashboard</Link>} />
      </Centered>
    );
  }
  if (!lab || control.loading) return <Centered><Loading text="Loading lab" /></Centered>;
  if (attempt?.status === 'completed') return <Results lab={lab} attempt={attempt} actions={actions} />;
  if (!session || !running) return <StartScreen lab={lab} control={control} />;

  const extend = async () => {
    setExtending(true);
    try {
      await control.extend();
    } catch (err) {
      toast(apiError(err, 'Could not extend the session.'), 'error');
    } finally {
      setExtending(false);
    }
  };

  const finish = async () => {
    await actions.finish();
    void control.refresh(); // finishing can end the environment
  };

  const exit = async () => {
    try {
      await control.remove();
      navigate('/dashboard');
    } catch (err) {
      toast(apiError(err, 'Could not delete the environment. It is still running.'), 'error');
    }
  };

  const open = attempt?.questions.filter((q) => q.status === 'unanswered').length ?? 0;
  const flagged = attempt?.questions.filter((q) => q.flagged).length ?? 0;

  let panel: React.ReactNode;
  if (actions.loading) panel = <Loading text="Loading your attempt" />;
  else if (actions.loadError) {
    panel = (
      <div className="space-y-3 p-5 text-sm">
        <p role="alert">{actions.loadError}</p>
        <Button size="sm" className="!text-sm" onClick={actions.load}>Try again</Button>
      </div>
    );
  } else if (attempt) panel = <QuestionPanel attempt={attempt} actions={actions} />;
  else panel = <ModePicker busy={actions.busy} onPick={actions.begin} />;

  return (
    <div className="flex h-screen flex-col overflow-hidden bg-bg text-content">
      <WorkspaceHeader
        lab={lab}
        session={session}
        attempt={attempt}
        extending={extending}
        onExtend={extend}
        onSessionEnd={control.refresh}
        onExamEnd={() => { actions.refresh().catch(() => { /* asked again in a few seconds */ }); }}
        onFinish={() => setConfirm('finish')}
        onExit={() => setConfirm('exit')}
      />
      <SplitPane
        left={<main id="question-panel" tabIndex={-1} className="h-full bg-surface">{panel}</main>}
        right={<TerminalTabs key={session.id} sessionId={session.id} />}
      />

      {actions.busy === 'finish' && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-bg/90">
          <Loading text="Grading every question on your environment. This can take a few minutes." />
        </div>
      )}
      <ConfirmModal
        open={confirm === 'finish'}
        title="Finish and grade?"
        action="Finish and grade"
        onClose={() => setConfirm(null)}
        onConfirm={finish}
      >
        <p>Every question is checked once more against your environment. Then you see your score, your checks and the solutions.</p>
        {(open > 0 || flagged > 0) && (
          <p className="font-semibold">{open} not {attempt?.mode === 'exam' ? 'submitted' : 'checked'}, {flagged} flagged.</p>
        )}
      </ConfirmModal>
      <ConfirmModal
        open={confirm === 'exit'}
        danger
        title="End this lab?"
        action="Delete environment"
        onClose={() => setConfirm(null)}
        onConfirm={exit}
      >
        <p>Your {lab.id.startsWith('cka-') ? 'cluster' : 'lab machine'} is deleted, with everything you built in it. This cannot be undone.</p>
        <p>Your history is kept: attempts, results and mistakes stay in your account.</p>
        {attempt && <p>This attempt is not graded yet. Finish it first if you want a score.</p>}
      </ConfirmModal>
    </div>
  );
}
