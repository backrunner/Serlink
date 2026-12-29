import { test, expect } from '@playwright/test';

const locales = [
  { code: 'en', prefix: '', vault: 'Vault & recovery', search: 'vault', lang: 'en' },
  { code: 'zh', prefix: '/zh', vault: '保险库与恢复', search: '保险库', lang: 'zh-CN' },
  { code: 'ja', prefix: '/ja', vault: 'ボールトと復旧', search: 'ボールト', lang: 'ja' },
];
for (const locale of locales) {
  test(`${locale.code}: App Store and desktop downloads agree across pages`, async ({ page, request }) => {
    await page.goto(`${locale.prefix}/`);
    const store = page.locator('.sl-hero .sl-primary');
    const region = locale.code === 'ja' ? 'jp' : 'us';
    await expect(store).toHaveAttribute('href', new RegExp(`^https://apps\\.apple\\.com/${region}/app/[^/]+/id6780579821$`));
    const storeURL = await store.evaluate((link: HTMLAnchorElement) => link.href);
    const download = `${locale.prefix}/download/`;
    await page.locator('.sl-availability').click();
    await expect(page).toHaveURL(new RegExp(`${locale.prefix}/download/?$`));
    await expect(page.locator('link[rel="canonical"]')).toHaveAttribute('href', `https://serlink.alkinum.com${download}`);
    const article = page.locator('main article');
    const listing = article.locator('a[href^="https://apps.apple.com/"]');
    await expect(listing).toBeVisible();
    expect(await listing.evaluate((link: HTMLAnchorElement) => link.href)).toBe(storeURL);
    await expect(article.getByRole('link', { name: 'GitHub Releases' })).toHaveAttribute('href', 'https://github.com/backrunner/Serlink/releases');
    await expect(article).toContainText('macOS 14');
    await expect(article).toContainText('iPadOS 15');
    const markdown = await request.get(`${download}index.md`);
    expect(markdown.ok()).toBeTruthy();
    expect(await markdown.text()).toContain('id6780579821');
  });

  test(`${locale.code}: homepage, interactive preview, navigation and contact`, async ({ page }, info) => {
    const errors: string[] = [];
    page.on('pageerror', (error) => errors.push(error.message));
    await page.goto(`${locale.prefix}/`);
    await expect(page.locator('main')).toHaveCount(1);
    await expect(page.locator('h1')).toBeVisible();
    await expect(page.locator('html')).toHaveAttribute('lang', locale.lang);
    await expect(page.locator('link[rel="canonical"]')).toHaveAttribute('href', `https://serlink.alkinum.com${locale.prefix}/`);
    await expect(page.locator('link[rel="alternate"][hreflang]')).toHaveCount(4);
    const demo = page.locator('.demo-shell');
    await expect(demo).toBeVisible();
    for (const [index, view] of ['hosts', 'terminal', 'sftp'].entries()) {
      await page.locator('.sl-preview-switcher button').nth(index).click();
      await expect(demo).toHaveAttribute('data-view', view);
      await expect(page.locator('.sl-preview-switcher button').nth(index)).toHaveAttribute('aria-pressed', 'true');
    }
    await page.locator('.sl-preview-switcher button').nth(1).click();
    expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBeTruthy();
    await page.screenshot({ path: `test-results/home-${locale.code}-${info.project.name}.png`, fullPage: true });
    if (info.project.name === 'mobile') {
      await page.locator('.sl-menu-toggle').click();
      await expect(page.locator('.sl-mobile-nav')).toBeVisible();
      await page.locator('.sl-mobile-nav a').filter({ hasText: locale.code === 'en' ? 'Documentation' : locale.code === 'zh' ? '使用文档' : 'ドキュメント' }).click();
    } else await page.locator('.sl-desktop-nav a').nth(1).click();
    await expect(page).toHaveURL(new RegExp(`/docs${locale.prefix}/?$`));
    await expect(page.locator('.sl-article')).toBeVisible();
    await expect(page.locator('main')).toHaveCount(1);
    expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBeTruthy();
    await page.goto(`${locale.prefix}/support/`);
    await expect(page.locator('main form')).toBeVisible();
    expect(errors).toEqual([]);
  });
  test(`${locale.code}: watch guide and privacy notice link back to each other`, async ({ page }) => {
    const guide = `/docs${locale.prefix}/watch/`;
    const privacy = `${locale.prefix}/privacy/`;
    const title = locale.code === 'ja' ? 'AI 見守り' : locale.code === 'zh' ? 'AI 值守' : 'AI Watch';
    await page.goto(guide);
    await expect(page.locator('h1')).toHaveText(title);
    await expect(page.locator('html')).toHaveAttribute('lang', locale.lang);
    await expect(page.locator('link[rel="canonical"]')).toHaveAttribute('href', `https://serlink.alkinum.com${guide}`);
    await expect(page.locator('link[rel="alternate"][hreflang]')).toHaveCount(4);
    await expect(page.locator('main h2#cloudflare-worker')).toBeVisible();
    await expect(page.locator('main a[href="https://github.com/backrunner/Serlink/tree/main/workers/watch-relay"]')).toBeVisible();
    await expect(page.locator('main')).toContainText('SERLINK_RELAY_KEY');
    await expect(page.locator('main')).toContainText('wss://relay.serlink.alkinum.com');
    const approvalHelp = locale.code === 'ja'
      ? ['最近の承認履歴', 'テスト通知を送信']
      : locale.code === 'zh' ? ['最近审批记录', '发送测试通知'] : ['Recent decisions', 'Send test notification'];
    for (const label of approvalHelp) await expect(page.locator('main')).toContainText(label);
    await page.locator(`main a[href="${privacy}"]`).first().click();
    await expect(page.locator('main')).toContainText('Cloudflare Worker');
    await expect(page.locator('main')).toContainText('relay.serlink.alkinum.com');
    await expect(page).toHaveURL((url) => url.pathname.replace(/\/$/, '') === privacy.slice(0, -1));
    await page.locator(`main a[href="${guide}"]`).first().click();
    await expect(page.locator('h1')).toHaveText(title);
    expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBeTruthy();
  });

  test(`${locale.code}: local scoped search and keyboard dismissal`, async ({ page }) => {
    const external: string[] = [];
    page.on('request', (request) => { if (!request.url().startsWith('http://127.0.0.1:4189')) external.push(request.url()); });
    await page.goto(`${locale.prefix}/`);
    await page.locator('.sd-search-trigger').click();
    const input = page.getByRole('combobox');
    await input.fill(locale.search);
    await expect(page.getByRole('option').first()).toBeVisible();
    const hrefs = await page.getByRole('option').evaluateAll((items) => items.map((item) => item.getAttribute('href')));
    expect(hrefs.every((href) => locale.prefix ? href?.startsWith(`${locale.prefix}/`) || href?.startsWith(`/docs${locale.prefix}`) : !/^\/(?:docs\/)?(?:zh|ja)(?:\/|$)/.test(href ?? ''))).toBeTruthy();
    await input.press('Escape');
    await expect(page.getByRole('dialog')).not.toBeVisible();
    await expect(page.locator('.sd-search-trigger')).toBeFocused();
    await page.locator('.sd-search-trigger').click();
    await input.fill(locale.search);
    await expect(page.getByRole('option').first()).toContainText(locale.search, { ignoreCase: true });
    await input.press('Enter');
    await expect(page).toHaveURL(/docs|privacy/);
    await expect(page.getByRole('dialog')).not.toBeVisible();
    expect(external).toEqual([]);
  });
}

