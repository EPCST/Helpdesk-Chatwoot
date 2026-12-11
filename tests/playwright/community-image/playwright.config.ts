import { defineConfig } from '@playwright/test';

export default defineConfig({
  testDir: '.',
  testMatch: 'integrations.spec.ts',
  use: { baseURL: process.env.BASE_URL },
});
