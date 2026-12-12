import { expect, test } from '@playwright/test';

test('signs a linked Microsoft agent into the dashboard and keeps Security available', async ({
  page,
}) => {
  const pageErrors: Error[] = [];
  page.on('pageerror', error => pageErrors.push(error));
  await page.route(
    'https://login.microsoftonline.com/**/authorize?**',
    async route => {
      const query = new URL(route.request().url()).searchParams;
      expect(query.get('scope')?.split(' ').sort()).toEqual([
        'openid',
        'profile',
      ]);
      expect(query.get('code_challenge_method')).toBe('S256');
      expect(query.get('prompt')).toBe('select_account');
      const callback = new URL(query.get('redirect_uri')!);
      callback.searchParams.set('state', query.get('state')!);
      callback.searchParams.set(
        'code',
        [query.get('nonce'), query.get('code_challenge')].join('.')
      );
      await route.fulfill({
        status: 302,
        headers: { location: callback.href },
      });
    }
  );

  await page.goto('/app/login');
  await page.getByRole('button', { name: 'Sign in with Microsoft' }).click();
  await expect(page).toHaveURL(/\/app\/accounts\/\d+\/dashboard/);
  await page.reload();
  await expect(page).toHaveURL(/\/app\/accounts\/\d+\/dashboard/);
  await page.getByText('Settings', { exact: true }).first().click();
  await page.getByRole('link', { name: 'Security' }).click();
  await expect(page).toHaveURL(/\/settings\/security/);
  await expect(page.locator('a[href*="chwt.app/hc/saml"]')).toHaveCount(0);
  await expect(page.getByRole('link', { name: 'Custom Roles' })).toHaveCount(0);
  const accountPath = new URL(page.url()).pathname.split('/settings/')[0];
  await page.goto(`${accountPath}/settings/inboxes/new`);
  await expect(
    page.getByText('Website', { exact: true }).first()
  ).toBeVisible();
  await expect(page.getByText('Voice', { exact: true })).toHaveCount(0);
  expect(pageErrors).toEqual([]);
});

test('returns to login when Microsoft sign-in is cancelled', async ({
  page,
}) => {
  await page.route(
    'https://login.microsoftonline.com/**/authorize?**',
    async route => {
      const query = new URL(route.request().url()).searchParams;
      const callback = new URL(query.get('redirect_uri')!);
      callback.searchParams.set('state', query.get('state')!);
      callback.searchParams.set('error', 'access_denied');
      await route.fulfill({
        status: 302,
        headers: { location: callback.href },
      });
    }
  );
  await page.goto('/app/login');
  await page.getByRole('button', { name: 'Sign in with Microsoft' }).click();
  await expect(
    page.getByText(/Microsoft sign-in could not be completed/)
  ).toBeVisible();
});