test('theme follows system, persists and switches without resetting routes', async ({ page }) => {
  await page.emulateMedia({ colorScheme: 'dark' });
  await page.goto('/');
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'dark');
  const theme = page.getByTestId('theme-toggle');
  await theme.click();
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'light');
  await page.reload();
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'light');
  await theme.click();
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'dark');
  await page.goto('/docs/vault/');
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'dark');
  await theme.click();
  await expect(theme).toHaveAttribute('aria-label', 'Theme: System');
  await page.emulateMedia({ colorScheme: 'light' });
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'light');
});

test('language menu preserves query, translates fragment and supports keyboard', async ({ page }) => {
  await page.goto('/docs/vault/?from=guide#recovery-and-backups');
  await page.locator('.sd-scope-trigger').click();
  await page.getByRole('menuitemradio', { name: '简体中文' }).click();
  await expect(page.locator('h1')).toHaveText('保险库与恢复');
  expect(new URL(page.url()).search).toBe('?from=guide');
  expect(decodeURIComponent(new URL(page.url()).hash)).toBe('#恢复与备份');
  await page.locator('.sd-scope-trigger').press('ArrowDown');
  await expect(page.getByRole('menu')).toBeVisible();
  await page.getByRole('menuitemradio', { name: '简体中文' }).press('Escape');
  await expect(page.getByRole('menu')).not.toBeVisible();
  await expect(page.locator('.sd-scope-trigger')).toBeFocused();
});

