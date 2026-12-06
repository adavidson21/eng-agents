import { test, expect } from '@playwright/test';

test('lists the customer orders [FLOW-1]', async ({ page }) => {
  await page.route('**/api/orders', r => r.fulfill({ json: [{ id: 12, total: 40, status: 'Paid' }] }));
  await page.goto('/orders');
  await expect(page.getByRole('row', { name: /12/ })).toBeVisible();
});
