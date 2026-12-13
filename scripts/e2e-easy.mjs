// やさしい版の機能スモークテスト。事前に bun run build:easy で dist-easy/ を作っておく。
// サーバは起動せず、headless Chromium のリクエストを横取りして dist-easy/ のファイルを返す。
// 使い方: node scripts/e2e-easy.mjs
import { existsSync, globSync, mkdirSync, readFileSync, statSync } from 'node:fs';
import { extname, join } from 'node:path';
import puppeteer from 'puppeteer';
import { EDITIONS } from '../config/editions.mjs';

const root = new URL('..', import.meta.url).pathname;
const DIST = join(root, EDITIONS.easy.outDir);
const SHOT = process.env.E2E_SHOT_DIR ?? join(root, '.e2e-shots');
const MAIN = EDITIONS.main.siteUrl;
const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript',
  '.css': 'text/css',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.json': 'application/json',
  '.woff2': 'font/woff2',
};
const results = [];
const ok = (name, cond, extra = '') => results.push(`${cond ? 'PASS' : 'FAIL'} ${name}${extra ? `: ${extra}` : ''}`);

mkdirSync(SHOT, { recursive: true });
const browser = await puppeteer.launch({ headless: true });
const page = await browser.newPage();
await page.setViewport({ width: 1360, height: 900 });
const pageErrors = [];
page.on('pageerror', (e) => pageErrors.push(e.message));
await page.setRequestInterception(true);
page.on('request', (req) => {
  const u = new URL(req.url());
  if (u.hostname !== 'book.test') return req.abort();
  let f = join(DIST, decodeURIComponent(u.pathname));
  if (existsSync(f) && statSync(f).isDirectory()) f = join(f, 'index.html');
  if (!existsSync(f)) return req.respond({ status: 404, body: '' });
  req.respond({ status: 200, contentType: TYPES[extname(f)] ?? 'application/octet-stream', body: readFileSync(f) });
});

const pages = globSync(`${DIST}/**/index.html`).map((f) => `/${f.slice(DIST.length + 1).replace(/index\.html$/, '')}`);

// --- はじめに ---
await page.goto('http://book.test/', { waitUntil: 'networkidle0' });
ok('index h1', (await page.$eval('article h1', (e) => e.textContent.trim()).catch(() => '')) === 'はじめに');
const sidebar = await page.$eval('.sidebar', (e) => e.textContent).catch(() => '');
for (const g of ['Part I: 読み合いを表にする', 'Part V: AIと比べる', '付録']) ok(`sidebar group ${g}`, sidebar.includes(g));
ok('all 28 chapters built', pages.filter((p) => /\/\d\d-/.test(p)).length === 28, `${pages.length} pages`);

// --- 章ページ: 図と版の切り替え ---
await page.goto('http://book.test/model/04-mixed-strategy/', { waitUntil: 'networkidle0' });
const figs = await page.$$eval('article figure.fig', (fs) =>
  fs.map((f) => {
    const r = f.getBoundingClientRect();
    return { w: r.width, h: r.height };
  })
);
ok('chapter has 4+ charts that render', figs.length >= 4 && figs.every((f) => f.w > 200 && f.h > 60), JSON.stringify(figs.slice(0, 2)));
const cellBg = await page.$$eval('article .fig-cell.pos, article .fig-cell.neg', (cs) => cs.map((c) => getComputedStyle(c).backgroundColor));
ok('matrix cells are colored', cellBg.length > 0 && cellBg.every((b) => b !== 'rgba(0, 0, 0, 0)'), cellBg.slice(0, 2).join(' '));
const sw = await page.$$eval('.edition-switch a', (as) => as.map((a) => ({ t: a.textContent, href: a.getAttribute('href'), cur: a.getAttribute('aria-current') })));
ok(
  'switch links to the same chapter of the main edition',
  sw.length === 2 && sw[0].t === '通常版' && sw[0].href === `${MAIN}/model/04-mixed-strategy/` && sw[1].cur === 'page',
  JSON.stringify(sw)
);
await page.screenshot({ path: join(SHOT, 'easy-light-chapter.png') });

