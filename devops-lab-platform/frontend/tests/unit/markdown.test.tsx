import { describe, expect, it, vi } from 'vitest';
import { fireEvent, render, screen } from '@testing-library/react';
import Markdown from '@/components/Markdown';
import { renderMarkdown } from '@/lib/markdown';

describe('renderMarkdown', () => {
  it('removes everything that can run or take input', () => {
    const html = renderMarkdown([
      '<script>steal()</script>', '<img src=x onerror="steal()">', '[link](javascript:steal())',
      '<form action="/x"><input name="password"></form>', '<iframe src="https://evil.test"></iframe>',
      '<svg><script>steal()</script></svg>', '<p style="position:fixed">x</p>', '<button data-copy onclick="steal()">x</button>',
    ].join('\n\n'));
    expect(html).not.toMatch(/steal|<script|<iframe|<form|<input|<button|<svg|style=/);
  });

  it('keeps placeholders and shell syntax inside code', () => {
    expect(renderMarkdown('Run `kubectl get pod <name> > out`')).toContain('kubectl get pod &lt;name&gt; &gt; out');
  });

  it('opens links in a new tab without handing over the window', () => {
    expect(renderMarkdown('[docs](https://kubernetes.io)')).toContain('rel="noopener noreferrer"');
  });
});

describe('Markdown', () => {
  it('copies inline code and code blocks', async () => {
    const writeText = vi.fn().mockResolvedValue(undefined);
    Object.defineProperty(navigator, 'clipboard', { value: { writeText }, configurable: true });
    render(<Markdown source={'Use `parcel-q01`.\n\n```bash\nkubectl get pods\nkubectl get svc\n```'} />);
    fireEvent.click(screen.getByRole('button', { name: 'Copy parcel-q01' }));
    expect(writeText).toHaveBeenLastCalledWith('parcel-q01');
    fireEvent.click(screen.getByRole('button', { name: 'Copy code block' }));
    expect(writeText).toHaveBeenLastCalledWith('kubectl get pods\nkubectl get svc');
    expect(await screen.findByText('Copied')).toBeInTheDocument();
  });
});
