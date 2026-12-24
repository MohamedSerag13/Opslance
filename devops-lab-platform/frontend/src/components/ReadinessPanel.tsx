import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { api } from '../api/client';
import { apiError } from '../lib/apiError';
import { Card, ProgressBar, Skeleton } from './ui';

interface Readiness {
  percent: number;
  domains: { domain: string; weight: number; percent: number; solved: number; total: number }[];
  sections: { lab_id: string; title: string; solved: number; total: number }[];
  formula: string;
}

/** CKA readiness with the formula the API used, so the number can be checked. */
export default function ReadinessPanel() {
  const [data, setData] = useState<Readiness | null>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let alive = true;
    api.get<Readiness>('/progress/readiness')
      .then((res) => { if (alive) setData(res.data); })
      .catch((err) => { if (alive) setError(apiError(err, 'Exam readiness could not be loaded. Reload the page to try again.')); });
    return () => { alive = false; };
  }, []);

  if (error) return <Card className="p-5"><p role="alert" className="text-sm text-muted">{error}</p></Card>;
  if (!data) return <Skeleton className="h-64 w-full" />;

  return (
    <section aria-labelledby="readiness-title">
      <Card className="p-5 text-sm sm:p-6">
        <div className="flex flex-wrap items-baseline justify-between gap-3">
          <h2 id="readiness-title" className="font-display text-xl font-bold text-content">CKA readiness</h2>
          <span className="font-display text-3xl font-bold tabular-nums text-content">{Math.round(data.percent)}%</span>
        </div>
        <p className="mt-1 text-muted">{data.formula}</p>

        <ul className="mt-4 space-y-3">
          {data.domains.map((d) => (
            <li key={d.domain} className="grid gap-x-4 gap-y-1.5 sm:grid-cols-[2fr_1fr_auto] sm:items-center">
              <span className="text-content">{d.domain} <span className="text-muted">({d.weight}% of the exam)</span></span>
              <ProgressBar value={d.percent} label={d.domain} />
              <span className="tabular-nums text-muted sm:w-40 sm:text-right">{Math.round(d.percent)}% · {d.solved} of {d.total}</span>
            </li>
          ))}
        </ul>

        {data.sections.length > 0 && (
          <details className="mt-5">
            <summary className="cursor-pointer font-semibold text-primary">Labs by section</summary>
            <ul className="mt-2 divide-y divide-border">
              {data.sections.map((s) => (
                <li key={s.lab_id} className="flex justify-between gap-4 py-2">
                  <Link to={`/labs/${s.lab_id}/run`} className="min-w-0 text-content hover:underline">{s.title}</Link>
                  <span className="shrink-0 tabular-nums text-muted">{s.solved} of {s.total}</span>
                </li>
              ))}
            </ul>
          </details>
        )}
      </Card>
    </section>
  );
}
