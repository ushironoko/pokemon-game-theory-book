// ビルド出力の検証。ox-content は mermaid の描画に失敗するとフェンスをコードブロックの
// まま残すため、ソースと生成HTMLを突き合わせて不一致ならビルドを失敗させる。
// あわせて次を検証する:
//   - :::note → .ox-container--note の変換数
//   - <MoonPlay> の目印の数と、目印の直後にハイライト済みのコードブロックがあること
//   - 数式($…$ / $$…$$)が KaTeX で組版され、組版エラーと本文に残った $ がないこと
//   - moonbit の未ハイライトブロックが残っていないこと(highlight-fallback)
//   - 前後ページリンク、検索インデックス、MoonPlay ランナーの出力
//   - Cloudflare Web Analytics ビーコンの全ページ挿入(theme.embed.head)
//   - ```chart の図の数と、ヘッダーの版の切り替え(scripts/edition-switch.mjs)
//   - サイト内の絶対パスのリンク先が出力にあること(やさしい版から通常版だけにある付録へのリンクなど)
//   - やさしい版に数式と MoonPlay がないこと
// vite.config.ts の closeBundle から呼ばれるほか、単体でも実行できる:
//   node scripts/verify-build.mjs            (通常版)
//   BOOK_EDITION=easy node scripts/verify-build.mjs
import { globSync, readFileSync, existsSync } from 'node:fs';
import { join } from 'node:path';
import { editionOf, otherEdition } from '../config/editions.mjs';

function toHtmlPath(mdFile, SRC) {
  const stem = mdFile.slice(SRC.length + 1).replace(/\.md$/, '');
  return stem === 'index' ? 'index.html' : `${stem}/index.html`;
}

const countFences = (markdown, lang) =>
  (markdown.match(new RegExp(`^\`\`\`${lang}\\b.*$`, 'gm')) ?? []).length;

