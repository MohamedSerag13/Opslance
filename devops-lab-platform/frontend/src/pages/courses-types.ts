/** Shared types for the Courses feature — mirrors backend/routers/courses.py. */

export interface CourseSummary {
  id: string;
  slug: string;
  title: string;
  subtitle: string | null;
  author: string | null;
  difficulty: string;
  exam_domain: string | null;
  duration_weeks: number | null;
  hours_per_week: number | null;
  pass_mark: number | null;
  cover_color: string | null;
  tags: string[];
  weeks_count: number;
  enrollment_pct: number;
}

export interface CourseTickItem {
  tick: 'read' | 'course' | 'lab';
  text: string;
  /** dated courses: "Course" or "Dumps", and the planned time */
  label?: string;
  minutes?: number;
}

export interface DayLesson {
  folder: string;
  slug: string;
  title: string;
  minutes: number;
  done: boolean;
}

export interface DayLab {
  lab_id: string;
  title: string;
  questions: number;
  minutes: number;
  /** questions solved without the solution */
  solved: number;
  passed: boolean;
  /** "plan": needs a paid plan, "group": not open for the learner's group */
  locked: 'plan' | 'group' | null;
}

export interface CourseDay {
  day_index: number;
  label: string;
  type?: 'study' | 'lab_day' | 'review';
  items: CourseTickItem[];
  /** dated courses only; `date` is after this learner's shift, both are "YYYY-MM-DD" */
  date?: string;
  planned_date?: string;
  lessons?: DayLesson[];
  labs?: DayLab[];
}

export interface CourseWeek {
  week_number: number;
  title: string;
  dates: string | null;
  focus: string | null;
  exam_domain: string | null;
  gate: string | null;
  days: CourseDay[];
  items_total: number;
  items_done: number;
  /** Hands-on labs belonging to this week (matched server-side by lab id). */
  labs: WeekLab[];
}

export interface WeekLab {
  id: string;
  title: string;
  difficulty: string;
  estimated_minutes: number;
  points: number;
  module_title: string;
  /** Best passed score for the current student (null = not passed yet). */
  best_score: number | null;
}

export interface CourseDetail {
  id: string;
  slug: string;
  title: string;
  subtitle: string | null;
  description: string | null;
  author: string | null;
  published_at: string | null;
  difficulty: string;
  exam_domain: string | null;
  duration_weeks: number | null;
  hours_per_week: number | null;
  pass_mark: number | null;
  cover_color: string | null;
  tags: string[];
  weeks: CourseWeek[];
  ticks_total: number;
  ticks_done: number;
  enrollment_pct: number;
  /** every day has a date and exactly two ticks, `course` and `lab` */
  dated?: boolean;
  last_date?: string;
}

export interface DayTicks {
  read: boolean;
  course: boolean;
  lab: boolean;
}

/** "week:day_index" -> ticks, as returned by GET /api/courses/{slug}/progress. */
export type ProgressMap = Record<string, DayTicks>;

/** Resolve a day's ticks against the optimistic local map. */
export const ticksFor = (map: ProgressMap, week: number, dayIndex: number): DayTicks =>
  map[`${week}:${dayIndex}`] ?? { read: false, course: false, lab: false };

/** GET /api/plan/today; the answer is null when no dated course is active. */
export interface TodayPlan {
  slug: string;
  title: string;
  state: 'today' | 'behind' | 'ahead' | 'finished';
  day: (CourseDay & { date: string; week: number; ticks: Pick<DayTicks, 'course' | 'lab'> }) | null;
  /** days before today with an open tick */
  open_before: number;
  days_left: number;
  last_date: string;
}

export const lessonPath = (lesson: Pick<DayLesson, 'folder' | 'slug'>) => `/courses/cka/${lesson.folder}/${lesson.slug}`;

/** Section labs (cka-14-kustomize-basics) open inside the CKA course, playgrounds on their own page. */
export function labPath(id: string): string {
  if (/^cka-\d\d-/.test(id)) return `/courses/cka/${id.slice('cka-'.length)}/lab`;
  if (id.startsWith('playground-')) return `/playground/${id.slice('playground-'.length)}`;
  return `/labs/${id}/run`;
}

/** Token variable backing a cover_color name (falls back to primary). */
export const coverRgbVar = (coverColor: string | null): string => {
  switch (coverColor) {
    case 'success':
      return 'var(--c-success)';
    case 'warn':
      return 'var(--c-warn)';
    case 'accent':
      return 'var(--c-accent)';
    default:
      return 'var(--c-primary)';
  }
};
