import { expect, test } from '@playwright/test';

const brand = 'Eastwoods Helpdesk';
const icon = '/brand-assets/eastwoods-helpdesk.png';

test('sign-in and password recovery show the installation brand', async ({
  page,
}) => {
  const errors: Error[] = [];
  page.on('pageerror', error => errors.push(error));
  await page.goto('/app/login');
  await expect(page).toHaveTitle(brand);
  await expect(
    page.getByRole('heading', { name: `Login to ${brand}` })
  ).toBeVisible();

  for (const colorScheme of ['light', 'dark'] as const) {
    await page.emulateMedia({ colorScheme });
    const logo = page.getByRole('img', { name: brand });
    await expect(logo).toHaveAttribute('src', icon);
    await expect(logo).toHaveJSProperty('naturalWidth', 256);
  }

  const manifestURL = await page
    .locator('link[rel="manifest"]')
    .getAttribute('href');
  const manifest = await (await page.request.get(manifestURL!)).json();
  expect(manifest.name).toBe(brand);
  expect(manifest.short_name).toBe(brand);
  for (const asset of manifest.icons) {
    const response = await page.request.get(asset.src);
    expect(response.ok()).toBe(true);
    expect(response.headers()['content-type']).toContain('image/png');
  }

  await page.getByRole('link', { name: 'Forgot your password?' }).click();
  await expect(
    page.getByRole('heading', { name: 'Reset password' })
  ).toBeVisible();
  await expect(
    page.getByText(`Enter the email address you use to log in to ${brand}`, {
      exact: false,
    })
  ).toBeVisible();
  await page.getByRole('link', { name: /click here/i }).click();
  await expect(
    page.getByRole('heading', { name: `Login to ${brand}` })
  ).toBeVisible();
  expect(errors).toEqual([]);
});

test('Super Admin uses the same name and icon at sign-in', async ({ page }) => {
  await page.goto('/super_admin');
  await expect(page).toHaveURL(/\/super_admin\/sign_in$/);
  await expect(page).toHaveTitle(`Super Admin | ${brand}`);
  await expect(page.getByRole('img', { name: brand })).toHaveAttribute(
    'src',
    icon
  );
  await expect(page.locator('link[rel="icon"]')).toHaveAttribute('href', icon);
});
