import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { act, render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter, Route, Routes } from 'react-router-dom';
import LabRunner from '@/pages/LabRunner';
import Countdown from '@/components/runner/Countdown';
import SplitPane from '@/components/runner/SplitPane';
import { toAttempt, weakestTopics } from '@/components/runner/model';
import { ToastProvider } from '@/components/ui';
import { CHECKS, LAB, attempt, completedExam, question } from '../fixtures';

vi.mock('@/api/client', () => ({ api: { get: vi.fn(), post: vi.fn(), patch: vi.fn(), delete: vi.fn() } }));
vi.mock('@/components/Terminal', () => ({ default: () => <div>terminal</div> }));

import { api } from '@/api/client';
const http = api as unknown as Record<'get' | 'post' | 'patch' | 'delete', ReturnType<typeof vi.fn>>;

const httpError = (status: number, detail = '') =>
  Object.assign(new Error(String(status)), { isAxiosError: true, response: { status, data: { detail } } });

/** Answers calls from a table keyed "METHOD path"; anything else is a 404. A function is called each time. */
function serve(table: Record<string, unknown>) {
  for (const method of ['get', 'post', 'patch', 'delete'] as const) {
    http[method].mockImplementation(async (path: string) => {
      const hit = table[`${method.toUpperCase()} ${path}`];
      const data = typeof hit === 'function' ? hit() : hit;
      if (data === undefined) throw httpError(404);
      if (data instanceof Error) throw data;
      return { data };
    });
  }
}

const RUNNING = { id: 's1', status: 'running', stage: 'ready', error: null, expires_at: null, can_extend: false };
const A = '/sessions/s1/attempts';
const boot = (extra: Record<string, unknown> = {}) => ({
  [`GET /labs/${LAB.id}`]: LAB,
  [`GET /sessions/active/${LAB.id}`]: RUNNING,
  [`PATCH ${A}/att-1/questions/q02`]: {},
  ...extra,
});

const open = (search = '') => render(
  <ToastProvider>
    <MemoryRouter initialEntries={[`/labs/${LAB.id}/run${search}`]}>
      <Routes>
        <Route path="/labs/:id/run" element={<LabRunner />} />
        <Route path="/dashboard" element={<p>dashboard page</p>} />
      </Routes>
    </MemoryRouter>
  </ToastProvider>,
);

beforeEach(() => { Object.values(http).forEach((m) => m.mockReset()); });
afterEach(() => { vi.useRealTimers(); });

describe('practice mode', () => {
  it('shows each sub-check with expected, actual and the message', async () => {
    serve(boot({
      [`GET ${A}/active`]: attempt(),
      [`POST ${A}/att-1/questions/q01/check`]: { passed: false, checks: CHECKS, score_earned: 0, score_total: 100 },
    }));
    open();
    await userEvent.click(await screen.findByRole('button', { name: 'Check' }));
    expect(await screen.findByText('1 of 2 checks failed')).toBeInTheDocument();
    const row = screen.getByText('Deployment tracker is available').closest('li')!;
    expect(row).toHaveTextContent('Failed:');
    expect(row).toHaveTextContent('expected 2 available replicas');
    expect(row).toHaveTextContent('actual 0');
    expect(row).toHaveTextContent('Look at the events of the pods');
    expect(row.closest('[role="status"]')).not.toBeNull();
  });

  it('says that viewing the solution is recorded before asking for it', async () => {
    const path = `${A}/att-1/questions/q01/solution`;
    serve(boot({ [`GET ${A}/active`]: attempt(), [`POST ${path}`]: { solution_md: 'Run the **command**.' } }));
    open();
    await userEvent.click(await screen.findByRole('button', { name: 'Show solution' }));
    const dialog = screen.getByRole('dialog');
    expect(dialog).toHaveTextContent('This is recorded');
    expect(http.post).not.toHaveBeenCalled();
    await userEvent.click(within(dialog).getByRole('button', { name: 'Show solution' }));
    expect(await screen.findByText('command')).toBeInTheDocument();
  });

  it('resets a question only after a confirmation', async () => {
    const path = `${A}/att-1/questions/q01/reset`;
    serve(boot({ [`GET ${A}/active`]: attempt(), [`GET ${A}/att-1`]: attempt(), [`POST ${path}`]: { ok: true } }));
    open();
    await userEvent.click(await screen.findByRole('button', { name: 'Reset question' }));
    expect(http.post).not.toHaveBeenCalled();
    await userEvent.click(within(screen.getByRole('dialog')).getByRole('button', { name: 'Reset question' }));
    await waitFor(() => expect(http.post).toHaveBeenCalledWith(path));
  });

  it('opens a disruptive question on arrival and again when leaving it', async () => {
    const base = attempt({ questions: [question(1), question(2, { disruptive: true }), question(3)] });
    serve(boot({
      [`GET ${A}/active`]: base,
      [`POST ${A}/att-1/questions/q02/open`]: { ok: true },
      [`POST ${A}/att-1/questions/q03/open`]: { ok: true },
    }));
    open();
    await userEvent.click(await screen.findByRole('button', { name: 'Next question' }));
    await waitFor(() => expect(http.post).toHaveBeenLastCalledWith(`${A}/att-1/questions/q02/open`));
    await waitFor(() => expect(screen.getByRole('button', { name: 'Next question' })).toBeEnabled());
    await userEvent.click(screen.getByRole('button', { name: 'Next question' }));
    await waitFor(() => expect(http.post).toHaveBeenLastCalledWith(`${A}/att-1/questions/q03/open`));
  });

  it('starts at the question named in the URL', async () => {
    serve(boot({ [`GET ${A}/active`]: attempt() }));
    open('?q=q05');
    expect(await screen.findByText('Question 5 of 20')).toBeInTheDocument();
  });

  it('plays schema v2 labs: plain prompt, one-line result, no reset', async () => {
    const v2 = question(1, { title: undefined, prompt_md: undefined, checks: undefined, prompt: 'Fix nginx\nIt must <b>listen</b> on 80.' });
    serve(boot({
      [`GET ${A}/active`]: attempt({ questions: [v2] }),
      [`POST ${A}/att-1/questions/q01/check`]: { mapped: true, passed: false, output: 'FAIL: nginx listens on 80', score_earned: 0 },
    }));
    open();
    expect(await screen.findByText(/It must <b>listen<\/b> on 80/)).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Reset question' })).toBeNull();
    await userEvent.click(screen.getByRole('button', { name: 'Check' }));
    expect(await screen.findByText('nginx listens on 80')).toBeInTheDocument();
  });
});

