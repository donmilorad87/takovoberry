import { test, expect } from '@playwright/test';

test('login screen renders', async ({ page }) => {
  await page.goto('/');
  await expect(page.getByText('TakovoBerry')).toBeVisible();
  await expect(page.getByLabel('login-username')).toBeVisible();
  await expect(page.getByLabel('login-password')).toBeVisible();
  await expect(page.getByLabel('login-theme-toggle')).toBeVisible();
});

test('can attempt login and see error on bad credentials', async ({ page }) => {
  await page.goto('/');
  await page.getByLabel('login-username').fill('bad-user');
  await page.getByLabel('login-password').fill('bad-pass');
  await page.getByLabel('login-theme-toggle').click();
  await page.getByLabel('login-submit').click();
  await expect(page.getByText(/request failed|invalid/i)).toBeVisible();
});
