import type { RawAttempt, RawQuestion } from '../src/components/runner/types';

/** Payloads shaped like docs/v3/API.md, shared by the unit tests and the mocked browser test. */

export const LAB = { id: 'cka-14-kustomize-basics', title: 'Kustomize Basics', module: 'CKA section 14', scenario: 'Section lab' };

const PROMPT = `The \`parcel\` team keeps two plain manifests in \`/home/candidate/q01/base\`: a Deployment named
\`tracker\` and a Service named \`tracker\`. They apply each file by hand and often forget one.

Make the directory a Kustomize base that includes both manifests, then deploy the base to the
namespace \`parcel-q01\`, which already exists.

\`\`\`bash
kubectl config use-context kind-lab
\`\`\`

Do not change \`deployment.yaml\` or \`service.yaml\`. The Deployment must become available.`;

const SOLUTION = '## Fastest method\n\n```bash\ncd /home/candidate/q01/base\nkubectl apply -k . -n parcel-q01\n```';

export const CHECKS = [
  { name: 'Base lists both manifests', passed: true, expected: 'deployment.yaml service.yaml', actual: 'deployment.yaml service.yaml', message: '' },
  { name: 'Deployment tracker is available', passed: false, expected: '2 available replicas', actual: '0', message: 'Look at the events of the pods in parcel-q01.' },
];

const TITLES = [
  'Turn loose manifests into a base', 'Set one namespace for every resource', 'Add a common label without touching selectors',
  'Change an image tag in an overlay', 'Generate a ConfigMap from a file', 'Patch the replica count for production',
  'Find why an overlay does not build', 'Remove a container with a strategic merge patch',
];

export const question = (order: number, over: Partial<RawQuestion> = {}): RawQuestion => ({
  id: `q${String(order).padStart(2, '0')}`,
  order,
  title: TITLES[(order - 1) % TITLES.length],
  domain: order % 2 ? 'Cluster Architecture, Installation & Configuration' : 'Workloads & Scheduling',
  topics: [['kustomize', 'resources'], ['overlays'], ['patches'], ['generators']][order % 4],
  difficulty: 'easy',
  weight: 5,
  minutes: 4,
  disruptive: false,
  docs: ['https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/'],
  prompt_md: PROMPT,
  hints_total: 3,
  hints: [],
  flagged: false,
  status: 'unanswered',
  solution_viewed: false,
  checks: [],
  ...over,
});

export const attempt = (over: Partial<RawAttempt> = {}): RawAttempt => ({
  id: 'att-1',
  mode: 'practice',
  status: 'active',
  current_index: 0,
  remaining_seconds: null,
  pass_mark: 66,
  score_earned: 0,
  score_total: 100,
  passed: null,
  domain_breakdown: [],
  questions: Array.from({ length: 20 }, (_, i) => question(i + 1)),
  ...over,
});

/** What GET returns after an exam: 13 of 20 passed. */
export const completedExam = (): RawAttempt => attempt({
  mode: 'exam',
  status: 'completed',
  score_earned: 65,
  passed: false,
  domain_breakdown: [
    { domain: 'Cluster Architecture, Installation & Configuration', earned: 30, total: 50, questions: 10 },
    { domain: 'Workloads & Scheduling', earned: 35, total: 50, questions: 10 },
  ],
  questions: Array.from({ length: 20 }, (_, i) => question(i + 1, i % 3 === 1
    ? { status: 'failed', checks: CHECKS, solution_md: SOLUTION }
    : { status: 'passed', checks: [CHECKS[0]], solution_md: SOLUTION })),
});

const inDays = (n: number) => new Date(Date.now() + n * 86_400_000).toISOString();
const mistake = (id: string, title: string, due: number, note: string | null = null) => ({
  id, lab_id: LAB.id, lab_title: LAB.title, question_id: `q-${id}`, title,
  domain: 'Workloads & Scheduling', topics: ['overlays', 'patches'], note, missed_at: inDays(-3), due_at: inDays(due), step: 1,
});
export const MISTAKES = [
  mistake('later', 'Patch the replica count for production', 5),
  mistake('due', 'Find why an overlay does not build', -1, 'resources: takes directories too, not only files.'),
  mistake('soon', 'Generate a ConfigMap from a file', 2),
  mistake('overdue', 'Change an image tag in an overlay', -4),
];

export const READINESS = {
  percent: 41.5,
  domains: [
    { domain: 'Troubleshooting', weight: 30, percent: 20, solved: 12, total: 60 },
    { domain: 'Cluster Architecture, Installation & Configuration', weight: 25, percent: 60, solved: 60, total: 100 },
    { domain: 'Services & Networking', weight: 20, percent: 45, solved: 27, total: 60 },
    { domain: 'Workloads & Scheduling', weight: 15, percent: 55, solved: 44, total: 80 },
    { domain: 'Storage', weight: 10, percent: 35, solved: 14, total: 40 },
  ],
  sections: [{ lab_id: LAB.id, title: LAB.title, solved: 12, total: 20 }],
  formula: 'Readiness = sum of domain percent x CKA domain weight. Domain percent = questions solved without viewing the solution / questions in the domain.',
};
