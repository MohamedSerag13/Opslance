import { useCallback, useEffect, useId, useState } from 'react';
import { Link } from 'react-router-dom';
import { AlertTriangle, CheckCircle2, Clock } from 'lucide-react';
import { api } from '../api/client';
import { apiError } from '../lib/apiError';
import { serverTime } from '../lib/time';
import AppNav from '../components/layout/AppNav';
import { Badge, Button, EmptyState, Skeleton, useToast } from '../components/ui';

interface Mistake {
  id: string;
  lab_id: string;
  lab_title: string;
  question_id: string;
  title: string;
  domain: string;
  topics: string[];
  note: string | null;
  missed_at: string;
  due_at: string;
}

const DAY_MS = 86_400_000;
const isDue = (m: Mistake) => serverTime(m.due_at) <= Date.now();

function dueText(m: Mistake): string {
  if (isDue(m)) return 'Due now';
  const days = Math.ceil((serverTime(m.due_at) - Date.now()) / DAY_MS);
  return days === 1 ? 'Due within a day' : `Due in ${days} days`;
}

function MistakeRow({ mistake: m, onNote }: { mistake: Mistake; onNote: (note: string) => void }) {
  const { toast } = useToast();
  const fieldId = useId();
  const [draft, setDraft] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);
  const due = isDue(m);
  const DueIcon = due ? AlertTriangle : Clock;

  const save = async () => {
    const note = (draft ?? '').trim();
    setSaving(true);
    try {
      await api.patch(`/mistakes/${m.id}`, { note });
      onNote(note);
      setDraft(null);
    } catch (err) {
      toast(apiError(err, 'Could not save the note. Your text is still here, try again.'), 'error');
    } finally {
      setSaving(false);
    }
  };

  return (
    <li className="space-y-3 p-4 sm:p-5">
      <div className="flex flex-wrap items-start justify-between gap-x-6 gap-y-3">
        <div className="min-w-0 flex-1 basis-60">
          <h2 className="break-words font-semibold text-content">{m.title}</h2>
          <p className="text-sm text-muted">{m.lab_title} · {m.domain}</p>
          <div className="mt-2 flex flex-wrap items-center gap-2">
            <span className={`inline-flex items-center gap-1.5 text-sm ${due ? 'font-semibold text-warn' : 'text-muted'}`}>
              <DueIcon size={16} aria-hidden="true" /> {dueText(m)}
            </span>
            {m.topics.map((t) => <Badge key={t}>{t}</Badge>)}
          </div>
        </div>
        <Link
          to={`/labs/${m.lab_id}/run?q=${encodeURIComponent(m.question_id)}`}
          aria-label={`Practise: ${m.title}`}
          className="rounded-lg bg-primary px-4 py-2 text-sm font-semibold text-white hover:bg-primary/85"
        >
          Practise
        </Link>
      </div>

      {draft === null ? (
        <div className="flex flex-wrap items-start gap-x-3 text-sm">
          {m.note && <p className="min-w-0 whitespace-pre-wrap break-words text-content">{m.note}</p>}
          <button onClick={() => setDraft(m.note ?? '')} aria-label={`${m.note ? 'Edit' : 'Add'} note: ${m.title}`} className="rounded font-semibold text-primary hover:underline">
            {m.note ? 'Edit note' : 'Add note'}
          </button>
        </div>
      ) : (
        <div className="space-y-2">
          <label htmlFor={fieldId} className="text-sm font-semibold text-content">Note</label>
          <textarea
            id={fieldId}
            value={draft}
            onChange={(e) => setDraft(e.target.value)}
            rows={3}
            autoFocus
            className="block w-full rounded-lg border border-border bg-surface-2 p-3 text-sm text-content"
          />
          <div className="flex gap-2">
            <Button size="sm" className="!text-sm" loading={saving} onClick={save}>Save note</Button>
            <Button size="sm" variant="ghost" className="!text-sm" onClick={() => setDraft(null)}>Cancel</Button>
          </div>
        </div>
      )}
    </li>
  );
}

/** Missed questions, ordered by when they are due for another try. */
export default function Mistakes() {
  const [items, setItems] = useState<Mistake[] | null>(null);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    setError(null);
    try {
      const { data } = await api.get<Mistake[]>('/mistakes');
      // earliest due date first puts everything already due on top
      setItems([...data].sort((a, b) => serverTime(a.due_at) - serverTime(b.due_at)));
    } catch (err) {
      setError(apiError(err, 'The server did not answer. Check your connection.'));
    }
  }, []);

  useEffect(() => { void load(); }, [load]);

  const due = items?.filter(isDue).length ?? 0;

  return (
    <div className="min-h-screen bg-bg text-content">
      <AppNav />
      <main id="main" className="mx-auto max-w-4xl space-y-6 px-4 py-8 sm:px-6">
        <header>
          <h1 className="font-display text-3xl font-bold">Mistakes</h1>
          <p className="mt-1 text-sm text-muted">
            A question you miss comes back after 1, 3 and then 7 days.
            {items && items.length > 0 && ` ${due} due now, ${items.length} in total.`}
          </p>
        </header>
        {error ? (
          <EmptyState icon={<AlertTriangle />} title="Could not load your mistakes" description={error} action={<Button onClick={load}>Try again</Button>} />
        ) : !items ? (
          <Skeleton className="h-64 w-full" />
        ) : items.length === 0 ? (
          <EmptyState
            icon={<CheckCircle2 />}
            title="Nothing to review"
            description="Questions you miss in a lab or an exam are listed here."
            action={<Link to="/courses" className="text-sm text-primary underline">Open courses</Link>}
          />
        ) : (
          <ul className="divide-y divide-border rounded-xl border border-border bg-surface">
            {items.map((m) => (
              <MistakeRow key={m.id} mistake={m} onNote={(note) => setItems((all) => all && all.map((x) => (x.id === m.id ? { ...x, note } : x)))} />
            ))}
          </ul>
        )}
      </main>
    </div>
  );
}
