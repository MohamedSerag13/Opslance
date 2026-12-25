// A learner's first run of lab 14 on the real stack. Prints one line per step, exits 1 on the first failure.
// Start the stack first, see ../../docker-compose.test.yml. Needs ADMIN_PASSWORD and Google Chrome.
import { chromium } from '@playwright/test';
const BASE = 'http://127.0.0.1:8088', LAB = 'cka-14-kustomize-basics';
const t0 = Date.now(), log = (m) => console.log(`${((Date.now() - t0) / 1000).toFixed(0).padStart(4)}s ${m}`);
const api = async (path, { method = 'GET', token, body } = {}) => {
  const r = await fetch(`${BASE}/api${path}`, { method, headers: { 'Content-Type': 'application/json', ...(token && { Authorization: `Bearer ${token}` }) }, body: body && JSON.stringify(body) });
  const j = await r.json().catch(() => null);
  if (!r.ok) throw new Error(`${method} ${path} ${r.status} ${JSON.stringify(j)}`);
  return j;
};
const email = `live-${Date.now()}@opslance.local`, pw = 'LiveTest-2026!';
const admin = (await api('/auth/login', { method: 'POST', body: { email: 'admin@opslance.local', password: process.env.ADMIN_PASSWORD } })).access_token;
const [group] = await api('/admin/groups', { token: admin });
const st = await api('/admin/students', { method: 'POST', token: admin, body: { full_name: 'Live Learner', email, group_id: group.id, password: 'Temp-2026-pass!' } });
await api(`/admin/students/${st.id}/plan`, { method: 'PATCH', token: admin, body: { plan: 'pro' } });
let tok = (await api('/auth/login', { method: 'POST', body: { email, password: 'Temp-2026-pass!' } })).access_token;
await api('/auth/reset-password', { method: 'PUT', token: tok, body: { new_password: pw, confirm_password: pw } });
log('admin created a pro learner; password changed');