test('copy tools work in both docs and ordinary pages', async ({ page, context }) => {
  await context.grantPermissions(['clipboard-read', 'clipboard-write']);
  await page.goto('/docs/');
  await page.locator('.sd-code-copy').first().click();
  await expect.poll(() => page.evaluate(() => navigator.clipboard.readText())).toBe('pwd');
  await page.goto('/download/');
  await page.locator('.sd-code-copy').first().click();
  await expect.poll(() => page.evaluate(() => navigator.clipboard.readText())).toContain('git clone https://github.com/backrunner/Serlink.git');
});

test('404 remains usable and static discovery files use the official domain', async ({ page, request }) => {
  const missing = await page.goto('/ja/missing-page/');
  expect(missing?.status()).toBe(404);
  await expect(page.locator('main')).toHaveCount(1);
  await expect(page.locator('h1')).toHaveText('ページが見つかりません');
  await expect(page.locator('main a').first()).toHaveAttribute('href', '/ja/');
  const sitemap = await request.get('/sitemap.xml');
  const urls = [...(await sitemap.text()).matchAll(/<loc>([^<]+)<\/loc>/g)].map((match) => new URL(match[1]).pathname);
  expect(urls).toHaveLength(42);
  for (const path of urls) { expect((await request.get(path)).status(), path).toBe(200); }
  for (const path of ['/sitemap.xml', '/robots.txt', '/llms.txt', '/llms-full.txt', '/docs/vault/index.md']) {
    const response = await request.get(path);
    expect(response.ok(), path).toBeTruthy();
    expect(await response.text(), path).toContain(path === '/docs/vault/index.md' ? 'Recovery and backups' : 'serlink.alkinum.com');
  }
});

test('narrow viewports do not hide header actions or overflow', async ({ page }) => {
  for (const width of [320, 768, 1024]) {
    await page.setViewportSize({ width, height: 844 });
    for (const path of ['/', '/ja/', '/docs/zh/agents/', '/docs/zh/watch/', '/download/', '/ja/support/']) {
      expect((await page.goto(path))?.status(), path).toBe(200);
      expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), `${width} ${path}`).toBeTruthy();
      await expect(page.locator('.sd-search-trigger')).toBeVisible();
      await expect(page.locator('.sd-scope-trigger')).toBeVisible();
      await expect(page.getByTestId('theme-toggle')).toBeVisible();
    }
  }
});

test('MCP content uses the full mobile width with its guide underneath', async ({ page }) => {
  for (const width of [320, 390, 560, 561, 678, 768, 850]) {
    await page.setViewportSize({ width, height: 844 });
    for (const locale of locales) {
      await page.goto(`${locale.prefix}/`);
      const section = page.locator('.sl-agent-row');
      const bounds = await section.evaluate((element) => {
        const rect = (selector: string) => {
          const { x, y, width, height } = element.querySelector(selector)!.getBoundingClientRect();
          return { x, y, width, height };
        };
        return { section: element.getBoundingClientRect().width, copy: rect(':scope > div'), paragraph: rect('p'), link: rect(':scope > a') };
      });
      expect(bounds.copy.width, `${locale.code} ${width}: copy width`).toBeCloseTo(bounds.section, 0);
      expect(bounds.paragraph.width, `${locale.code} ${width}: paragraph width`).toBeGreaterThanOrEqual(Math.min(660, bounds.section) - 1);
      expect(bounds.link.y, `${locale.code} ${width}: guide follows copy`).toBeGreaterThanOrEqual(bounds.copy.y + bounds.copy.height);
      expect(bounds.link.x + bounds.link.width).toBeLessThanOrEqual(bounds.copy.x + bounds.copy.width + 1);
    }
  }
});
