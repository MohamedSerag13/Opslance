import axios from 'axios';

/** Text for a failed request: FastAPI sends `detail` as a string, or as a list for validation errors. */
export function apiError(err: unknown, fallback: string): string {
  const detail: unknown = axios.isAxiosError(err) ? err.response?.data?.detail : undefined;
  if (typeof detail === 'string' && detail) return detail;
  if (Array.isArray(detail)) return detail.map((d: { msg?: string }) => d.msg).filter(Boolean).join(', ') || fallback;
  return fallback;
}

export const apiStatus = (err: unknown): number | undefined =>
  axios.isAxiosError(err) ? err.response?.status : undefined;
