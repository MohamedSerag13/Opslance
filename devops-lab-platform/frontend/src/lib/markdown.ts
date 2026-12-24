import DOMPurify from 'dompurify';
import { marked } from 'marked';

// lucide "copy"; a string because it is placed inside rendered HTML
const COPY_ICON =
  '<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><rect width="14" height="14" x="8" y="8" rx="2"/><path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2"/></svg>';

/** Markdown to sanitised HTML, with a copy button on every code span and block. */
export function renderMarkdown(source: string): string {
  const body = DOMPurify.sanitize(marked.parse(source, { async: false }), {
    USE_PROFILES: { html: true },
    FORBID_TAGS: ['style', 'form', 'input', 'button', 'textarea', 'select'],
    FORBID_ATTR: ['style', 'id', 'class'],
    ALLOW_DATA_ATTR: false,
    RETURN_DOM: true,
  }) as HTMLElement;
  const doc = body.ownerDocument;

  body.querySelectorAll('a[href]').forEach((a) => {
    a.setAttribute('target', '_blank');
    a.setAttribute('rel', 'noopener noreferrer');
  });
  body.querySelectorAll('pre').forEach((pre) => {
    const wrap = doc.createElement('div');
    wrap.className = 'md-pre';
    pre.replaceWith(wrap);
    // scrollable, so it must be reachable by keyboard
    pre.tabIndex = 0;
    wrap.append(pre, copyButton(doc, 'Copy code block'));
  });
  body.querySelectorAll('code').forEach((code) => {
    if (code.closest('pre, a')) return;
    const button = copyButton(doc, `Copy ${code.textContent}`);
    button.className = 'md-code';
    code.replaceWith(button);
    button.prepend(code);
  });
  return body.innerHTML;
}

function copyButton(doc: Document, label: string) {
  const button = doc.createElement('button');
  button.type = 'button';
  button.dataset.copy = '';
  button.title = 'Copy';
  button.setAttribute('aria-label', label);
  button.innerHTML = COPY_ICON;
  return button;
}
