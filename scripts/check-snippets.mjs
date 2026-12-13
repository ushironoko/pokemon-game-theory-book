// src/snippets/**/*.mbt を、本番と同じブラウザ内コンパイラ(public/moonplay/runner.js)で
// headless Chromium 上でコンパイル・実行する。エラーと警告はどちらも失敗として扱う。
// 事前に bun run build:moonplay を実行しておく。並列に複数起動してよい。
// 使い方: node scripts/check-snippets.mjs [chNN/name ...] (省略時は全件)
import { existsSync, globSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import puppeteer from 'puppeteer';

const root = new URL('..', import.meta.url).pathname;
const runner = join(root, 'public/moonplay/runner.js');
if (!existsSync(runner)) {
  console.error('public/moonplay/runner.js がありません。bun run build:moonplay を先に実行してください');
  process.exit(2);
}
const args = process.argv.slice(2);
const files = args.length > 0
  ? args.map((s) => join(root, 'src/snippets', `${s.replace(/\.mbt$/, '')}.mbt`))
  : globSync(join(root, 'src/snippets/*/*.mbt')).sort();

const HARNESS = `<!doctype html><html><head><meta charset="utf-8"></head><body>
<script type="module">
import { runMoonBit } from '/moonplay/runner.js';
window.runMoonBit = runMoonBit;
window.ready = true;
</script></body></html>`;

const browser = await puppeteer.launch({ headless: true });
const page = await browser.newPage();
page.on('pageerror', (e) => console.error('pageerror:', e.message));
await page.setRequestInterception(true);
page.on('request', (req) => {
  const u = new URL(req.url());
  if (u.hostname !== 'book.test') return req.abort();
  if (u.pathname === '/') return req.respond({ status: 200, contentType: 'text/html; charset=utf-8', body: HARNESS });
  const f = join(root, 'public', u.pathname);
  if (!existsSync(f)) return req.respond({ status: 404, body: '' });
  const type = f.endsWith('.js') ? 'text/javascript' : f.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream';
  req.respond({ status: 200, contentType: type, body: readFileSync(f) });
});
await page.goto('http://book.test/');
await page.waitForFunction('window.ready === true', { timeout: 60000 });

let failed = 0;
for (const file of files) {
  const name = file.slice(join(root, 'src/snippets').length + 1);
  console.log(`=== ${name}`);
  if (!existsSync(file)) {
    console.log('  !! ファイルがありません');
    failed++;
    continue;
  }
  const code = readFileSync(file, 'utf8');
  const t0 = Date.now();
  const r = await page.evaluate((c) => window.runMoonBit(c), code);
  const ms = Date.now() - t0;
  const warnings = (r.diagnostics ?? []).filter((d) => d.level !== 'error');
  for (const d of r.diagnostics ?? []) {
    console.log(`  ${d.level} ${d.start ? `${d.start.line}:${d.start.col}` : ''} ${d.message.replace(/\n/g, ' ')}`);
  }
  if (r.kind === 'success') {
    for (const line of r.output.replace(/\n$/, '').split('\n')) console.log(`  ${line}`);
    console.log(`  (${ms} ms)`);
    if (warnings.length > 0) {
      console.log(`  !! 警告があります: ${name}`);
      failed++;
    }
  } else {
    console.log(`  !! FAILED (${r.stage}): ${name}`);
    if (r.message) console.log(`  ${r.message.replace(/\n/g, '\n  ')}`);
    failed++;
  }
}
await browser.close();
console.log(`[check-snippets] ${files.length} 件中 ${failed} 件失敗`);
process.exit(failed > 0 ? 1 : 0);
