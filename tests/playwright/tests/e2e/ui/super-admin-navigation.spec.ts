import { expect, test } from '@playwright/test';

test('the brand fits the navigation and the dashboard links to the installed release', async ({
  page,
}) => {
  const errors: Error[] = [];
  page.on('pageerror', error => errors.push(error));
  await page.goto('/super_admin');
  await page
    .getByLabel('Email Address')
    .fill(process.env.TEST_USER_EMAIL || 'admin@chatwoot.com');
  await page
    .getByLabel('Password', { exact: true })
    .fill(process.env.TEST_USER_PASSWORD || 'Password123@#');
  await page.getByRole('button', { name: 'Login', exact: true }).click();
  await expect(
    page.getByRole('heading', { name: 'Dashboard', exact: true })
  ).toBeVisible();
  await page.evaluate(() => document.fonts.ready);

  const brand = 'Eastwoods Helpdesk';
  const sidebar = page
    .locator('aside')
    .filter({ has: page.getByRole('navigation') });
  for (const width of [1440, 1024]) {
    await page.setViewportSize({ width, height: 900 });
    await expect(sidebar).toBeVisible();
    const overflow = await sidebar.evaluate(
      element => element.scrollWidth - element.clientWidth
    );
    expect(overflow).toBeLessThanOrEqual(1);
    const home = sidebar.getByRole('link', { name: brand, exact: true });
    await expect(home).toBeVisible();
    const name = home.getByText(brand, { exact: true });
    const clipped = await name.evaluate(
      element => element.scrollWidth > element.clientWidth
    );
    expect(clipped).toBe(false);
  }

  await sidebar.getByRole('link', { name: 'Settings', exact: true }).click();
  await sidebar.getByRole('link', { name: brand, exact: true }).click();
  const release = page
    .locator('dt')
    .filter({ hasText: /^Version$/ })
    .locator('..')
    .getByRole('link');
  const version = (await release.innerText()).trim();
  expect(version).toMatch(/^v\d+\.\d+\.\d+[\w.-]*$/);
  await expect(release).toHaveAttribute(
    'href',
    `https://github.com/chatwoot/chatwoot/releases/tag/${version}`
  );
  await expect(release).toHaveAccessibleName(/Release notes/i);

  const header = page
    .locator('header')
    .filter({ has: page.getByRole('navigation') });
  for (const width of [390, 320]) {
    await page.setViewportSize({ width, height: 800 });
    const home = header.getByRole('link', { name: brand, exact: true });
    const search = header.locator('[data-dialog-open="command-bar"]');
    const account = header.locator('summary');
    const [homeBox, searchBox, accountBox] = await Promise.all([
      home.boundingBox(),
      search.boundingBox(),
      account.boundingBox(),
    ]);
    expect(homeBox!.x + homeBox!.width).toBeLessThanOrEqual(searchBox!.x + 1);
    expect(searchBox!.x + searchBox!.width).toBeLessThanOrEqual(
      accountBox!.x + 1
    );
    expect(accountBox!.x + accountBox!.width).toBeLessThanOrEqual(width);
    expect(
      Math.abs(
        homeBox!.y +
          homeBox!.height / 2 -
          accountBox!.y -
          accountBox!.height / 2
      )
    ).toBeLessThanOrEqual(1);
    await expect(header.locator('a[href*="/releases/tag/"]')).toHaveCount(0);
  }
  expect(errors).toEqual([]);
});
