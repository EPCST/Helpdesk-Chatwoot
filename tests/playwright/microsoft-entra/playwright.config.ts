import { defineConfig } from '@playwright/test';

export default defineConfig({
  testDir: '.',
  testMatch: 'sign-in.spec.ts',
  use: { baseURL: process.env.BASE_URL || 'http://localhost:56439' },
});
