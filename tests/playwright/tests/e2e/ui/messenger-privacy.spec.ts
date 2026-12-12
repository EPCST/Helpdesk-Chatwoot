import { expect, test } from '@playwright/test';

test.use({ javaScriptEnabled: false, viewport: { width: 375, height: 812 } });

test('visitors can read Messenger privacy and deletion instructions without signing in', async ({
  page,
}) => {
  const errors: Error[] = [];
  page.on('pageerror', error => errors.push(error));

  await page.goto('/privacy-policy');
  const policy = page.getByRole('heading', { name: 'Messenger privacy policy' });
  await expect(policy).toBeVisible();
  await page.getByRole('link', { name: 'Request data deletion' }).click();
  await expect(page).toHaveURL(/\/data-deletion$/);
  await expect(page.getByText(/original Messenger conversation/)).toBeVisible();
  await expect(page.getByText(/If you cannot use Messenger/)).toBeVisible();

  await page.getByRole('link', { name: 'Messenger privacy policy' }).click();
  await expect(policy).toBeVisible();
  expect(errors).toEqual([]);
});

test('visitors can reach the terms from both Messenger notices', async ({
  page,
}) => {
  const errors: Error[] = [];
  page.on('pageerror', error => errors.push(error));

  await page.goto('/privacy-policy');
  const termsLink = page.getByRole('link', { name: 'Terms of Service' });
  await termsLink.click();
  await expect(page).toHaveURL(/\/terms-of-service$/);
  const title = page.getByRole('heading', { name: 'Terms of Service' });
  await expect(title).toBeVisible();

  await page.getByRole('link', { name: 'Request data deletion' }).click();
  await expect(page).toHaveURL(/\/data-deletion$/);
  await termsLink.click();
  await expect(title).toBeVisible();
  await page.getByRole('link', { name: 'Messenger privacy policy' }).click();
  await expect(page).toHaveURL(/\/privacy-policy$/);
  expect(errors).toEqual([]);
});
