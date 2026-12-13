// サイトの機能スモークテスト。事前に bun run build で dist/ を作っておく。
// サーバは起動せず、headless Chromium のリクエストを横取りして dist/ のファイルを返す。
// 使い方: node scripts/e2e.mjs
import { existsSync, mkdirSync, readFileSync, statSync } from 'node:fs';
import { extname, join } from 'node:path';
import puppeteer from 'puppeteer';

const root = new URL('..', import.meta.url).pathname;
const DIST = join(root, 'dist');
const SHOT = process.env.E2E_SHOT_DIR ?? join(root, '.e2e-shots');
const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript',
  '.css': 'text/css',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.json': 'application/json',
  '.wasm': 'application/wasm',
  '.woff2': 'font/woff2',
  '.woff': 'font/woff',
  '.ttf': 'font/ttf',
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
  req.respond({
    status: 200,
    contentType: TYPES[extname(f)] ?? 'application/octet-stream',
    body: readFileSync(f),
  });
});

const runWidget = async (index) => {
  const widgets = await page.$$('.moon-play');
  const w = widgets[index];
  await w.scrollIntoView();
  await (await w.$('.moon-play__btn--run')).click();
  await page.waitForFunction(
    (i) => /完了|エラー|失敗/.test(document.querySelectorAll('.moon-play__status')[i].textContent),
    { timeout: 90000 },
    index
  );
  return page.evaluate((i) => ({
    status: document.querySelectorAll('.moon-play__status')[i].textContent,
    out: document.querySelectorAll('.moon-play__out')[i].textContent,
  }), index);
};

// --- はじめに ---
await page.goto('http://book.test/', { waitUntil: 'networkidle0' });
ok('index h1', (await page.$eval('article h1', (e) => e.textContent.trim()).catch(() => '')) === 'はじめに');
const sidebar = await page.$eval('.sidebar', (e) => e.textContent).catch(() => '');
for (const g of ['Part I: 対戦をゲームとして書く', 'Part V: 機械学習と比べる', '付録']) {
  ok(`sidebar group ${g}`, sidebar.includes(g));
}
const hello = await runWidget(0);
ok('intro widget runs', hello.status.startsWith('完了') && hello.out.includes('期待利得 = 0'), hello.out.slice(0, 60));

// --- 章ページ: 数式・ウィジェット・編集 ---
await page.goto('http://book.test/model/04-mixed-strategy/', { waitUntil: 'networkidle0' });
ok('katex rendered', (await page.$$('.katex')).length > 50);
ok('no katex error', (await page.$$('.katex-error')).length === 0);
const first = await runWidget(0);
ok('chapter widget runs', first.status.startsWith('完了'), first.status);
const w0 = (await page.$$('.moon-play'))[0];
await (await w0.$('.moon-play__btn:not(.moon-play__btn--run)')).click();
await page.evaluate(() => {
  const ed = document.querySelector('.moon-play__editor');
  ed.value = 'fn main {\n  println("編集後の出力")\n}';
});
const edited = await runWidget(0);
ok('edited code runs', edited.out.includes('編集後の出力'), edited.out.slice(0, 40));
await page.evaluate(() => {
  const ed = document.querySelector('.moon-play__editor');
  ed.value = 'fn main {\n  let x : Int = "a"\n}';
});
const broken = await runWidget(0);
ok('compile error shown', broken.status === 'コンパイルエラー' && broken.out.includes('エラー'), broken.status);
ok('pager present', (await page.$$('.pager a')).length >= 2);
const sw = await page.$$eval('.edition-switch a', (as) => as.map((a) => ({ t: a.textContent, href: a.getAttribute('href'), cur: a.getAttribute('aria-current') })));
ok(
  'switch links to the same chapter of the easy edition',
  sw.length === 2 && sw[0].cur === 'page' && sw[1].t === 'やさしい版' && sw[1].href === 'https://easy-pokemon-game-theory-book.void.app/model/04-mixed-strategy/',
  JSON.stringify(sw)
);
await page.screenshot({ path: join(SHOT, 'light-chapter.png') });