describe('exam mode', () => {
  // a v2 backend still sends results during an exam, so the UI must drop them itself
  const leaky = () => attempt({
    mode: 'exam', remaining_seconds: 3600, score_earned: 5,
    questions: [question(1, { status: 'failed', checks: CHECKS, hints: [{ number: 1, title: null, content: 'secret hint' }] }), question(2)],
  });

  it('drops results and hints from the model', () => {
    const a = toAttempt(leaky());
    expect(a.questions[0]).toMatchObject({ status: 'answered', checks: [], hints: [] });
    expect(a.score_earned).toBe(0);
    expect(a.questions[1].status).toBe('unanswered');
  });

  it('shows no result, hint or solution until the exam is finished', async () => {
    serve(boot({
      [`GET ${A}/active`]: leaky(),
      [`POST ${A}/att-1/questions/q02/check`]: { recorded: true, passed: false, checks: CHECKS },
      [`POST ${A}/att-1/finish`]: completedExam(),
    }));
    open();
    await userEvent.click(await screen.findByRole('button', { name: 'Next question' }));
    await userEvent.click(screen.getByRole('button', { name: 'Submit answer' }));
    expect(await screen.findByText(/it is graded when you finish/)).toBeInTheDocument();
    for (const text of [/checks failed/, /Not passed/, /secret hint/]) expect(screen.queryByText(text)).toBeNull();
    for (const name of [/hint/i, /solution/i]) expect(screen.queryByRole('button', { name })).toBeNull();
    expect(screen.getByRole('link', { name: /Kubernetes docs/ })).toHaveAttribute('href', 'https://kubernetes.io/docs/');

    await userEvent.click(screen.getByRole('button', { name: 'Finish exam' }));
    await userEvent.click(within(screen.getByRole('dialog')).getByRole('button', { name: 'Finish and grade' }));
    expect(await screen.findByText('Below the pass mark')).toBeInTheDocument();
    expect(screen.getByText(/pass mark 66%/)).toBeInTheDocument();
    expect(screen.getByRole('progressbar', { name: 'Workloads & Scheduling' })).toHaveAttribute('aria-valuenow', '70');
  });

  it('retries from a weak topic at its first missed question', async () => {
    serve(boot({ [`GET ${A}/att-1`]: completedExam(), [`POST ${A}/att-1/retry-failed`]: attempt({ questions: [question(2), question(5), question(8)] }) }));
    open('?attempt=att-1');
    const [weakest] = weakestTopics(toAttempt(completedExam()).questions);
    await userEvent.click(await screen.findByRole('button', { name: `Retry ${weakest.topic}` }));
    const position = ['q02', 'q05', 'q08'].indexOf(weakest.firstMissed) + 1;
    expect(await screen.findByText(`Question ${position} of 3`)).toBeInTheDocument();
  });

  it('warns once per threshold and keeps asking at zero', () => {
    vi.useFakeTimers();
    const onExpire = vi.fn();
    render(<Countdown label="Exam" deadline={Date.now() + 301_000} onExpire={onExpire} />);
    expect(screen.getByRole('status')).toHaveTextContent('Exam: 15 minutes left.');
    act(() => { vi.advanceTimersByTime(2000); });
    expect(screen.getByRole('status')).toHaveTextContent('Exam: 5 minutes left.');
    act(() => { vi.advanceTimersByTime(299_000); });
    expect(onExpire).toHaveBeenCalledTimes(1);
    act(() => { vi.advanceTimersByTime(5000); });
    expect(onExpire).toHaveBeenCalledTimes(2);
  });
});

