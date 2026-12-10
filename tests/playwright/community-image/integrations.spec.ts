import { expect, test } from '@playwright/test';

test('the Eastwoods image lists the integrations an administrator can configure', async ({
  page,
}) => {
  const email = process.env.TEST_USER_EMAIL;
  const password = process.env.TEST_USER_PASSWORD;
  if (!process.env.BASE_URL || !email || !password) {
    throw new Error(
      'Set BASE_URL, TEST_USER_EMAIL and TEST_USER_PASSWORD for the community image test account.'
    );
  }

  const errors: Error[] = [];
  page.on('pageerror', error => errors.push(error));
  await page.goto('/app/login');
  await page.getByTestId('email_input').fill(email);
  await page.getByTestId('password_input').fill(password);
  await page.getByTestId('submit_button').click();
  await expect(page).toHaveURL(/\/app\/accounts\/\d+\/dashboard$/);

  await page.getByRole('button', { name: 'Settings', exact: true }).click();
  await page.getByRole('link', { name: 'Integrations', exact: true }).click();
  const webhooks = page.locator('a[href$="/settings/integrations/webhook"]');
  await expect(webhooks).toBeVisible();
  for (const id of ['dialogflow', 'google_translate', 'stripe']) {
    const link = page.locator(`a[href$="/settings/integrations/${id}"]`);
    await expect(link).toHaveCount(0);
  }

  await webhooks.click();
  await expect(page).toHaveURL(/\/settings\/integrations\/webhook$/);
  await expect(page.getByRole('heading', { name: 'Webhooks', level: 1 })).toBeVisible();
  expect(errors).toEqual([]);
});
