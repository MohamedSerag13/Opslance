import { useState } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft, ExternalLink } from 'lucide-react';
import { serverTime } from '../../lib/time';
import { Button, Modal, ThemeToggle } from '../ui';
import Countdown from './Countdown';
import type { Attempt, LabBrief, LabSession } from './types';

const LINK = 'inline-flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded px-2 py-1.5 text-sm text-muted hover:bg-surface-2 hover:text-content';

export default function WorkspaceHeader({ lab, session, attempt, extending, onExtend, onSessionEnd, onExamEnd, onFinish, onExit }: {
  lab: LabBrief;
  session: LabSession;
  attempt: Attempt | null;
  extending: boolean;
  onExtend: () => void;
  onSessionEnd: () => void;
  onExamEnd: () => void;
  onFinish: () => void;
  onExit: () => void;
}) {
  const [briefOpen, setBriefOpen] = useState(false);
  const exam = attempt?.mode === 'exam';
  const done = attempt?.questions.filter((q) => q.status === (exam ? 'answered' : 'passed')).length;
  const hasBrief = Boolean(lab.scenario) && !attempt?.questions[0]?.v3;

  return (
    <header className="flex min-h-12 shrink-0 flex-wrap items-center gap-x-3 gap-y-1 border-b border-border bg-surface px-3 py-1.5">
      <Link to="/dashboard" className={LINK} title="Leave the lab running and go to the dashboard">
        <ArrowLeft size={16} aria-hidden="true" /> Dashboard
      </Link>
      <h1 className="min-w-0 flex-1 truncate text-sm font-semibold" title={lab.title}>{lab.title}</h1>
      {attempt && (
        <span className="whitespace-nowrap text-sm text-muted">
          {exam ? 'Exam' : 'Practice'} · <span className="tabular-nums text-content">{done} of {attempt.questions.length}</span> {exam ? 'submitted' : 'passed'}
        </span>
      )}
      {/* an exam session always outlives the exam, so only one clock is shown */}
      {exam && attempt.deadline !== null ? (
        <Countdown label="Exam" deadline={attempt.deadline} onExpire={onExamEnd} />
      ) : session.expires_at && (
        <Countdown label="Session" deadline={serverTime(session.expires_at)} onExpire={onSessionEnd} />
      )}
      {session.can_extend && !exam && <Button size="sm" variant="secondary" className="!text-sm" loading={extending} onClick={onExtend}>Extend</Button>}
      {hasBrief && <button className={LINK} onClick={() => setBriefOpen(true)}>Lab brief</button>}
      {lab.id.startsWith('cka-') && (
        <a href="https://kubernetes.io/docs/" target="_blank" rel="noopener noreferrer" className={LINK}>
          Kubernetes docs <ExternalLink size={14} aria-hidden="true" />
        </a>
      )}
      <ThemeToggle className="!h-8 !w-8 !border-0 !bg-transparent" />
      <button className={LINK} onClick={onExit}>End lab</button>
      {attempt && <Button size="sm" className="!text-sm" onClick={onFinish}>{exam ? 'Finish exam' : 'Finish'}</Button>}

      <Modal open={briefOpen} onClose={() => setBriefOpen(false)} title="Lab brief">
        <div className="max-h-[60vh] space-y-4 overflow-y-auto text-sm">
          <p className="whitespace-pre-wrap">{lab.scenario}</p>
          {lab.symptoms && lab.symptoms.length > 0 && (
            <ul className="list-disc space-y-1 pl-5">{lab.symptoms.map((s) => <li key={s}>{s}</li>)}</ul>
          )}
          {lab.mission && <p className="whitespace-pre-wrap">{lab.mission}</p>}
        </div>
      </Modal>
    </header>
  );
}
