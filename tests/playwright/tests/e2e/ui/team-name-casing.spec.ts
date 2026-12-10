import { expect, test } from '@playwright/test';
import { Login } from '@components/ui';

test('team names keep their spelling after creation and a case-only rename', async ({
  page,
}) => {
  const errors: Error[] = [];
  page.on('pageerror', error => errors.push(error));
  const email = process.env.TEST_USER_EMAIL || 'admin@chatwoot.com';
  const name = `iOS QA desk ${Date.now()}`;
  const renamed = name.replace('iOS QA desk', 'iOS qa Desk');

  const login = new Login(page);
  await login.navigate();
  await login.login(email, process.env.TEST_USER_PASSWORD || 'Password123@#');
  await page.waitForURL(/\/app\/accounts\/\d+\/dashboard/);
  await page.getByRole('button', { name: 'Settings', exact: true }).click();
  await page.getByRole('link', { name: 'Teams', exact: true }).click();
  await page.getByRole('link', { name: 'Create new team' }).click();
  const nameInput = page.getByPlaceholder('Example: Sales, Customer Support');
  await nameInput.fill(name);
  const created = page.waitForResponse(
    res => res.url().endsWith('/teams') && res.request().method() === 'POST'
  );
  await page.getByRole('button', { name: 'Create team', exact: true }).click();
  const team = await (await created).json();
  const apiPath = `/api/v1/accounts/${team.account_id}/teams/${team.id}`;

  try {
    const member = page.getByRole('row').filter({ hasText: email });
    await member.getByRole('checkbox').click();
    await page.getByRole('button', { name: 'Add agents', exact: true }).click();
    await page.getByRole('link', { name: 'Finish' }).click();
    const edit = page.locator(`a[href$="/teams/${team.id}/edit"]`);
    const teamName = edit.locator('../..').locator('span.text-heading-3');
    await expect(teamName).toHaveText(name, { useInnerText: true });

    await edit.click();
    await expect(nameInput).toHaveValue(name);
    await nameInput.fill(renamed);
    await page
      .getByRole('button', { name: 'Update team', exact: true })
      .click();
    await expect(member.getByRole('checkbox')).toBeChecked();
    await page.getByRole('button', { name: 'Update agents in team' }).click();
    await page.getByRole('link', { name: 'Finish' }).click();
    await page.reload();
    await expect(teamName).toHaveText(renamed, { useInnerText: true });
    await page.getByRole('button', { name: 'Reports', exact: true }).click();
    await page.getByRole('link', { name: 'Overview', exact: true }).click();
    await expect(
      page.getByRole('cell', { name: renamed, exact: true })
    ).toHaveText(renamed, { useInnerText: true });
    await page.getByRole('button', { name: 'All Teams', exact: true }).click();
    const option = page.getByRole('button', { name: renamed, exact: true });
    await expect(option).toHaveText(renamed, { useInnerText: true });
    await option.click();
    await expect(
      page.getByRole('button', { name: renamed, exact: true })
    ).toHaveText(renamed, { useInnerText: true });
    expect(errors).toEqual([]);
  } finally {
    await page.evaluate(async path => {
      const api = (
        window as typeof window & {
          axios: { delete: (url: string) => Promise<unknown> };
        }
      ).axios;
      await api.delete(path);
    }, apiPath);
  }
});
