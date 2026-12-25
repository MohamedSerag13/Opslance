import { useRef } from 'react';
import { api } from '../../api/client';
import { apiError } from '../../lib/apiError';
import { useToast } from '../ui';
import type { CourseTickItem } from '../../pages/courses-types';

export interface TickChange {
  slug: string;
  week: number;
  day_index: number;
  tick: CourseTickItem['tick'];
  value: boolean;
}

/** Saves a tick: `show` puts it on screen at once, and takes it back when saving fails. */
export function useTickSaver() {
  const { toast } = useToast();
  const queue = useRef<Promise<unknown>>(Promise.resolve());
  const saving = useRef(new Set<string>());

  return ({ slug, ...change }: TickChange, show: (value: boolean) => void) => {
    const key = `${slug}:${change.week}:${change.day_index}:${change.tick}`;
    // a second click while the first is on its way: the box is not disabled, because that would drop the keyboard focus
    if (saving.current.has(key)) return;
    saving.current.add(key);
    show(change.value);
    // one after another: two first ticks of a day sent together would both insert the row of that day
    queue.current = queue.current
      .then(() => api.post(`/courses/${slug}/progress`, change))
      .catch((err) => {
        show(!change.value);
        toast(apiError(err, 'Could not save your tick. Check your connection and try again.'), 'error');
      })
      .finally(() => saving.current.delete(key));
  };
}
