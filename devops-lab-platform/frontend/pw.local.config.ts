// Local only, never committed: same suite on port 4188, because another agent may hold 4178.
import base from './playwright.config';
export default {
  ...base,
  use: { ...base.use, baseURL: 'http://127.0.0.1:4188' },
  reporter: [['list']],
  retries: 0,
  outputDir: '/private/tmp/claude-501/s/103802665484/scratchpad/fe-today/results',
  webServer: { command: 'npx vite preview --port 4188 --host 127.0.0.1 --strictPort', port: 4188, reuseExistingServer: true, timeout: 30_000 },
};
