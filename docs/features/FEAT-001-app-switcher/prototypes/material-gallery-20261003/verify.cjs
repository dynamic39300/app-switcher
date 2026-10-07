const { chromium } = require('playwright');
const { PNG } = require('pngjs');
const { readFileSync, writeFileSync, mkdirSync } = require('node:fs');
const { join } = require('node:path');
const { pathToFileURL } = require('node:url');
const assert = require('node:assert/strict');

// Isolated browser checks. No native switching, settings access or global key events.
const output = join(__dirname, 'previews');
const base = pathToFileURL(join(__dirname, 'index.html')).href;
const variants = ['A', 'B', 'C', 'D'];
const textSelectors = '.key-name,.key-letter,.panel-brand strong,.panel-brand>span,#panel-theme-label,#settings>span,#selected-name,#result';
function luminance(rgb) {
  const [r, g, b] = rgb.map(value => value / 255).map(value => value <= .04045 ? value / 12.92 : ((value + .055) / 1.055) ** 2.4);
  return .2126 * r + .7152 * g + .0722 * b;
}
function contrast(a, b) {
  const [light, dark] = [luminance(a), luminance(b)].sort((x, y) => y - x);
  return (light + .05) / (dark + .05);
}
async function ready(page) {
  await page.evaluate(async () => {
    await Promise.all([...document.images].map(image => image.decode()));
    await document.fonts.ready;
    const background = getComputedStyle(document.querySelector('.stage')).backgroundImage;
    if (background.startsWith('url(')) {
      const image = new Image();
      image.src = background.slice(5, -2);
      await image.decode();
    }
  });
}
async function renderedContrast(page) {
  const samples = await page.locator(textSelectors).evaluateAll(nodes => {
    const panel = document.querySelector('.panel').getBoundingClientRect();
    return nodes.filter(node => node.textContent.trim()).map(node => {
      const rect = node.getBoundingClientRect();
      return { text: node.textContent, color: getComputedStyle(node).color.match(/[\d.]+/g).slice(0, 3).map(Number), x: rect.x - panel.x, y: rect.y - panel.y, width: rect.width, height: rect.height };
    });
  });
  // Remove glyphs without changing layout/background, then inspect the composited pixels beneath them.
  const mask = await page.addStyleTag({ content: `${textSelectors}{color:transparent!important;text-shadow:none!important}` });
  const png = PNG.sync.read(await page.locator('.panel').screenshot({ animations: 'disabled' }));
  await mask.evaluate(node => node.remove());
  return samples.map(sample => {
    let minimum = Infinity;
    for (let y = Math.ceil(sample.y) + 1; y < Math.min(png.height, sample.y + sample.height - 1); y += 2) {
      for (let x = Math.ceil(sample.x) + 1; x < Math.min(png.width, sample.x + sample.width - 1); x += 2) {
        if (x < 0 || y < 0) continue;
        const index = (y * png.width + x) * 4;
        minimum = Math.min(minimum, contrast(sample.color, [...png.data.subarray(index, index + 3)]));
      }
    }
    return { text: sample.text, minimum: Number(minimum.toFixed(2)) };
  });
}
async function geometry(page) {
  return page.evaluate(() => ({
    overflow: document.documentElement.scrollWidth > innerWidth,
    brokenImages: [...document.images].filter(image => !image.complete || !image.naturalWidth).length,
    controlsOutside: ['.panel-brand', '.panel-actions', '.baseline-toggle', '.preview-options', '.cycle-bar'].filter(selector => {
      const rect = document.querySelector(selector).getBoundingClientRect();
      return rect.left < 0 || rect.right > innerWidth + 1;
    }),
    clippedLabels: [...document.querySelectorAll('.key-name')].filter(node => {
      const rect = node.getBoundingClientRect();
      const face = node.closest('.key-face').getBoundingClientRect();
      return rect.height < 13 || rect.bottom > face.bottom + 1;
    }).length
  }));
}

