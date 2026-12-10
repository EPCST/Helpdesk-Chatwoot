import { defineConfig } from '@playwright/test';
import base from './playwright.config';

// This suite changes an installation-wide setting and must have its own test instance.
export default defineConfig(base, {
  testDir: './isolated',
  workers: 1,
  use: { baseURL: process.env.SSO_TEST_BASE_URL, headless: true },
});
