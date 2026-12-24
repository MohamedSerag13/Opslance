/** Runner data. `RawAttempt` is what the API sends (docs/v3/API.md, plus schema v2 labs); `Attempt` is what the UI uses. */

export type Mode = 'practice' | 'exam';
export type QuestionStatus = 'unanswered' | 'answered' | 'passed' | 'failed';
export type Stage = 'queued' | 'creating_nodes' | 'control_plane' | 'preparing_questions' | 'ready' | 'failed';

export interface LabBrief {
  id: string;
  title: string;
  module: string;
  scenario?: string;
  symptoms?: string[];
  mission?: string;
}

export interface LabSession {
  id: string;
  status: string;
  stage?: Stage;
  error?: string | null;
  expires_at?: string | null;
  can_extend?: boolean;
}

export interface SubCheck {
  name: string;
  passed: boolean;
  expected?: string | null;
  actual?: string | null;
  message?: string | null;
}

export interface Hint {
  number: number;
  title: string | null;
  content: string;
}

interface QuestionBase {
  id: string;
  order: number;
  domain: string;
  weight: number;
  hints_total: number;
  flagged: boolean;
  status: QuestionStatus;
}

export interface RawQuestion extends QuestionBase {
  // schema v3
  title?: string | null;
  prompt_md?: string;
  topics?: string[];
  difficulty?: string;
  minutes?: number | null;
  disruptive?: boolean;
  docs?: string[];
  checks?: SubCheck[];
  solution_viewed?: boolean;
  solution_md?: string | null;
  // schema v2
  prompt?: string;
  description?: string | null;
  context?: string | null;
  time_target_minutes?: number | null;
  last_output?: string | null;
  solution?: string | null;
  explanation?: string | null;
  hints?: Hint[];
}

export interface Question extends QuestionBase {
  /** schema v3: Markdown prompt, per-question reset and solution */
  v3: boolean;
  title: string;
  /** Markdown for v3 labs, plain text for v2 labs */
  prompt: string;
  topics: string[];
  difficulty: string | null;
  minutes: number | null;
  disruptive: boolean;
  docs: string[];
  checks: SubCheck[];
  hints: Hint[];
  solution_viewed: boolean;
  solution: string | null;
  explanation: string | null;
  /** when this browser last ran the check */
  checked_at: number | null;
}

export interface DomainScore {
  domain: string;
  earned: number;
  total: number;
  questions: number;
}

interface AttemptBase {
  id: string;
  mode: Mode;
  status: 'active' | 'completed';
  current_index: number;
  pass_mark: number;
  score_earned: number;
  score_total: number;
  passed: boolean | null;
  domain_breakdown: DomainScore[];
}

export interface RawAttempt extends AttemptBase {
  remaining_seconds: number | null;
  questions: RawQuestion[];
}

export interface Attempt extends AttemptBase {
  /** local clock time at which an exam ends */
  deadline: number | null;
  questions: Question[];
}