const browser = await chromium.launch({ channel: 'chrome' });
const page = await browser.newPage({ viewport: { width: 1440, height: 900 } });
const errors = []; page.on('pageerror', (e) => errors.push(e.message));
page.on('response', (r) => { if (r.status() >= 500) errors.push(`${r.status()} ${r.url()}`); });
let sockets = 0; page.on('websocket', () => { sockets++; });
const shot = (n) => page.screenshot({ path: new URL(`../test-results/live/${n}.png`, import.meta.url).pathname });
const must = (ok, what) => { if (!ok) throw new Error(what); log(`ok   ${what}`); };
const screen = () => page.evaluate(() => [...document.querySelectorAll('[data-terminal-active] .xterm-rows > div')].map((d) => d.textContent).join('\n'));
const type = async (cmd, expected, ms = 60000) => {
  await page.locator('[data-terminal-active] .xterm-screen').click();
  await page.keyboard.type(cmd + '\n', { delay: 5 });
  const end = Date.now() + ms;
  while (Date.now() < end) { if (expected.test(await screen())) return true; await page.waitForTimeout(500); }
  throw new Error(`terminal never showed ${expected} after: ${cmd}\n${await screen()}`);
};
try {
  await page.goto(`${BASE}/login`);
  await page.getByLabel('Email address').fill(email);
  await page.getByRole('textbox', { name: 'Password' }).fill(pw);
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL('**/dashboard'); log('signed in');
  await page.goto(`${BASE}/labs/${LAB}/run`);
  let seen = '', start = Date.now();
  await page.getByRole('button', { name: 'Start lab' }).click();
  while (!(await page.getByText('How do you want to work?').isVisible())) {
    if (Date.now() - start > 40 * 60000) throw new Error('lab did not start in 40 minutes');
    const now = (await page.locator('[aria-current=step]').textContent({ timeout: 500 }).catch(() => '')) + ' ' + (await page.getByRole('alert').first().textContent({ timeout: 500 }).catch(() => ''));
    if (now.trim() && now !== seen) { seen = now; log(`stage: ${now.trim()}`); await shot(`stage-${now.trim().slice(0, 12).replace(/\W/g, '')}`); }
    const again = page.getByRole('button', { name: 'Try again' });
    if (await again.isVisible().catch(() => false)) { await page.waitForTimeout(20000); if (await again.isVisible().catch(() => false)) { await again.click(); start = Date.now(); } }
    await page.waitForTimeout(500);
  }
  log(`lab ready ${((Date.now() - start) / 1000).toFixed(0)}s after the last start click`);
  await page.getByRole('button', { name: /^Practice/ }).click();
  await page.getByText('Turn loose manifests into a base').first().waitFor();
  await page.getByText('Connected', { exact: true }).waitFor(); log('question 1 and terminal are open');
  await page.getByRole('button', { name: 'Check', exact: true }).click();
  await page.getByText('Check that kustomization.yaml exists').waitFor({ timeout: 60000 }); must(true, 'untouched question fails with a specific reason'); await shot('fail');
  await type('id -un; kubectl get nodes', /controlplane\s+Ready/);
  const opened = sockets; await page.waitForTimeout(70000);
  must(sockets === opened && await page.getByText('Connected', { exact: true }).isVisible(), 'terminal stays connected through a quiet 70 s');
  await type('ls /check.sh /root/q02; echo rc=$?', /rc=2/); must(true, 'checks and grader files are not reachable');
  await type("cd ~/q01/base && printf 'resources:\\n- deployment.yaml\\n- service.yaml\\n' > kustomization.yaml && kubectl apply -k . -n parcel-q01", /service\/tracker created/);
  await type('clear; echo cols=$(tput cols)', /cols=\d+/);
  const before = +(await screen()).match(/cols=(\d+)/)[1];
  await page.setViewportSize({ width: 1100, height: 700 }); await page.waitForTimeout(1500);
  await type('clear; echo now=$(tput cols)', /now=\d+/);
  const after = +(await screen()).match(/now=(\d+)/)[1]; must(after < before, `terminal size follows the window (${before} to ${after} columns)`);
  await page.setViewportSize({ width: 1440, height: 900 });
  await type('clear; echo keep-this-line', /keep-this-line\s*\n.*\$/);
  await page.reload(); const r0 = Date.now();
  while (Date.now() - r0 < 10000 && !/keep-this-line/.test(await screen())) await page.waitForTimeout(200);
  must(/keep-this-line/.test(await screen()), `terminal screen is back ${((Date.now() - r0) / 1000).toFixed(1)}s after a page refresh`);
  await page.getByRole('button', { name: 'Check', exact: true }).click();
  await page.getByText(/\b1 of 20 passed/).first().waitFor({ timeout: 60000 }); must(true, 'solved question passes'); await shot('pass');
  await page.getByRole('button', { name: 'Finish', exact: true }).click();
  await page.getByRole('button', { name: 'Finish and grade' }).click(); const f = Date.now();
  await page.getByText(/pass mark/i).first().waitFor({ timeout: 240000 }); must(true, `finish graded 20 questions in ${((Date.now() - f) / 1000).toFixed(0)}s`); await shot('review');
  tok = (await api('/auth/login', { method: 'POST', body: { email, password: pw } })).access_token;
  const sid = (await api(`/sessions/active/${LAB}`, { token: tok })).id; await api(`/sessions/${sid}`, { method: 'DELETE', token: tok });
  const hist = await api('/attempts', { token: tok });
  must(hist.length === 1 && hist[0].score_earned === 4, `history kept after the session is deleted (score ${hist[0]?.score_earned})`);
  must(errors.length === 0, `no page errors or 5xx ${errors.join(' | ')}`);
  console.log('PASS');
} catch (e) { log(`FAIL ${e.message}`); console.log(errors); await shot('failure'); process.exitCode = 1; } finally {
  await browser.close();
  const t = (await api('/auth/login', { method: 'POST', body: { email, password: pw } })).access_token;
  const left = await api(`/sessions/active/${LAB}`, { token: t }).catch(() => null);
  if (left) { await api(`/sessions/${left.id}`, { method: 'DELETE', token: t }); log('environment removed'); }
}
