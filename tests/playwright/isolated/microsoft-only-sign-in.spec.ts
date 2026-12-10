import { expect, test } from '@playwright/test';

test('Super Admin can require Microsoft for agents and restore password login', async ({
  page: admin,
  browser,
}) => {
  const baseURL = process.env.SSO_TEST_BASE_URL;
  const email = process.env.TEST_USER_EMAIL;
  const password = process.env.TEST_USER_PASSWORD;
  if (!baseURL || !email || !password) {
    throw new Error(
      'Set SSO_TEST_BASE_URL, TEST_USER_EMAIL and TEST_USER_PASSWORD for the dedicated Microsoft SSO test instance.'
    );
  }

  const errors: Error[] = [];
  admin.on('pageerror', error => errors.push(error));
  await admin.goto('/super_admin');
  await admin.getByLabel('Email Address').fill(email);
  await admin.getByLabel('Password', { exact: true }).fill(password);
  await admin.getByRole('button', { name: 'Login', exact: true }).click();
  await admin
    .getByRole('link', { name: 'Settings', exact: true })
    .first()
    .click();
  await admin
    .getByRole('link', { name: 'Agent sign-in', exact: true })
    .first()
    .click();
  const setting = admin.getByLabel('Require Microsoft SSO for agent sign-in');
  const save = admin.getByRole('button', { name: 'Save changes' });
  const original = await setting.inputValue();
  const agent = await browser.newContext({ baseURL });
  const login = await agent.newPage();
  login.on('pageerror', error => errors.push(error));
  try {
    await setting.selectOption('true');
    await save.click();
    await expect(setting).toHaveValue('true');
    await admin.reload();
    await expect(setting).toHaveValue('true');
    await login.goto('/app/login');
    await expect(
      login.getByRole('button', { name: 'Sign in with Microsoft' })
    ).toBeVisible();
    await expect(login.getByTestId('email_input')).toHaveCount(0);
    await expect(login.getByTestId('password_input')).toHaveCount(0);
    await expect(
      login.getByRole('link', { name: 'Forgot your password?' })
    ).toHaveCount(0);
    await login.goto('/app/auth/reset/password');
    await expect(login).toHaveURL(/\/app\/login$/);
    const denied = await agent.request.post('/auth/sign_in', {
      data: { email, password },
    });
    expect(denied.status()).toBe(403);

    await setting.selectOption('false');
    await save.click();
    await expect(setting).toHaveValue('false');
    await login.reload();
    await login.getByTestId('email_input').fill(email);
    await login.getByTestId('password_input').fill(password);
    await login.getByTestId('submit_button').click();
    await expect(login).toHaveURL(/\/app\/accounts\/\d+\/dashboard$/);
    expect(errors).toEqual([]);
  } finally {
    await setting.selectOption(original);
    await save.click();
    await agent.close();
  }
});
