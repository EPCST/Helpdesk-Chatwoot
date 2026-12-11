import { test, expect } from '@playwright/test';
import { Login } from '../components/ui/login.component';
import { SettingsInboxPage } from '../components/ui/settings-inbox-page.component';

test('connects a shared Outlook inbox as a delegate after a denied mailbox is corrected', async ({
  page,
}) => {
  const errors: Error[] = [];
  page.on('pageerror', error => errors.push(error));
  const login = new Login(page);
  await login.navigate();
  await login.login(
    process.env.TEST_USER_EMAIL!,
    process.env.TEST_USER_PASSWORD!
  );
  await page.waitForURL(/\/app\/accounts\/\d+\/dashboard/);
  const accountId = Number(page.url().match(/accounts\/(\d+)/)![1]);
  const settings = new SettingsInboxPage(page);
  await settings.navigate(accountId);
  await settings.clickAddInboxButton();
  await page.getByRole('button', { name: /^Email\b/i }).click();
  await page.getByRole('button', { name: /^Microsoft\b/i }).click();

  await page.route(
    'https://login.microsoftonline.com/**/authorize?**',
    async route => {
      const url = new URL(route.request().url());
      expect(url.pathname).toBe(
        '/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee/oauth2/v2.0/authorize'
      );
      expect(url.searchParams.get('prompt')).toBe('select_account');
      const callback = new URL(url.searchParams.get('redirect_uri')!);
      callback.searchParams.set('state', url.searchParams.get('state')!);
      callback.searchParams.set('code', 'fixture-consent');
      await route.fulfill({
        status: 302,
        headers: { location: callback.href },
      });
    }
  );

  const field = page.getByLabel('Shared mailbox address (optional)');
  const submit = page.getByRole('button', { name: 'Sign in with Microsoft' });
  await field.fill('no-access@example.test');
  await submit.click();
  await expect(
    page.getByRole('heading', { name: 'Outlook could not connect this inbox' })
  ).toBeVisible();
  await page.getByRole('link', { name: 'Return to inbox setup' }).click();

  const address = 'support@example.test';
  await field.fill(address);
  await submit.click();
  await expect(page).toHaveURL(/\/settings\/inboxes\/new\/\d+\/agents/);
  const inboxId = Number(page.url().match(/new\/(\d+)\/agents/)![1]);
  try {
    await settings.navigate(accountId);
    await page.reload();
    const identifier = page
      .locator('main [data-test-id="channel-identifier"]')
      .filter({ hasText: address });
    await expect(identifier).toBeVisible();
    await expect(identifier).toHaveText(address);
    await expect(
      page.getByText('delegate@example.test', { exact: true })
    ).toHaveCount(0);
    await page
      .locator(
        `a[href="/app/accounts/${accountId}/settings/inboxes/${inboxId}"]`
      )
      .click();
    await page.getByText('Configuration', { exact: true }).click();
    await expect(page).toHaveURL(
      new RegExp(`/settings/inboxes/${inboxId}/configuration$`)
    );
    const enableSmtp = page.getByRole('checkbox', {
      name: 'Enable SMTP configuration for this inbox',
    });
    await enableSmtp.check();
    await expect(
      page.getByPlaceholder('Address (Eg: smtp.gmail.com)')
    ).toBeVisible();
    await expect(
      page.getByText('Enable IMAP configuration for this inbox')
    ).toHaveCount(0);
    expect(errors).toEqual([]);
  } finally {
    await settings.deleteInbox(accountId, inboxId);
  }
});
