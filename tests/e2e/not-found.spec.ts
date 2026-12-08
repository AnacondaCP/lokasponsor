import { expect, test } from '@playwright/test';

test('unknown routes show the branded 404 page and return a 404 response', async ({ page }) => {
  const response = await page.goto('/route-that-does-not-exist');

  expect(response?.status()).toBe(404);
  await expect(page.getByRole('heading', { name: 'Halaman tidak ditemukan' })).toBeVisible();
  await expect(page.getByRole('link', { name: 'LokaSponsor, kembali ke beranda' })).toBeVisible();
  await expect(
    page.getByRole('link', { name: 'LokaSponsor, kembali ke beranda' }).locator('img'),
  ).toBeVisible();
});
