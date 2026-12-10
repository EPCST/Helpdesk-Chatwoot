import { defineConfig } from '@playwright/test';

export default defineConfig({
  testDir: '.',
  testMatch: 'shared-mailbox.spec.ts',
  use: { baseURL: process.env.BASE_URL || 'http://localhost:56446' },
});
