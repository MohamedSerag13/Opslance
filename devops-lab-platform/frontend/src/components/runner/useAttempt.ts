import { useCallback, useEffect, useRef, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { api } from '../../api/client';
import { apiError, apiStatus } from '../../lib/apiError';
import { useToast } from '../ui';
import { checksFromOutput, toAttempt } from './model';
import type { Attempt, Hint, Mode, Question, RawAttempt, SubCheck } from './types';

interface CheckResponse {
  recorded?: boolean;
  passed?: boolean | null;
  checks?: SubCheck[];
  output?: string;
  message?: string;
  score_earned?: number;
}

/**
 * Attempt state and every action on it. URL parameters: `?attempt=` keeps a
 * result on screen after a refresh, `?q=` opens the lab at one question.
 */
export function useAttempt(sessionId: string | undefined, running: boolean) {
  const { toast } = useToast();
  const [params, setParams] = useSearchParams();
  const [attempt, setAttempt] = useState<Attempt | null>(null);
  const [loading, setLoading] = useState(false);
  const [loadError, setLoadError] = useState<string | null>(null);
  /** name of the latest action in progress */
  const [busy, setBusy] = useState<string | null>(null);
  const resultId = useRef(params.get('attempt'));
  const wantedQuestion = useRef(params.get('q'));

  const base = `/sessions/${sessionId}/attempts`;

  const fail = useCallback((err: unknown, fallback: string) => toast(apiError(err, fallback), 'error'), [toast]);

  const patchQuestion = (id: string, change: Partial<Question>) =>
    setAttempt((a) => a && { ...a, questions: a.questions.map((q) => (q.id === id ? { ...q, ...change } : q)) });

  /** Puts an attempt on screen, at the question the URL asked for if there is one. */
  const show = useCallback(async (raw: RawAttempt) => {
    const next = toAttempt(raw);
    if (next.status === 'active') {
      const wanted = next.questions.findIndex((q) => q.id === wantedQuestion.current);
      wantedQuestion.current = null;
      if (wanted >= 0) next.current_index = wanted;
      next.current_index = Math.min(next.current_index, next.questions.length - 1);
    }
    setAttempt(next);
    const current = next.questions[next.current_index];
    if (next.status === 'active' && current?.disruptive) {
      setBusy('open');
      try {
        await api.post(`${base}/${next.id}/questions/${current.id}/open`);
      } catch (err) {
        fail(err, 'Could not prepare this question. Use Reset question to try again.');
      } finally {
        setBusy(null);
      }
    }
  }, [base, fail]);

  const load = useCallback(async () => {
    if (!sessionId) return;
    setLoading(true);
    setLoadError(null);
    try {
      if (resultId.current) {
        const id = resultId.current;
        resultId.current = null;
        try {
          return await show((await api.get<RawAttempt>(`${base}/${id}`)).data);
        } catch {
          // that result belongs to an environment that is gone: carry on without it
        }
      }
      if (running) await show((await api.get<RawAttempt>(`${base}/active`)).data);
    } catch (err) {
      if (apiStatus(err) === 404) setAttempt(null);
      else setLoadError(apiError(err, 'Could not load your attempt.'));
    } finally {
      setLoading(false);
    }
  }, [sessionId, running, base, show]);

  useEffect(() => { void load(); }, [load]);

  /** Runs one action: marks it busy and reports a failure. */
  const act = async (name: string, fallback: string, action: () => Promise<void>) => {
    setBusy(name);
    try {
      await action();
    } catch (err) {
      fail(err, fallback);
    } finally {
      setBusy((b) => (b === name ? null : b)); // a later action may have taken over
    }
  };

  const questionUrl = (q: Question) => `${base}/${attempt?.id}/questions/${q.id}`;

  const refresh = async () => {
    if (!attempt) return;
    const res = await api.get<RawAttempt>(`${base}/${attempt.id}`);
    setAttempt(toAttempt(res.data));
    if (res.data.status === 'completed') setParams({ attempt: attempt.id }, { replace: true });
  };

  const begin = (mode: Mode) => act(mode, 'Could not start the attempt.', async () => {
    await show((await api.post<RawAttempt>(base, { mode })).data);
  });

  const goTo = (index: number) => {
    if (!attempt || !attempt.questions[index] || index === attempt.current_index) return;
    const from = attempt.questions[attempt.current_index];
    const to = attempt.questions[index];
    setAttempt({ ...attempt, current_index: index });
    // only remembers the position for the next visit, so a failure costs nothing
    api.patch(questionUrl(to), { current: true }).catch(() => {});
    if (from.disruptive || to.disruptive) {
      void act('open', 'Could not prepare this question. Use Reset question to try again.', async () => {
        await api.post(`${questionUrl(to)}/open`);
      });
    }
  };

  const toggleFlag = async (q: Question) => {
    patchQuestion(q.id, { flagged: !q.flagged });
    try {
      await api.patch(questionUrl(q), { flagged: !q.flagged });
    } catch (err) {
      patchQuestion(q.id, { flagged: q.flagged });
      fail(err, 'Could not save the flag.');
    }
  };

  const check = (q: Question) => act('check', 'The check could not run. The lab may have expired.', async () => {
    const { data } = await api.post<CheckResponse>(`${questionUrl(q)}/check`);
    if (attempt?.mode === 'exam') {
      patchQuestion(q.id, { status: 'answered', checked_at: Date.now() });
      return;
    }
    if (typeof data.passed !== 'boolean') {
      toast(data.message || 'The checker gave no result for this question.', 'error');
      return;
    }
    patchQuestion(q.id, {
      status: data.passed ? 'passed' : 'failed',
      checks: data.checks ?? checksFromOutput(data.output),
      checked_at: Date.now(),
    });
    setAttempt((a) => a && { ...a, score_earned: data.score_earned ?? a.score_earned });
  });

  const revealHint = (q: Question) => act('hint', 'Could not load the hint.', async () => {
    const { data } = await api.post<Hint>(`${questionUrl(q)}/hint`);
    const { number, title, content } = data;
    patchQuestion(q.id, { hints: [...q.hints, { number, title, content }] });
  });

  const viewSolution = (q: Question) => act('solution', 'Could not load the solution.', async () => {
    const { data } = await api.post<{ solution_md: string }>(`${questionUrl(q)}/solution`);
    patchQuestion(q.id, { solution: data.solution_md, solution_viewed: true });
  });

  const reset = (q: Question) => act('reset', 'Could not reset this question.', async () => {
    await api.post(`${questionUrl(q)}/reset`);
    await refresh();
    toast(`Question ${q.order} is back to its starting state.`, 'success');
  });

  const finish = () => act('finish', 'Could not finish the attempt. Nothing was lost, try again.', async () => {
    const { data } = await api.post<RawAttempt>(`${base}/${attempt?.id}/finish`);
    setAttempt(toAttempt(data));
    setParams({ attempt: data.id }, { replace: true });
  });

  /** New attempt with the questions not passed, at `questionId` if given. */
  const retry = (questionId?: string) => act('retry', 'Could not start the retry.', async () => {
    wantedQuestion.current = questionId ?? null;
    if (running) await show((await api.post<RawAttempt>(`${base}/${attempt?.id}/retry-failed`)).data);
    else setAttempt(null); // the environment is gone: the start screen comes first
    setParams({}, { replace: true });
  });

  return {
    attempt, loading, loadError, busy,
    load, refresh, begin, goTo, toggleFlag, check, revealHint, viewSolution, reset, finish, retry,
  };
}

export type AttemptActions = ReturnType<typeof useAttempt>;
