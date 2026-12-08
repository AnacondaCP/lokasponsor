import { expect, test } from '@playwright/test';

test('landing page renders the headline and primary CTA', async ({ page }) => {
  await page.goto('/');

  await expect(page.getByRole('heading', { name: /Great events.*Better sponsors/i })).toBeVisible();
  await expect(page.getByRole('link', { name: /Get started/i }).first()).toBeVisible();
});

test('all Get started CTAs open login', async ({ page }) => {
  await page.goto('/');

  const links = page.getByRole('link', { name: /Get started/i });
  await expect(links).toHaveCount(3);
  expect(await links.evaluateAll((items) => items.map((item) => item.getAttribute('href')))).toEqual([
    '/login',
    '/login',
    '/login',
  ]);

  await links.nth(1).click();
  await expect(page).toHaveURL(/\/login$/);
  await expect(page.getByRole('heading', { name: 'Selamat datang kembali' })).toBeVisible();
});

test('Explore tools opens the feature details section', async ({ page }) => {
  await page.goto('/');

  await page.getByRole('link', { name: /Explore tools/i }).click();

  await expect(page).toHaveURL(/#product$/);
  await expect(page.locator('#product').getByRole('heading', { level: 2 })).toBeVisible();
});

test('Explore LokaSponsor opens the registration page', async ({ page }) => {
  await page.goto('/');

  await page.getByRole('link', { name: /Explore LokaSponsor/i }).click();

  await expect(page).toHaveURL(/\/register$/);
  await expect(page.getByRole('heading', { name: 'Buat workspace pertamamu' })).toBeVisible();
});

test('all landing-page section links point to existing sections', async ({ page }) => {
  await page.goto('/');

  const missingTargets = await page.locator('a[href^="#"]').evaluateAll((links) =>
    links.flatMap((link) => {
      const target = link.getAttribute('href')?.slice(1);
      return target && !document.getElementById(target) ? [target] : [];
    }),
  );

  expect(missingTargets).toEqual([]);
});

test('landing-page menu, category filters, FAQ, and contact form work', async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto('/');

  await page.getByRole('button', { name: 'Buka menu' }).click();
  await expect(page.getByRole('button', { name: 'Tutup menu' })).toHaveAttribute(
    'aria-expanded',
    'true',
  );
  await page.locator('#landing-nav').getByRole('link', { name: 'Product' }).click();
  await expect(page).toHaveURL(/#product$/);
  await expect(page.getByRole('button', { name: 'Buka menu' })).toHaveAttribute(
    'aria-expanded',
    'false',
  );

  const categories = page.locator('#categories');
  const technology = categories.getByRole('button', { name: 'Technology', exact: true });
  await technology.click();
  await expect(technology).toHaveAttribute('aria-pressed', 'true');
  await expect(categories.locator('article')).toHaveCount(1);
  await categories.getByRole('button', { name: 'All categories' }).click();
  await expect(categories.locator('article')).toHaveCount(8);

  const faq = page.getByRole('button', { name: 'What is LokaSponsor?' });
  await faq.click();
  await expect(faq).toHaveAttribute('aria-expanded', 'true');
  await expect(page.locator('#landing-faq-0')).toBeVisible();

  const form = page.locator('#contact form');
  await form.getByLabel('Full name').fill('Event Organizer');
  await form.getByLabel('Email address').fill('organizer@example.com');
  await form.getByLabel('Tell us about your event').fill('A campus networking event.');
  await form.getByRole('button', { name: 'Send inquiry' }).click();
  await expect(page.getByRole('status')).toContainText(/Form demo|inquiry disalin/i);
});

test('package choices remain unchanged', async ({ page }) => {
  await page.goto('/');

  const packageLinks = page.getByRole('link', { name: 'Pilih paket' });
  await expect(packageLinks).toHaveCount(3);
  expect(
    await packageLinks.evaluateAll((items) => items.map((item) => item.getAttribute('href'))),
  ).toEqual(['/register', '/register', '/register']);
});