const stripCode = (markdown) =>
  markdown.replace(/^(```|~~~)[\s\S]*?^\1/gm, '').replace(/`[^`\n]*`/g, '');

export function verifyBuild(edition = editionOf()) {
  const { workDir: SRC, outDir } = edition;
  const otherHost = otherEdition(edition).siteUrl;
  const errors = [];
  const files = globSync(`${SRC}/**/*.md`);
  if (files.length === 0) {
    throw new Error(`[verify-build] ${SRC}/ が空。ビルド順序を確認してください`);
  }

  let pages = 0;
  let mermaidTotal = 0;
  let mathTotal = 0;
  let noteTotal = 0;
  let playTotal = 0;
  let pagerTotal = 0;
  let chartTotal = 0;
  for (const mdFile of files) {
    const htmlPath = join(outDir, toHtmlPath(mdFile, SRC));
    if (!existsSync(htmlPath)) {
      errors.push(`ページ未生成: ${htmlPath} (${mdFile})`);
      continue;
    }
    pages++;
    const md = readFileSync(mdFile, 'utf8');
    const html = readFileSync(htmlPath, 'utf8');

    const mermaidExpected = countFences(md, 'mermaid');
    if (mermaidExpected > 0) {
      const rendered = (html.match(/<div class="ox-mermaid">/g) ?? []).length;
      mermaidTotal += mermaidExpected;
      if (rendered < mermaidExpected) {
        errors.push(
          `mermaid未レンダリング: ${htmlPath} (期待 ${mermaidExpected}, 実際 ${rendered})` +
            ' mmdc/headless Chromium が見つからない可能性があります'
        );
      }
      if (/data-language="mermaid"/.test(html)) {
        errors.push(`mermaidフェンスがコードブロックのまま: ${htmlPath}`);
      }
    }

    const noteExpected = (md.match(/^:::note/gm) ?? []).length;
    if (noteExpected > 0) {
      const rendered = (html.match(/class="ox-container ox-container--note"/g) ?? []).length;
      noteTotal += noteExpected;
      if (rendered !== noteExpected) {
        errors.push(`:::note 未変換: ${htmlPath} (期待 ${noteExpected}, 実際 ${rendered})`);
      }
    }

    const playExpected = (md.match(/^<div class="moon-play" data-snippet=/gm) ?? []).length;
    if (playExpected > 0) {
      const markers = (html.match(/<div class="moon-play" data-snippet="[^"]+"><\/div>/g) ?? []).length;
      playTotal += playExpected;
      if (markers !== playExpected) {
        errors.push(`MoonPlay の目印の数が不一致: ${htmlPath} (期待 ${playExpected}, 実際 ${markers})`);
      }
      const followed = (
        html.match(/<div class="moon-play" data-snippet="[^"]+"><\/div>\s*(<div[^>]*>\s*)?<pre class="ox-highlight/g) ?? []
      ).length;
      if (followed !== playExpected) {
        errors.push(`MoonPlay の目印の直後にハイライト済みコードがない: ${htmlPath} (期待 ${playExpected}, 実際 ${followed})`);
      }
    }

    // 数式: KaTeX の組版エラーと、数式として認識されずに本文に残った `$` を検出する
    // (本文では `$` を数式以外に使わない規約)
    if (/\$/.test(stripCode(md))) {
      mathTotal += (html.match(/class="katex"/g) ?? []).length;
      const katexErrors = html.match(/<span class="katex-error"[^>]*>[^<]*/g) ?? [];
      for (const e of katexErrors.slice(0, 5)) {
        errors.push(`数式の組版エラー: ${htmlPath}: ${e.replace(/<[^>]+>/, '').slice(0, 80)}`);
      }
      const text = html
        .replace(/<span class="katex[\s\S]*?<\/annotation><\/semantics><\/math><\/span>/g, '')
        .replace(/<(pre|code|script|style)[\s\S]*?<\/\1>/g, '')
        .replace(/<[^>]+>/g, '');
      const raw = text.match(/.{0,20}\$.{0,20}/g) ?? [];
      for (const r of raw.slice(0, 5)) errors.push(`数式として認識されない $: ${htmlPath}: ${r.trim()}`);
    }

    if (html.includes('<pre><code class="language-moonbit">')) {
      errors.push(`moonbit が未ハイライト: ${htmlPath}`);
    }

    if (!html.includes('static.cloudflareinsights.com/beacon.min.js')) {
      errors.push(`Web Analytics ビーコン未挿入: ${htmlPath}`);
    }

    const chartExpected = (md.match(/^<figure class="fig fig--/gm) ?? []).length;
    chartTotal += chartExpected;
    const chartRendered = (html.match(/<figure class="fig fig--/g) ?? []).length;
    if (chartRendered !== chartExpected) {
      errors.push(`図の数が不一致: ${htmlPath} (期待 ${chartExpected}, 実際 ${chartRendered})`);
    }
    if (/language-chart/.test(html)) errors.push(`chart フェンスがコードブロックのまま: ${htmlPath}`);

    if (!html.includes(`<nav class="edition-switch"`) || !html.includes(`href="${otherHost}/`)) {
      errors.push(`版の切り替えがない: ${htmlPath}`);
    }

    for (const [, href] of html.matchAll(/href="(\/[^"#?]*)/g)) {
      const target = join(outDir, decodeURIComponent(href), href.endsWith('/') ? 'index.html' : '');
      if (!existsSync(target)) errors.push(`リンク先がない: ${htmlPath} → ${href}`);
    }

    if (html.includes('class="pager"')) pagerTotal++;
  }

  if (!edition.math && mathTotal > 0) errors.push(`${edition.label}に数式が ${mathTotal} 個ある`);
  if (!edition.moonPlay && playTotal > 0) errors.push(`${edition.label}に MoonPlay が ${playTotal} 個ある`);

  if (pagerTotal === 0) {
    errors.push('前後ページリンクが1ページも出力されていない (ssg.pagination)');
  }
  if (!existsSync(join(outDir, 'search-index.json'))) {
    errors.push(`検索インデックス未生成: ${outDir}/search-index.json`);
  }
  const statics = edition.moonPlay
    ? ['moonplay/runner.js', 'moonplay/onig.wasm', 'katex/katex.min.css', 'logo.svg', 'ogp.png']
    : ['logo.svg', 'ogp.png'];
  for (const f of statics) {
    if (!existsSync(join(outDir, f))) errors.push(`静的ファイル未出力: ${outDir}/${f}`);
  }

  if (errors.length > 0) {
    throw new Error(`[verify-build] ${errors.length}件の問題:\n  - ${errors.join('\n  - ')}`);
  }
  return { pages, mermaid: mermaidTotal, math: mathTotal, notes: noteTotal, plays: playTotal, pagers: pagerTotal, charts: chartTotal };
}

if (process.argv[1] && process.argv[1].endsWith('verify-build.mjs')) {
  const r = verifyBuild();
  console.log(
    `[verify-build] OK: ${r.pages} pages, ${r.mermaid} mermaid, ${r.math} math, ${r.notes} notes, ${r.plays} plays, ${r.charts} charts, ${r.pagers} pagers`
  );
}