// --- ダークテーマ ---
await page.emulateMediaFeatures([{ name: 'prefers-color-scheme', value: 'dark' }]);
await page.goto('http://book.test/solve/06-linear-programming/', { waitUntil: 'networkidle0' });
await page.screenshot({ path: join(SHOT, 'dark-chapter.png') });
ok('mermaid or svg figures render', (await page.$$('article svg')).length > 0);

// --- 付録と検索 ---
await page.goto('http://book.test/appendix/glossary/', { waitUntil: 'networkidle0' });
ok('glossary has terms', ((await page.$eval('article', (e) => e.textContent)).match(/章\]?/g) ?? []).length > 100);
await page.goto('http://book.test/appendix/notation/', { waitUntil: 'networkidle0' });
ok(
  'switch falls back to the easy top page',
  (await page.$eval('.edition-switch a:not([aria-current])', (a) => a.getAttribute('href')).catch(() => '')) ===
    'https://easy-pokemon-game-theory-book.void.app/'
);
const search = JSON.parse(readFileSync(join(DIST, 'search-index.json'), 'utf8'));
ok('search index built', JSON.stringify(search).includes('ナッシュ均衡'));

// --- 見出しの折り返し(スマートフォン幅) ---
await page.setViewport({ width: 393, height: 852 });
await page.goto('http://book.test/model/01-game/', { waitUntil: 'networkidle0' });
const titleGap = await page.evaluate(() => {
  const t = document.querySelector('.header-title-text').getBoundingClientRect();
  const s = document.querySelector('.edition-switch').getBoundingClientRect();
  return Math.round(s.left - t.right);
});
ok('header title clears the switch on mobile', titleGap >= 8, `${titleGap}px`);
await page.goto('http://book.test/model/03-saddle-point/', { waitUntil: 'networkidle0' });
const headingLines = await page.$$eval('article h1, article h2, article h3', (hs) =>
  hs.map((h) => {
    const chars = [];
    let wbr = false;
    const walk = (node) => {
      for (const n of node.childNodes) {
        if (n.nodeType === Node.TEXT_NODE) {
          for (let i = 0; i < n.length; i++) {
            const r = document.createRange();
            r.setStart(n, i);
            r.setEnd(n, i + 1);
            const rect = r.getClientRects()[0];
            chars.push({ c: n.data[i], top: rect ? rect.top : null, wbr });
            wbr = false;
          }
        } else if (n.nodeName === 'WBR') {
          wbr = true;
        } else {
          walk(n);
        }
      }
    };
    walk(h);
    const lines = [''];
    const bad = [];
    let top = null;
    chars.forEach((ch, k) => {
      if (ch.top !== null && top !== null && ch.top > top + 4 && !/\s/.test(ch.c)) {
        const prev = chars[k - 1]?.c ?? '';
        if (!ch.wbr && !/[\s\-/・、。]/.test(prev)) bad.push(`${lines.at(-1).slice(-3)}|${ch.c}`);
        lines.push('');
      }
      if (ch.top !== null && !/\s/.test(ch.c)) top = ch.top;
      lines[lines.length - 1] += ch.c;
    });
    return { lines, bad };
  })
);
const badBreaks = headingLines.flatMap((h) => h.bad);
ok('headings wrap at phrase boundaries', badBreaks.length === 0, badBreaks.slice(0, 3).join(' / '));
const saddle = headingLines.find((h) => h.lines.join('').includes('一致するとき'));
ok(
  'saddle heading keeps words whole',
  !!saddle && saddle.lines.length > 1 && ['マックスミニ', 'ミニマックス', '一致する'].every((w) => saddle.lines.some((l) => l.includes(w))),
  saddle?.lines.join(' | ')
);

ok('no page errors', pageErrors.length === 0, pageErrors.slice(0, 3).join(' / '));
await browser.close();
console.log(results.join('\n'));
const failed = results.filter((r) => r.startsWith('FAIL')).length;
console.log(`[e2e] ${results.length} 件中 ${failed} 件失敗 (スクリーンショット: ${SHOT})`);
process.exit(failed > 0 ? 1 : 0);