// --- 数式・コードがないこと(全ページ) ---
let formulaPages = [];
for (const p of pages) {
  const html = readFileSync(join(DIST, p, 'index.html'), 'utf8');
  if (/class="katex"|class="moon-play"|<pre class="ox-highlight/.test(html)) formulaPages.push(p);
}
ok('no formulas or code blocks', formulaPages.length === 0, formulaPages.slice(0, 3).join(' '));

// --- ダークテーマ ---
await page.emulateMediaFeatures([{ name: 'prefers-color-scheme', value: 'dark' }]);
await page.goto('http://book.test/model/03-saddle-point/', { waitUntil: 'networkidle0' });
const ink = await page.$eval('article figure.fig svg text, article .fig-cell', (e) => getComputedStyle(e).color).catch(() => '');
ok('charts follow the dark theme', /rgb\((2[0-9]{2}|1[5-9][0-9]),/.test(ink), ink);
await page.screenshot({ path: join(SHOT, 'easy-dark-chapter.png') });
await page.emulateMediaFeatures([{ name: 'prefers-color-scheme', value: 'light' }]);

// --- スマートフォン幅: 切り替えが見え、どのページも横にはみ出さない ---
await page.setViewport({ width: 393, height: 852 });
await page.goto('http://book.test/model/01-game/', { waitUntil: 'networkidle0' });
const box = await page.$eval('.edition-switch', (e) => {
  const r = e.getBoundingClientRect();
  return { left: r.left, right: r.right, visible: getComputedStyle(e).display !== 'none' };
});
ok('switch visible on mobile', box.visible && box.left >= 0 && box.right <= 393, JSON.stringify(box));
for (const width of [393, 320]) {
  await page.setViewport({ width, height: 852 });
  await page.goto('http://book.test/model/01-game/', { waitUntil: 'networkidle0' });
  const gap = await page.evaluate(() => {
    const t = document.querySelector('.header-title-text').getBoundingClientRect();
    const s = document.querySelector('.edition-switch').getBoundingClientRect();
    return { gap: Math.round(s.left - t.right), right: Math.round(s.right) };
  });
  ok(`header title clears the switch at ${width}px`, gap.gap >= 8 && gap.right <= width, JSON.stringify(gap));
}
await page.setViewport({ width: 393, height: 852 });
const overflow = [];
for (const p of pages) {
  await page.goto(`http://book.test${p}`, { waitUntil: 'networkidle0' });
  const w = await page.evaluate(() => document.documentElement.scrollWidth);
  if (w > 393) overflow.push(`${p}(${w})`);
}
ok('no horizontal overflow on mobile', overflow.length === 0, overflow.slice(0, 4).join(' '));
await page.goto('http://book.test/model/04-mixed-strategy/', { waitUntil: 'networkidle0' });
await page.screenshot({ path: join(SHOT, 'easy-mobile-chapter.png'), fullPage: true });

// --- 付録と検索 ---
await page.setViewport({ width: 1360, height: 900 });
await page.goto('http://book.test/appendix/glossary/', { waitUntil: 'networkidle0' });
ok('glossary has terms', ((await page.$eval('article', (e) => e.textContent)).match(/章/g) ?? []).length > 40);
const search = readFileSync(join(DIST, 'search-index.json'), 'utf8');
ok('search index built', search.includes('混合戦略'));

ok('no page errors', pageErrors.length === 0, pageErrors.slice(0, 3).join(' / '));
await browser.close();
console.log(results.join('\n'));
const failed = results.filter((r) => r.startsWith('FAIL')).length;
console.log(`[e2e-easy] ${results.length} 件中 ${failed} 件失敗 (スクリーンショット: ${SHOT})`);
process.exit(failed > 0 ? 1 : 0);