(async () => {
  mkdirSync(output, { recursive: true });
  const browser = await chromium.launch({ headless: true, executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' });
  const errors = [];
  const report = { browser: browser.version(), contrast: [], layouts: [], interactions: [], limitations: 'Sampled composited text contrast for fixed demo content; not a complete WCAG or native macOS audit.' };
  try {
    const page = await browser.newPage({ viewport: { width: 1440, height: 1000 }, deviceScaleFactor: 1 });
    page.on('pageerror', error => errors.push(error.message));
    for (const variant of variants) {
      await page.goto(`${base}?variant=${variant}`);
      for (const wallpaper of ['silver', 'graphite', 'landscape', 'white', 'black']) {
        await page.locator('#wallpaper').selectOption(wallpaper);
        await ready(page);
        const samples = await renderedContrast(page);
        report.contrast.push({ variant, wallpaper, minimum: Math.min(...samples.map(item => item.minimum)), failures: samples.filter(item => item.minimum < 4.5) });
        if (wallpaper === 'silver') {
          await page.screenshot({ path: join(output, `${variant}-desktop.png`), fullPage: true });
          await page.locator('.stage').screenshot({ path: join(output, `${variant}-stage.png`) });
        }
        if (variant === 'A' && wallpaper === 'landscape') await page.locator('.stage').screenshot({ path: join(output, 'A-landscape.png') });
      }
      for (const width of [390, 900, 1920]) {
        const device = await browser.newPage({ viewport: { width, height: width === 390 ? 1000 : 1080 }, deviceScaleFactor: 1 });
        await device.goto(`${base}?variant=${variant}`);
        await ready(device);
        report.layouts.push({ variant, width, ...await geometry(device) });
        if (width === 390) await device.screenshot({ path: join(output, `${variant}-mobile.png`), fullPage: true });
        await device.close();
      }
    }
    report.typeHierarchy = await page.evaluate(() => Object.fromEntries(['body', 'h1', 'h2'].map(selector => [selector, getComputedStyle(document.querySelector(selector)).fontSize])));
    writeFileSync(join(output, 'verification.json'), JSON.stringify(report, null, 2) + '\n');
    await page.goto(`${base}?variant=A`);
    await ready(page);
    const before = await page.locator('.panel').screenshot();
    await page.locator('#wallpaper-position').fill('0');
    const after = await page.locator('.panel').screenshot();
    assert.ok(!before.equals(after), 'wallpaper movement must change the actual translucent panel');
    report.interactions.push('wallpaper movement changes composited panel pixels');
    await page.locator('#opaque').check();
    assert.equal(await page.locator('.panel').evaluate(node => getComputedStyle(node).backdropFilter), 'none');
    const opaqueBefore = await page.locator('.panel').screenshot();
    await page.locator('#wallpaper-position').fill('100');
    const opaqueAfter = await page.locator('.panel').screenshot();
    // Sample flat empty-key interiors; text rasterization and rounded corners are excluded.
    const opaqueA = PNG.sync.read(opaqueBefore);
    const opaqueB = PNG.sync.read(opaqueAfter);
    const emptyCenters = await page.locator('.key.empty').evaluateAll(nodes => {
      const panel = document.querySelector('.panel').getBoundingClientRect();
      return nodes.map(node => { const rect = node.getBoundingClientRect(); return { x: Math.round(rect.x - panel.x + rect.width / 2), y: Math.round(rect.y - panel.y + rect.height / 2) }; });
    });
    for (const { x, y } of emptyCenters) {
      const index = (y * opaqueA.width + x) * 4;
      for (let channel = 0; channel < 3; channel++) assert.ok(Math.abs(opaqueA.data[index + channel] - opaqueB.data[index + channel]) <= 1, 'opaque empty-key background changed');
    }
    report.interactions.push('reduced transparency removes blur and isolates interior from wallpaper');
    await page.locator('#opaque').uncheck();
    const key = page.locator('[data-key="G"]');
    await key.hover();
    await page.mouse.down();
    await key.locator('.key-face').evaluate(node => Promise.all(node.getAnimations().map(animation => animation.finished)));
    assert.notEqual(await key.locator('.key-face').evaluate(node => getComputedStyle(node).transform), 'none');
    await page.mouse.up();
    assert.match(await page.locator('#result').textContent(), /已模拟选择/);
    await page.keyboard.press('KeyW');
    assert.equal(await page.locator('#selected-name').textContent(), '微信');
    await page.keyboard.press('ArrowRight');
    await page.reload();
    assert.equal(await page.locator('.panel').getAttribute('data-theme'), 'B');
    await page.locator('#baseline').check();
    assert.equal(await page.locator('.panel').getAttribute('data-theme'), 'current');
    await page.locator('#baseline').uncheck();
    await page.locator('#settings').click();
    assert.equal(await page.locator('#settings-dialog').evaluate(node => node.open), true);
    await page.keyboard.press('Escape');
    await page.locator('#dismiss').click();
    await page.locator('#reopen').click();
    await page.locator('[data-key="G"]').dragTo(page.locator('[data-key="Q"]'));
    assert.match(await page.locator('[data-key="Q"]').getAttribute('aria-label'), /Google Chrome/);
    await page.locator('#reset').click();
    assert.match(await page.locator('[data-key="G"]').getAttribute('aria-label'), /Google Chrome/);
    report.interactions.push('mouse press/release, keyboard, material cycle, URL reload, baseline, dialog, reopen, drag/reset');
    for (const variant of variants) {
      await page.goto(`${base}?variant=${variant}`);
      for (const scene of ['dense', 'long', 'empty', 'error']) {
        await page.locator('#scene').selectOption(scene);
        await ready(page);
        assert.equal(await page.locator('.key:visible').count(), scene === 'dense' ? 38 : scene === 'empty' ? 0 : 26);
        if (scene === 'error') assert.match(await page.locator('#result').textContent(), /未能切换/);
        if (scene !== 'empty') assert.equal((await geometry(page)).clippedLabels, 0);
        if (variant === 'A') await page.screenshot({ path: join(output, `A-${scene}.png`), fullPage: true });
      }
    }
    report.interactions.push('all four materials: 38 keys, long names, empty, failure');
    await page.goto(`${base}?variant=A`);
    await page.emulateMedia({ reducedMotion: 'reduce' });
    await page.locator('[data-key="G"]').hover();
    await page.mouse.down();
    assert.equal(await page.locator('[data-key="G"] .key-face').evaluate(node => getComputedStyle(node).transform), 'none');
    await page.mouse.up();
    await page.locator('[data-key="G"]').focus();
    await page.keyboard.press('Space');
    assert.match(await page.locator('#result').textContent(), /已模拟选择/);
    report.interactions.push('reduced motion and focused Space activation');
    const overview = await browser.newPage({ viewport: { width: 1800, height: 1180 }, deviceScaleFactor: 1 });
    const entries = [['A', '曜石玻璃', '黑色 / 磨砂透光'], ['B', '钛银缎面', '灰色 / 缎面反光'], ['C', '月白陶瓷', '白色 / 微凸瓷面'], ['D', '墨金', '哑光 / 香槟金切边']];
    await overview.setContent(`<html lang="zh-CN"><meta charset="utf-8"><style>*{box-sizing:border-box;letter-spacing:0}body{margin:0;padding:36px;background:#f7f8fa;color:#252b31;font-family:-apple-system,BlinkMacSystemFont,'PingFang SC',sans-serif}header{display:flex;align-items:baseline;justify-content:space-between;margin-bottom:24px}h1{font-size:27px;margin:0}header p{font-size:16px;color:#5e6973;margin:0}main{display:grid;grid-template-columns:1fr 1fr;gap:26px 28px}figure{margin:0}figcaption{display:flex;align-items:baseline;justify-content:space-between;font-size:20px;margin:0 0 10px}small{font-size:15px;color:#5e6973}img{width:100%;height:auto;display:block}footer{margin-top:22px;color:#5e6973;font-size:15px}</style><header><h1>AppSwitcher · 材质方案</h1><p>美观，方便。 / 同一壁纸与应用布局</p></header><main>${entries.map(([id, name, material]) => `<figure><figcaption><span>${id} ${name}</span><small>${material}</small></figcaption><img src="data:image/png;base64,${readFileSync(join(output, `${id}-stage.png`)).toString('base64')}" alt="${name}"></figure>`).join('')}</main><footer>独立视觉 Demo，尚未集成。浏览器材质近似；当前安装版 0.5.5 不变。</footer></html>`);
    await overview.evaluate(() => Promise.all([...document.images].map(image => image.decode())));
    await overview.screenshot({ path: join(output, 'overview.png'), fullPage: true });
    report.errors = errors;
    writeFileSync(join(output, 'verification.json'), JSON.stringify(report, null, 2) + '\n');
    assert.deepEqual(errors, []);
    for (const item of report.layouts) assert.ok(!item.overflow && !item.brokenImages && !item.clippedLabels && !item.controlsOutside.length, JSON.stringify(item));
    for (const item of report.contrast) assert.ok(!item.failures.length, JSON.stringify(item));
    console.log(JSON.stringify({ status: 'PASS', browser: report.browser, backgrounds: report.contrast.length, layouts: report.layouts.length, interactions: report.interactions, screenshots: output }, null, 2));
  } finally { await browser.close(); }
})().catch(error => { console.error(error); process.exitCode = 1; });