describe('weakestTopics', () => {
  it('ranks by share missed and leaves out topics without a miss', () => {
    const qs = toAttempt(attempt({ mode: 'practice', questions: [
      question(1, { topics: ['a'], status: 'failed' }), question(2, { topics: ['a', 'b'], status: 'passed' }),
      question(3, { topics: ['c'], status: 'failed' }), question(4, { topics: ['b'], status: 'passed' }),
    ] })).questions;
    expect(weakestTopics(qs).map((t) => t.topic)).toEqual(['c', 'a']);
  });
});

describe('start-up', () => {
  const session = (over: object) => ({ id: 's1', status: 'starting', stage: 'queued', error: null, ...over });

  it('follows the real stages, then opens the lab', async () => {
    vi.useFakeTimers({ shouldAdvanceTime: true });
    let now: object = session({ stage: 'creating_nodes' });
    serve(boot({ [`GET /sessions/active/${LAB.id}`]: () => now, 'GET /sessions/s1': () => now }));
    open();
    const current = async (label: string) => waitFor(() => expect(screen.getByText(label)).toHaveAttribute('aria-current', 'step'));
    await current('Creating nodes');
    now = session({ stage: 'preparing_questions' });
    await act(() => vi.advanceTimersByTimeAsync(3000));
    await current('Preparing the questions');
    now = RUNNING;
    await act(() => vi.advanceTimersByTimeAsync(3000));
    expect(await screen.findByText('How do you want to work?')).toBeInTheDocument();
  });

  it('shows the error and retries with DELETE, then POST', async () => {
    serve(boot({
      [`GET /sessions/active/${LAB.id}`]: session({ stage: 'failed', error: 'Node node01 did not join.' }),
      'DELETE /sessions/s1': {},
      'POST /sessions/': { session_id: 's2', status: 'starting' },
    }));
    open();
    expect(await screen.findByRole('alert')).toHaveTextContent('Node node01 did not join.');
    await userEvent.click(screen.getByRole('button', { name: 'Try again' }));
    await waitFor(() => expect(http.post).toHaveBeenCalledWith('/sessions/', { lab_id: LAB.id }));
    expect(http.delete).toHaveBeenCalledWith('/sessions/s1');
    expect(http.delete.mock.invocationCallOrder[0]).toBeLessThan(http.post.mock.invocationCallOrder[0]);
    expect(await screen.findByText('Starting your environment')).toBeInTheDocument();
  });

  it('stops polling when the page is left', async () => {
    vi.useFakeTimers({ shouldAdvanceTime: true });
    serve(boot({ [`GET /sessions/active/${LAB.id}`]: session({}), 'GET /sessions/s1': session({}) }));
    const { unmount } = open();
    await screen.findByText('Waiting for a free slot');
    unmount();
    const calls = http.get.mock.calls.length;
    await vi.advanceTimersByTimeAsync(20_000);
    expect(http.get.mock.calls.length).toBe(calls);
  });
});

describe('ending a lab', () => {
  it('says what is deleted and what is kept, and stays when the delete fails', async () => {
    let failing = true;
    serve(boot({ [`GET ${A}/active`]: attempt(), 'DELETE /sessions/s1': () => (failing ? httpError(500) : {}) }));
    open();
    await screen.findByText('Question 1 of 20');
    const endLab = async () => {
      await userEvent.click(screen.getByRole('button', { name: 'End lab' }));
      const dialog = screen.getByRole('dialog');
      expect(dialog).toHaveTextContent('Your cluster is deleted');
      expect(dialog).toHaveTextContent('Your history is kept');
      await userEvent.click(within(dialog).getByRole('button', { name: 'Delete environment' }));
    };
    await endLab();
    expect(await screen.findByText(/It is still running/)).toBeInTheDocument();
    failing = false;
    await endLab();
    expect(await screen.findByText('dashboard page')).toBeInTheDocument();
  });
});

describe('SplitPane', () => {
  it('resizes with the keyboard, stays in range and remembers the size', async () => {
    const { unmount } = render(<SplitPane left="l" right="r" />);
    screen.getByRole('separator').focus();
    await userEvent.keyboard('{ArrowRight}');
    expect(screen.getByRole('separator')).toHaveAttribute('aria-valuenow', '42');
    await userEvent.keyboard('{End}{ArrowRight}');
    expect(screen.getByRole('separator')).toHaveAttribute('aria-valuenow', '65');
    unmount();
    render(<SplitPane left="l" right="r" />);
    expect(screen.getByRole('separator')).toHaveAttribute('aria-valuenow', '65');
  });
});
