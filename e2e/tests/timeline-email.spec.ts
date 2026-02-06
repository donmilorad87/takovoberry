import { test, expect } from '@playwright/test';

const user = process.env.E2E_USER;
const pass = process.env.E2E_PASS;
const plantationName = process.env.E2E_PLANTATION_NAME;

test('timeline email dialog appears when an event is selected', async ({ page }) => {
  test.skip(!user || !pass || !plantationName, 'E2E credentials or data not configured');

  await page.goto('/');
  await page.getByLabel('login-username').fill(user!);
  await page.getByLabel('login-password').fill(pass!);
  await page.getByLabel('login-submit').click();

  await expect(page.getByText('Plantations')).toBeVisible();
  await page.getByText('Timeline').click();

  const input = page.getByLabel('Select plantation');
  await input.fill(plantationName!);
  await page.getByText(plantationName!).first().click();

  const checkboxCount = await page.getByRole('checkbox').count();
  test.skip(checkboxCount === 0, 'No timeline events available');

  await page.getByRole('checkbox').first().click();
  const sendButton = page.getByRole('button', { name: /send email/i });
  await expect(sendButton).toBeVisible();
  await sendButton.click();

  await expect(page.getByText('Recipient email address')).toBeVisible();
  await page.getByRole('button', { name: 'Cancel' }).click();
});
