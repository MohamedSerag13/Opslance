import type { Attempt, Question, RawAttempt, RawQuestion } from './types';

/** v2 checkers print one line: "PASS: text" or "FAIL: text". */
export const checksFromOutput = (output: string | null | undefined) => {
  const m = output?.match(/^(PASS|FAIL): (.*)$/s);
  return m ? [{ name: m[2], passed: m[1] === 'PASS' }] : [];
};

function toQuestion(q: RawQuestion, hideResults: boolean): Question {
  const v3 = q.prompt_md !== undefined;
  const v2Prompt = [q.prompt, q.description, q.context].filter(Boolean).join('\n\n');
  return {
    id: q.id,
    order: q.order,
    domain: q.domain,
    weight: q.weight,
    hints_total: q.hints_total,
    flagged: q.flagged,
    v3,
    title: q.title || (q.prompt ?? '').split('\n')[0] || `Question ${q.order}`,
    prompt: q.prompt_md ?? v2Prompt,
    topics: q.topics ?? [],
    difficulty: q.difficulty ?? null,
    minutes: q.minutes ?? q.time_target_minutes ?? null,
    disruptive: q.disruptive ?? false,
    docs: q.docs ?? [],
    solution_viewed: q.solution_viewed ?? false,
    solution: q.solution_md ?? q.solution ?? null,
    explanation: q.explanation ?? null,
    checked_at: null,
    ...(hideResults
      ? { status: q.status === 'unanswered' ? 'unanswered' : 'answered', checks: [], hints: [] }
      : { status: q.status, checks: q.checks ?? checksFromOutput(q.last_output), hints: q.hints ?? [] }),
  };
}

/** API attempt to UI attempt. Results of a running exam are dropped here, so no component can show them. */
export function toAttempt(raw: RawAttempt): Attempt {
  const hideResults = raw.mode === 'exam' && raw.status === 'active';
  const { remaining_seconds, questions, ...rest } = raw;
  return {
    ...rest,
    score_earned: hideResults ? 0 : raw.score_earned,
    domain_breakdown: hideResults ? [] : raw.domain_breakdown,
    deadline: hideResults && remaining_seconds !== null
      ? Date.now() + remaining_seconds * 1000
      : null,
    questions: questions.map((q) => toQuestion(q, hideResults)),
  };
}

export const percent = (part: number, whole: number) => (whole > 0 ? Math.round((part / whole) * 100) : 0);

/** The topics with the largest share of questions not passed. v2 labs have no topics, so their domain is used. */
export function weakestTopics(questions: Question[], limit = 3) {
  const topics = new Map<string, { topic: string; missed: number; total: number; firstMissed: string }>();
  for (const q of questions) {
    for (const topic of q.topics.length ? q.topics : [q.domain]) {
      const t = topics.get(topic) ?? { topic, missed: 0, total: 0, firstMissed: '' };
      t.total += 1;
      if (q.status !== 'passed') {
        t.missed += 1;
        t.firstMissed ||= q.id;
      }
      topics.set(topic, t);
    }
  }
  return [...topics.values()]
    .filter((t) => t.missed > 0)
    .sort((a, b) => b.missed / b.total - a.missed / a.total || b.missed - a.missed)
    .slice(0, limit);
}
