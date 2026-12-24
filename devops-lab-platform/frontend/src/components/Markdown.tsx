import React, { useMemo, useState } from 'react';
import { renderMarkdown } from '../lib/markdown';

/** Sanitised Markdown with working copy buttons. */
export default function Markdown({ source, className = '' }: { source: string; className?: string }) {
  const html = useMemo(() => ({ __html: renderMarkdown(source) }), [source]);
  const [status, setStatus] = useState('');

  const onClick = async (e: React.MouseEvent) => {
    const button = (e.target as Element).closest<HTMLElement>('[data-copy]');
    if (!button) return;
    const code = button.querySelector('code') ?? button.parentElement?.querySelector('code');
    try {
      await navigator.clipboard.writeText((code?.textContent ?? '').replace(/\n$/, ''));
      button.dataset.copied = '';
      setStatus('Copied');
    } catch {
      setStatus('Copy failed. Select the text and copy it yourself.');
    }
    window.setTimeout(() => {
      delete button.dataset.copied;
      setStatus('');
    }, 1500);
  };

  return (
    <div onClick={onClick}>
      <div className={`prose-courses ${className}`} dangerouslySetInnerHTML={html} />
      <span role="status" className="sr-only">{status}</span>
    </div>
  );
}
