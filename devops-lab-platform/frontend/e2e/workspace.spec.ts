import { expect, Page, test } from '@playwright/test';
import { CHECKS, LAB, MISTAKES, READINESS, attempt, completedExam, question } from '../tests/fixtures';

/**
 * Lab workspace against a mocked API: needs no backend.
 * SHOTS=/some/dir also saves screenshots at 1440, 1024 and 360 px in both themes.
 */
const SHOTS = process.env.SHOTS;
const RUN = `/labs/${LAB.id}/run`;
const inMinutes = (m: number) => new Date(Date.now() + m * 60_000).toISOString();
const session = (over: object = {}) => ({
  id: 's1', status: 'running', stage: 'ready', error: null, expires_at: inMinutes(102), can_extend: true, ...over,
});

type Frame = { t: string; d?: string; cols?: number; rows?: number };

async function mock(page: Page, table: Record<string, unknown> = {}): Promise<Frame[]> {
  const frames: Frame[] = [];
  await page.addInitScript(() => {
    localStorage.setItem('auth-storage', JSON.stringify({
      state: { token: 't', refreshToken: 'r', mustResetPassword: false, user: { id: 'u', email: 'a@b.c', full_name: 'Test Learner', role: 'student' } },
      version: 0,
    }));
  });
  const answers: Record<string, unknown> = {
    [`GET /labs/${LAB.id}`]: LAB,
    [`GET /sessions/active/${LAB.id}`]: session(),
    'GET /sessions/s1': session(),
    'GET /sessions/s1/attempts/active': attempt(),
    'POST /ws/ticket': { ticket: 'one-time' },
    'GET /mistakes': MISTAKES,
    'GET /progress': { history: [], total_score: 0 },
    'GET /progress/dashboard': { summary: { total_points: 0, total_labs_completed: 0 }, tracks: [], activity: [], continue: [] },
    'GET /gamification/profile': { xp: 120, level: 2, current_streak: 1, longest_streak: 3 },
    'GET /progress/readiness': READINESS,
    ...table,
  };
  await page.route('**/api/**', (route) => {
    const req = route.request();
    const hit = answers[`${req.method()} ${new URL(req.url()).pathname.replace(/^\/api/, '')}`];
    return hit === undefined ? route.fulfill({ status: 404, json: { detail: 'not mocked' } }) : route.fulfill({ json: hit });
  });
  await page.routeWebSocket(/\/api\/ws\/terminal\//, (ws) => {
    ws.send('\u001b[32mcandidate@workstation\u001b[0m:\u001b[34m~\u001b[0m$ kubectl get pods -n parcel-q01\r\n'
      + 'NAME                       READY   STATUS             RESTARTS   AGE\r\n'
      + 'tracker-6c9f7d9d5b-x2lqp   0/1     \u001b[33mImagePullBackOff\u001b[0m   0          42s\r\n'
      + '\u001b[32mcandidate@workstation\u001b[0m:\u001b[34m~\u001b[0m$ ');
    ws.onMessage((m) => { frames.push(JSON.parse(String(m))); });
  });
  return frames;
}

async function shots(page: Page, name: string, widths = [1440, 1024]) {
  if (!SHOTS) return;
  for (const theme of ['dark', 'light']) {
    await page.evaluate((t) => document.documentElement.setAttribute('data-theme', t), theme);
    for (const width of widths) {
      await page.setViewportSize({ width, height: width < 500 ? 780 : 800 });
      await page.waitForTimeout(400);
      await page.screenshot({ path: `${SHOTS}/${name}-${width}-${theme}.png`, fullPage: width < 500 });
    }
  }
}

const noSidewaysScroll = async (page: Page) =>
  expect(await page.evaluate(() => document.documentElement.scrollWidth - innerWidth)).toBeLessThanOrEqual(0);

const checked = attempt({
  score_earned: 15,
  questions: attempt().questions.map((q, i) => (
    i === 0 ? { ...q, status: 'failed', checks: CHECKS, hints: [{ number: 1, title: 'Direction', content: 'Kustomize reads a directory that holds one specific file: `kustomization.yaml`.' }] }
      : i < 4 ? { ...q, status: 'passed' } : i === 5 ? { ...q, flagged: true } : q)),
});

