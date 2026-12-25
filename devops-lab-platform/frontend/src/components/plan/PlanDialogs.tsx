import React, { useId, useState } from 'react';
import { api } from '../../api/client';
import { apiError } from '../../lib/apiError';
import { Button, Input, Modal } from '../ui';
import { addDays, dayText, plural } from './dates';
import type { CourseDetail } from '../../pages/courses-types';

interface DialogProps {
  slug: string;
  onClose: () => void;
  /** the plan was changed on the server; gets the changed course and a sentence that says what happened */
  onDone: (course: CourseDetail, message: string) => void;
}

/** Stays open until the server has answered, so a refusal is read next to the choice that caused it. */
function PlanDialog({ title, action, valid = true, path, body, message, onClose, onDone, slug, children }: DialogProps & {
  title: string;
  action: string;
  valid?: boolean;
  path: 'shift' | 'catch-up';
  body: object;
  message: string;
  children: React.ReactNode;
}) {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const submit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!valid || busy) return;
    setBusy(true);
    setError(null);
    try {
      const res = await api.post<CourseDetail>(`/courses/${slug}/${path}`, body);
      onDone(res.data, message);
    } catch (err) {
      setError(apiError(err, 'The plan could not be changed. Check your connection and try again.'));
      setBusy(false);
    }
  };

  return (
    <Modal open onClose={onClose} title={title}>
      <form noValidate onSubmit={submit} className="space-y-4 text-sm text-content">
        {children}
        {error && <p role="alert" className="rounded-lg border border-danger/50 bg-danger/10 p-3">{error}</p>}
        <div className="flex flex-wrap justify-end gap-3">
          <Button type="button" variant="secondary" onClick={onClose}>Cancel</Button>
          <Button type="submit" loading={busy} disabled={!valid}>{action}</Button>
        </div>
      </form>
    </Modal>
  );
}

const MAX_SHIFT = 60;

export function ShiftDialog({ lastDate, suggested, ...props }: DialogProps & { lastDate: string; suggested: number }) {
  const [text, setText] = useState(String(Math.min(suggested, MAX_SHIFT)));
  const previewId = useId();
  const days = Number(text);
  const valid = Number.isInteger(days) && days !== 0 && Math.abs(days) <= MAX_SHIFT;
  // shortcut: assumes that the last day of the plan is still open, replace when the API can preview a shift
  const newLast = valid ? dayText(addDays(lastDate, days)) : '';

  return (
    <PlanDialog
      {...props}
      title="Move the remaining days"
      action="Move the days"
      path="shift"
      valid={valid}
      body={{ days }}
      message={`The remaining days moved by ${plural(days, 'day')}. The plan now ends on ${newLast}.`}
    >
      <p>Every day that still has an open tick moves. Days that are done stay where they are.</p>
      <Input
        label="Number of days"
        type="number"
        inputMode="numeric"
        min={-MAX_SHIFT}
        max={MAX_SHIFT}
        value={text}
        aria-describedby={previewId}
        aria-invalid={!valid}
        onChange={(e) => setText(e.target.value)}
      />
      <p id={previewId} aria-live="polite">
        {valid
          ? <>The plan ends on <strong>{newLast}</strong> instead of {dayText(lastDate)}.</>
          : `Choose 1 to ${MAX_SHIFT} days. A minus moves days back that you moved before, for example -1.`}
      </p>
    </PlanDialog>
  );
}

export function CatchUpDialog({ before, open, ...props }: DialogProps & { before: string; open: number }) {
  return (
    <PlanDialog
      {...props}
      title="Mark earlier days as done?"
      action="Mark as done"
      path="catch-up"
      body={{ before }}
      message={`${plural(open, 'earlier day')} marked as done.`}
    >
      <p>
        This ticks Course and Dumps on {plural(open, 'open day')} before {dayText(before)}. Use it for days that you
        studied somewhere else or want to skip.
      </p>
      <p>You can untick a day again in the full plan.</p>
    </PlanDialog>
  );
}
