const { chromium } = require('playwright');
const { readFileSync, writeFileSync, mkdirSync } = require('node:fs');
const { join } = require('node:path');
const { pathToFileURL } = require('node:url');
const assert = require('node:assert/strict');

// Browser-only prototype checks. No live app automation or production configuration access.
(async () => {
  const output = join(__dirname, 'previews');
  mkdirSync(output, { recursive: true });
  const browser = await chromium.launch({ headless: true, executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' });
  const page = await browser.newPage({ viewport: { width: 1440, height: 1000 }, deviceScaleFactor: 1 });
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const base = pathToFileURL(join(__dirname, 'index.html')).href;
  const report = { browser: browser.version(), palette: [], layouts: [], interaction: [] };
  try {
    for (const variant of ['A', 'B', 'C', 'D', 'E', 'current']) {
      await page.goto(`${base}?variant=${variant === 'current' ? 'A&baseline=1' : variant}`);
      await page.locator('.key img').first().waitFor();
      await page.evaluate(() => Promise.all([...document.images].map(image => image.decode())));
      assert.equal(await page.locator('.key').count(), 26);
      const pairs = await page.evaluate(() => {
        const palette = themes[document.querySelector('.panel').dataset.theme];
        function luminance(hex) {
          const rgb = hex.slice(1).match(/../g).map(value => parseInt(value, 16) / 255).map(value => value <= 0.04045 ? value / 12.92 : ((value + 0.055) / 1.055) ** 2.4);
          return rgb[0] * 0.2126 + rgb[1] * 0.7152 + rgb[2] * 0.0722;
        }
        function ratio(fg, bg) { const [a, b] = [luminance(palette[fg]), luminance(palette[bg])].sort((a, b) => b - a); return (a + 0.05) / (b + 0.05); }
        return [
          ...['panel', 'surface', 'hover', 'selected', 'empty'].flatMap(bg => ['text', 'secondary'].map(fg => ({ pair: `${fg}/${bg}`, ratio: ratio(fg, bg), minimum: 4.5 }))),
          ...['panel', 'selected', 'base'].map(bg => ({ pair: `accent/${bg}`, ratio: ratio('accent', bg), minimum: 3 })),
          { pair: 'warning/error-bg', ratio: ratio('warning', 'error-bg'), minimum: 4.5 }
        ];
      });
      report.palette.push({ variant, pairs });
      for (const pair of pairs) assert.ok(pair.ratio >= pair.minimum, `${variant} ${pair.pair}: ${pair.ratio}`);
      await page.screenshot({ path: join(output, `${variant}-desktop.png`), fullPage: true });
      await page.locator('.panel').screenshot({ path: join(output, `${variant}-panel.png`) });
      if (variant === 'current') continue;
      for (const width of [390, 900, 1920]) {
        await page.setViewportSize({ width, height: width === 390 ? 844 : 1080 });
        const geometry = await page.evaluate(() => {
          const selectors = ['.panel-brand', '.panel-actions', '.baseline-toggle', '.preview-options', '.cycle-bar'];
          return { overflow: document.documentElement.scrollWidth > innerWidth, controls: selectors.map(selector => {
            const r = document.querySelector(selector).getBoundingClientRect();
            return { selector, contained: r.left >= 0 && r.right <= innerWidth + 1 };
          }), brokenImages: [...document.images].filter(image => !image.complete || image.naturalWidth === 0).length };
        });
        report.layouts.push({ variant, width, ...geometry });
        assert.ok(!geometry.overflow, `${variant} page overflow at ${width}`);
        assert.equal(geometry.brokenImages, 0);
        assert.ok(geometry.controls.every(control => control.contained), `${variant} control outside viewport at ${width}`);
        if (width === 390) {
          const mobile = await browser.newPage({ viewport: { width: 390, height: 1100 }, deviceScaleFactor: 1 });
          await mobile.goto(`${base}?variant=${variant}`);
          await mobile.evaluate(() => Promise.all([...document.images].map(image => image.decode())));
          const clippedLabels = await mobile.locator('.key-name').evaluateAll(labels => labels.filter(label => {
            const text = label.getBoundingClientRect();
            const face = label.closest('.key-face').getBoundingClientRect();
            return text.height < 13 || text.bottom > face.bottom + 1;
          }).length);
          assert.equal(clippedLabels, 0, `${variant} clipped mobile labels`);
          await mobile.screenshot({ path: join(output, `${variant}-mobile.png`), fullPage: true });
          await mobile.close();
        }
      }
      await page.setViewportSize({ width: 1440, height: 1000 });
    }
    await page.goto(`${base}?variant=A`);
    const key = page.locator('[data-key="G"]');
    await key.hover();
    await page.mouse.down();
    assert.notEqual(await key.locator('.key-face').evaluate(node => getComputedStyle(node).transform), 'none');
    await page.mouse.up();
    assert.match(await page.locator('#result').textContent(), /已模拟选择/);
    report.interaction.push('mouse hover, pressed travel and release feedback');
    await page.keyboard.press('KeyW');
    assert.match(await page.locator('#selected-name').textContent(), /微信/);
    await page.keyboard.press('ArrowRight');
    assert.match(page.url(), /variant=B/);
    await page.reload();
    assert.equal(await page.locator('.panel').getAttribute('data-theme'), 'B');
    report.interaction.push('mapped letter, variant cycle, URL reload');
    await page.locator('#baseline').check();
    assert.equal(await page.locator('.panel').getAttribute('data-theme'), 'current');
    await page.locator('#baseline').uncheck();
    assert.equal(await page.locator('.panel').getAttribute('data-theme'), 'B');
    await page.locator('#settings').click();
    assert.equal(await page.locator('#settings-dialog').evaluate(node => node.open), true);
    await page.keyboard.press('Escape');
    await page.locator('#dismiss').click();
    await page.locator('#reopen').click();
    await page.locator('[data-key="G"]').dragTo(page.locator('[data-key="Q"]'));
    assert.match(await page.locator('[data-key="Q"]').getAttribute('aria-label'), /Google Chrome/);
    await page.locator('#reset').click();
    assert.match(await page.locator('[data-key="G"]').getAttribute('aria-label'), /Google Chrome/);
    report.interaction.push('baseline, read-only dialog, close/reopen, local drag and reset');
    for (const variant of ['A', 'B', 'C', 'D', 'E']) {
      await page.goto(`${base}?variant=${variant}`);
      for (const scene of ['dense', 'long', 'empty', 'error']) {
        await page.locator('#scene').selectOption(scene);
        const count = scene === 'dense' ? 38 : scene === 'empty' ? 0 : 26;
        assert.equal(await page.locator('.key:visible').count(), count);
        if (scene === 'error') assert.match(await page.locator('#result').textContent(), /未能切换/);
        if ((variant === 'A' && ['dense', 'long'].includes(scene)) || (variant === 'C' && scene === 'error') || (variant === 'B' && scene === 'empty')) await page.screenshot({ path: join(output, `${variant}-${scene}.png`), fullPage: true });
      }
    }
    report.interaction.push('all five palettes: 38 keys, long names, empty and failure');
    await page.goto(`${base}?variant=A`);
    await page.emulateMedia({ reducedMotion: 'reduce' });
    await page.locator('[data-key="G"]').hover();
    await page.mouse.down();
    assert.equal(await page.locator('[data-key="G"] .key-face').evaluate(node => getComputedStyle(node).transform), 'none');
    await page.mouse.up();
    await page.locator('[data-key="G"]').focus();
    await page.keyboard.press('Space');
    assert.match(await page.locator('#result').textContent(), /已模拟选择/);
    report.interaction.push('reduced motion and focused Space activation');
    assert.deepEqual(errors, []);
    const entries = [['current', '当前石墨 · 0.5.5 配色对照'], ['A', 'A 冰川白'], ['B', 'B 雾松'], ['C', 'C 墨金'], ['D', 'D 深潮'], ['E', 'E 云霞']];
    const overview = await browser.newPage({ viewport: { width: 1800, height: 1440 }, deviceScaleFactor: 1 });
    await overview.setContent(`<html lang="zh-CN"><meta charset="utf-8"><style>*{box-sizing:border-box;letter-spacing:0}body{margin:0;padding:40px;background:#f6f7f9;color:#24272c;font-family:-apple-system,BlinkMacSystemFont,'PingFang SC',sans-serif}header{display:flex;align-items:baseline;justify-content:space-between;margin-bottom:24px}h1{font-size:28px;margin:0}header p{font-size:16px;color:#65707a;margin:0}main{display:grid;grid-template-columns:1fr 1fr;gap:24px 28px}figure{margin:0}figcaption{font-size:18px;margin:0 0 12px}img{width:100%;height:auto;display:block}footer{margin-top:24px;color:#65707a;font-size:15px}</style><header><h1>AppSwitcher · 皮肤方案</h1><p>同一布局 / 同一组图标 / 同一选中目标</p></header><main>${entries.map(([id, title]) => `<figure><figcaption>${title}</figcaption><img src="data:image/png;base64,${readFileSync(join(output, `${id}-panel.png`)).toString('base64')}" alt="${title}"></figure>`).join('')}</main><footer>视觉 Demo，尚未集成。应用图标为本机公开资源；应用列表为固定样例，不是运行状态。</footer></html>`);
    await overview.evaluate(() => Promise.all([...document.images].map(image => image.decode())));
    await overview.screenshot({ path: join(output, 'overview.png'), fullPage: true });
    writeFileSync(join(output, 'verification.json'), JSON.stringify(report, null, 2) + '\n');
    console.log(JSON.stringify({ status: 'PASS', browser: report.browser, palettes: report.palette.length, viewportChecks: report.layouts.length, interaction: report.interaction, screenshots: output }, null, 2));
  } finally {
    await browser.close();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
