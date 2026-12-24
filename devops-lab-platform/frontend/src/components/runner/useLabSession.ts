import { useCallback, useEffect, useState } from 'react';
import { api } from '../../api/client';
import { apiError, apiStatus } from '../../lib/apiError';
import type { LabSession } from './types';

const STARTING_POLL_MS = 3000;
// the API allows 60 calls a minute per learner, so a running lab is asked about once a minute
const RUNNING_POLL_MS = 60000;

export const isStarting = (s: LabSession) =>
  s.stage !== 'failed' && (s.status === 'starting' || s.status === 'queued');

export function useLabSession(labId: string) {
  const [session, setSession] = useState<LabSession | null>(null);
  const [loading, setLoading] = useState(true);
  const [starting, setStarting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let alive = true;
    setSession(null);
    setLoading(true);
    api.get<LabSession>(`/sessions/active/${labId}`)
      .then((res) => { if (alive) setSession(res.data); })
      .catch((err) => {
        if (alive && apiStatus(err) !== 404) setError(apiError(err, 'Could not read the lab session. Reload the page.'));
      })
      .finally(() => { if (alive) setLoading(false); });
    return () => { alive = false; };
  }, [labId]);

  const id = session?.id;
  const running = session?.status === 'running';
  const polled = session !== null && (running || isStarting(session));

  const refresh = useCallback(async () => {
    if (!id) return;
    try {
      const res = await api.get<LabSession>(`/sessions/${id}`);
      // ignore the answer if the session was replaced or removed meanwhile
      setSession((s) => (s?.id === id ? res.data : s));
    } catch (err) {
      if (apiStatus(err) !== 404) return; // a network hiccup: ask again at the next poll
      setSession((s) => (s?.id === id ? null : s));
      setError('This lab environment has ended. Start a new one to continue.');
    }
  }, [id]);

  useEffect(() => {
    if (!polled) return;
    const timer = window.setInterval(refresh, running ? RUNNING_POLL_MS : STARTING_POLL_MS);
    return () => window.clearInterval(timer);
  }, [polled, running, refresh]);

  /** Deletes the environment. A session that is already gone counts as deleted. */
  const remove = async () => {
    if (!id) return;
    try {
      await api.delete(`/sessions/${id}`);
    } catch (err) {
      if (apiStatus(err) !== 404) throw err;
    }
    setSession(null);
  };

  /** Start, or start again: the API needs the old session deleted first. */
  const start = async () => {
    setStarting(true);
    setError(null);
    try {
      await remove();
      const res = await api.post<{ session_id: string; status: string }>('/sessions/', { lab_id: labId });
      setSession({ id: res.data.session_id, status: res.data.status });
    } catch (err) {
      setError(apiError(err, 'Could not start the lab. Check your connection and try again.'));
    } finally {
      setStarting(false);
    }
  };

  const extend = async () => {
    await api.post(`/sessions/${id}/extend`);
    await refresh();
  };

  return { session, running, loading, starting, error, start, remove, extend, refresh };
}
