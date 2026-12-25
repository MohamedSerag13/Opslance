import { expect, test } from '@playwright/test';
const OUT = '/private/tmp/claude-501/s/103802665484/scratchpad/fe-today/before';
const day = (i: number, label: string) => ({ day_index: i, label, type: 'study', items: [{ tick: 'read', text: 'Ch 4' }, { tick: 'course', text: 'KodeKloud' }, { tick: 'lab', text: 'labs' }] });
test('before', async ({ page }) => {
  await page.addInitScript(() => localStorage.setItem('auth-storage', JSON.stringify({ state: { token: 't', refreshToken: 'r', mustResetPassword: false, user: { id: 'u', email: 'a@b.c', full_name: 'Test Learner', role: 'student' } }, version: 0 })));
  const mod = (n: number) => ({ module_number: n, module_title: `Module ${n}`, total_labs: 4, completed_labs: n === 1 ? 4 : 1, points: 100, next_lab: n === 1 ? undefined : { lab_id: `module-0${n}-x`, title: 'Lost in the Filesystem' } });
  const answers: Record<string, unknown> = {
    'GET /progress/dashboard': { summary: { total_labs_completed: 9, total_points: 900, current_streak: 4, completion_percentage: 10, subscription_tier: 'pro' },
      continue: [{ kind: 'attempt', lab_id: 'cka-w8', lab_title: 'Mock', module_number: 28, mode: 'exam', current_index: 3, question_count: 18, expires_at: new Date(Date.now() + 7e6).toISOString() }, { kind: 'next', lab_id: 'x', lab_title: 'Next lab', module_number: 3, difficulty: 'easy', estimated_minutes: 20, points: 100 }],
      tracks: [{ key: 'cka', kind: 'certification', title: 'CKA', tagline: 't', icon: '', accent: '', modules: Array.from({ length: 8 }, (_, i) => ({ module_number: 21 + i, module_title: `W${i}`, total_labs: 1, completed_labs: i < 2 ? 1 : 0, points: 100, labs: [{ lab_id: `cka-w${i + 1}`, title: `Week ${i + 1}`, status: i < 2 ? 'completed' : 'not_started', best_score: 80, points: 100, estimated_minutes: 60 }] })), total_labs: 8, completed_labs: 2, completion: 25 },
        { key: 'linux', kind: 'path', title: 'Linux Fundamentals Path', tagline: 't', icon: '', accent: '', modules: [1, 2, 3].map(mod), total_labs: 12, completed_labs: 6, completion: 50 }],
      activity: Array.from({ length: 84 }, (_, i) => ({ date: new Date(Date.UTC(2026, 9, 3 + i)).toISOString().slice(0, 10), labs_completed: i % 5 === 0 ? 2 : 0 })),
      leaderboard: { scope: 'group', total_students: 2, my_rank: 1, entries: [{ student_id: 'u', name: 'Test Learner', total_score: 900, labs_completed: 9, is_me: true, rank: 1 }] } },
    'GET /gamification/profile': { xp: 1240, level: 3, current_streak: 4, longest_streak: 6 },
    'GET /auth/me': {}, 'GET /settings/public': { announcement: 'Maintenance on Sunday.' },
    'GET /courses': [{ id: 'a', slug: 'cka-8-weeks', title: 'CKA in 8 Weeks', cover_color: 'primary', tags: [], enrollment_pct: 12 }],
    'GET /courses/cka-8-weeks': { id: 'a', slug: 'cka-8-weeks', title: 'CKA in 8 Weeks', subtitle: 'exam-ready', description: '## Plan\n\ntext', author: '@m', difficulty: 'advanced', exam_domain: 'CKA', duration_weeks: 8, hours_per_week: 14, pass_mark: 66, tags: ['k8s'], weeks: [{ week_number: 1, title: 'Foundations', dates: 'Oct 30', focus: 'f', exam_domain: 'CKA', gate: 'g', days: [day(0, 'Fri Oct 30'), day(1, 'Fri Dec 25')], items_total: 6, items_done: 0, labs: [{ id: 'cka-w1', title: 'W1 lab', difficulty: 'easy', estimated_minutes: 60, points: 100, module_title: 'm', best_score: null }] }], ticks_total: 6, ticks_done: 0, enrollment_pct: 0 },
    'GET /courses/cka-8-weeks/progress': { days: {} },
  };
  await page.route('**/api/**', (route) => {
    const hit = answers[`${route.request().method()} ${new URL(route.request().url()).pathname.replace(/^\/api/, '')}`];
    return hit === undefined ? route.fulfill({ status: 404, json: {} }) : route.fulfill({ json: hit });
  });
  for (const path of ['dashboard', 'courses/cka-8-weeks']) {
    await page.goto(`/${path}`);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await page.waitForTimeout(1500);
    for (const width of [1440, 360]) {
      await page.setViewportSize({ width, height: 900 });
      await page.waitForTimeout(500);
      await page.screenshot({ path: `${OUT}/${path.replace('/', '-')}-${width}.png`, fullPage: true });
    }
    await page.setViewportSize({ width: 1440, height: 900 });
  }
});
