import { ExternalLink } from 'lucide-react';

export default function DocLinks({ docs }: { docs: string[] }) {
  if (docs.length === 0) return null;
  return (
    <div>
      <h3 className="text-sm font-semibold">Documentation</h3>
      <ul className="mt-1 space-y-1">
        {docs.map((url) => (
          <li key={url}>
            <a href={url} target="_blank" rel="noopener noreferrer" className="inline-flex max-w-full items-center gap-1.5 text-sm text-primary hover:underline">
              <span className="min-w-0 break-all">{url.replace(/^https?:\/\//, '')}</span>
              <ExternalLink size={14} aria-hidden="true" className="shrink-0" />
            </a>
          </li>
        ))}
      </ul>
    </div>
  );
}