test.describe('lab workspace (mocked API)', () => {
  test('practice: terminal protocol, resize, tabs, question list', async ({ page }) => {
    const frames = await mock(page, { 'GET /sessions/s1/attempts/active': checked });
    await page.goto(RUN);
    await expect(page.getByText('1 of 2 checks failed')).toBeVisible();
    await expect(page.getByText('Connected', { exact: true })).toBeVisible();
    await shots(page, 'practice');
    await page.setViewportSize({ width: 1440, height: 900 });

    const sizes = () => frames.filter((f) => f.t === 'r').map((f) => f.cols ?? 0);
    await expect.poll(() => sizes()[sizes().length - 1]).toBeGreaterThan(80); // settled at 1440 px
    const before = sizes()[sizes().length - 1];
    const bar = (await page.getByRole('separator').boundingBox())!;
    await page.mouse.move(bar.x + 3, 400);
    await page.mouse.down();
    await page.mouse.move(bar.x + 250, 400, { steps: 5 });
    await page.mouse.up();
    await expect.poll(() => sizes()[sizes().length - 1]).toBeLessThan(before - 10);

    // Tab and Escape belong to the shell; F6 leaves
    await page.locator('[data-terminal-active] textarea').focus();
    await page.keyboard.press('Escape');
    await page.keyboard.press('Tab');
    await page.keyboard.press('F6');
    expect(frames.filter((f) => f.t === 'i').map((f) => f.d)).toEqual(['\u001b', '\t']);
    await expect(page.locator('#question-panel')).toBeFocused();

    for (let i = 0; i < 3; i += 1) await page.getByRole('button', { name: 'New terminal' }).click();
    await expect(page.getByRole('tab')).toHaveCount(4);
    await expect(page.getByRole('button', { name: 'New terminal' })).toHaveCount(0);

    await page.getByRole('button', { name: /Question 1 of 20/ }).click();
    await expect(page.getByText('Flagged')).toBeVisible();
    await shots(page, 'questions');
  });

  test('exam: countdown and no results', async ({ page }) => {
    await mock(page, {
      'POST /sessions/s1/attempts/att-1/questions/q02/check': { recorded: true },
      'GET /sessions/s1/attempts/active': attempt({ mode: 'exam', remaining_seconds: 280, current_index: 1, questions: [question(1, { status: 'answered' }), question(2, { flagged: true, status: 'answered' }), ...attempt().questions.slice(2)] }),
    });
    await page.goto(RUN);
    await expect(page.getByRole('timer')).toHaveText(/^4:\d\d$/);
    await expect(page.getByRole('button', { name: /hint|solution/i })).toHaveCount(0);
    await page.setViewportSize({ width: 1024, height: 500 });
    await page.getByRole('button', { name: 'Submit answer' }).click();
    await expect(page.getByText(/graded when you finish/)).toBeInViewport({ ratio: 0.95 });
    await shots(page, 'exam');
  });

  test('mode picker and the end-lab dialog', async ({ page }) => {
    await mock(page, { 'GET /sessions/s1/attempts/active': undefined });
    await page.goto(RUN);
    await expect(page.getByText('How do you want to work?')).toBeVisible();
    const end = page.getByRole('button', { name: 'End lab' });
    await end.click();
    await expect(page.getByRole('dialog')).toContainText('Your history is kept');
    await shots(page, 'end-lab', [1024]);
    // focus stays in the dialog, then goes back to the button that opened it
    for (let i = 0; i < 5; i += 1) await page.keyboard.press('Tab');
    expect(await page.evaluate(() => Boolean(document.activeElement?.closest('[role=dialog]')))).toBe(true);
    await page.keyboard.press('Escape');
    await expect(end).toBeFocused();
    await shots(page, 'mode-picker', [1024]);
  });

  test('start-up stages and failure', async ({ page }) => {
    await mock(page, { [`GET /sessions/active/${LAB.id}`]: session({ status: 'starting', stage: 'control_plane' }), 'GET /sessions/s1': session({ status: 'starting', stage: 'failed', error: 'Node node01 did not join the cluster.' }) });
    await page.goto(RUN);
    await expect(page.getByText('Starting the control plane')).toBeVisible();
    await shots(page, 'starting', [1024]);
    await expect(page.getByRole('alert')).toContainText('node01', { timeout: 10_000 });
    await expect(page.getByRole('button', { name: 'Try again' })).toBeVisible();
    await shots(page, 'failed', [1024]);
  });

  test('review, mistakes and readiness fit a phone', async ({ page }) => {
    await mock(page, { 'GET /sessions/s1/attempts/att-1': completedExam() });
    const all = [1440, 1024, 360];
    await page.goto(`${RUN}?attempt=att-1`);
    await page.locator('summary').nth(1).click();
    await expect(page.getByText('Weakest topics')).toBeVisible();
    await shots(page, 'review', all);
    await page.setViewportSize({ width: 360, height: 780 });
    await noSidewaysScroll(page);

    await page.goto('/mistakes');
    await expect(page.getByRole('link', { name: /^Practise/ })).toHaveCount(4);
    for (const width of [1024, 360]) {
      await page.setViewportSize({ width, height: 780 });
      await noSidewaysScroll(page);
    }
    await shots(page, 'mistakes', all);

    await page.setViewportSize({ width: 360, height: 780 });
    await page.goto('/progress');
    await expect(page.getByText('CKA readiness')).toBeVisible();
    await noSidewaysScroll(page);
    await shots(page, 'progress', all);
  });
});
