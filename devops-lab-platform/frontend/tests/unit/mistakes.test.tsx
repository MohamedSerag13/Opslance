import { beforeEach, describe, expect, it, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter } from 'react-router-dom';
import Mistakes from '@/pages/Mistakes';
import ReadinessPanel from '@/components/ReadinessPanel';
import { ToastProvider } from '@/components/ui';
import { LAB, MISTAKES, READINESS } from '../fixtures';

vi.mock('@/api/client', () => ({ api: { get: vi.fn(), patch: vi.fn() } }));
import { api } from '@/api/client';
const get = vi.mocked(api.get);
const patch = vi.mocked(api.patch);
const show = (el: React.ReactElement) => render(<ToastProvider><MemoryRouter>{el}</MemoryRouter></ToastProvider>);

beforeEach(() => { get.mockReset(); patch.mockReset(); });

describe('Mistakes', () => {
  it('lists due items first, then by due date, each with a practise link', async () => {
    get.mockResolvedValue({ data: MISTAKES });
    show(<Mistakes />);
    const links = await screen.findAllByRole('link', { name: /^Practise/ });
    expect(links.map((l) => l.getAttribute('href'))).toEqual(
      ['overdue', 'due', 'soon', 'later'].map((id) => `/labs/${LAB.id}/run?q=q-${id}`));
    expect(screen.getAllByText('Due now')).toHaveLength(2);
    expect(screen.getByText('Due in 2 days')).toBeInTheDocument();
  });

  it('saves a note, and keeps the text when saving fails', async () => {
    get.mockResolvedValue({ data: MISTAKES.slice(0, 1) });
    patch.mockRejectedValueOnce(new Error('offline')).mockResolvedValueOnce({ data: {} });
    show(<Mistakes />);
    await userEvent.click(await screen.findByRole('button', { name: /^Add note/ }));
    await userEvent.type(screen.getByLabelText('Note'), 'check the selector');
    await userEvent.click(screen.getByRole('button', { name: 'Save note' }));
    expect(await screen.findByText(/Could not save the note/)).toBeInTheDocument();
    expect(screen.getByLabelText('Note')).toHaveValue('check the selector');
    await userEvent.click(screen.getByRole('button', { name: 'Save note' }));
    expect(patch).toHaveBeenLastCalledWith('/mistakes/later', { note: 'check the selector' });
    expect(await screen.findByRole('button', { name: /^Edit note/ })).toBeInTheDocument();
  });
});

describe('ReadinessPanel', () => {
  it('shows the percent with the formula from the API', async () => {
    get.mockResolvedValue({ data: READINESS });
    show(<ReadinessPanel />);
    expect(await screen.findByText(READINESS.formula)).toBeInTheDocument();
    expect(screen.getByText('42%')).toBeInTheDocument();
    expect(screen.getByRole('progressbar', { name: 'Troubleshooting' })).toHaveAttribute('aria-valuenow', '20');
  });
});
