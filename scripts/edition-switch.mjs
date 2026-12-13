// 通常版とやさしい版はホストが別なので、ビルド後に各ページのヘッダーへ
// 「通常版 / やさしい版」の切り替えを入れる。相手の版に同じパスのページがあればそこへ、なければトップへ飛ぶ。
import { globSync, readFileSync, writeFileSync } from 'node:fs';
import { otherEdition } from '../config/editions.mjs';

export const pagePathOf = (htmlFile, outDir) =>
  `/${htmlFile.slice(outDir.length + 1).replace(/\\/g, '/').replace(/index\.html$/, '')}`;

export const sourcePathOf = (mdFile, srcDir) => {
  const stem = mdFile.slice(srcDir.length + 1).replace(/\\/g, '/').replace(/\.md$/, '');
  return stem === 'index' ? '/' : `/${stem}/`;
};

export function switchHtml(edition, pagePath, otherPages) {
  const other = otherEdition(edition);
  const otherHref = `${other.siteUrl}${otherPages.has(pagePath) ? pagePath : '/'}`;
  const link = (e) =>
    e.id === edition.id
      ? `<a href="${pagePath}" aria-current="page">${e.label}</a>`
      : `<a href="${otherHref}">${e.label}</a>`;
  const [first, second] = edition.id === 'main' ? [edition, other] : [other, edition];
  return `<nav class="edition-switch" aria-label="版の切り替え">${link(first)}${link(second)}</nav>`;
}

export function injectSwitch(html, nav) {
  if (html.includes('class="edition-switch"')) return html;
  return html.replace('<div class="header-actions">', `${nav}<div class="header-actions">`);
}

// テーマの題名は img と裸のテキストなので、そのままでは省略記号を付けられない
export function wrapTitle(html) {
  return html.replace(
    /(<a [^>]*class="header-title"[^>]*>[\s\S]*?<img [^>]*\/>)\s*([^<\s][^<]*?)\s*<\/a>/,
    '$1<span class="header-title-text">$2</span></a>'
  );
}

export function editionSwitch(edition) {
  const other = otherEdition(edition);
  const otherPages = new Set(globSync(`${other.srcDir}/**/*.md`).map((f) => sourcePathOf(f, other.srcDir)));
  let pages = 0;
  for (const file of globSync(`${edition.outDir}/**/*.html`)) {
    const html = readFileSync(file, 'utf8');
    const next = wrapTitle(injectSwitch(html, switchHtml(edition, pagePathOf(file, edition.outDir), otherPages)));
    if (next !== html) {
      writeFileSync(file, next);
      pages++;
    }
  }
  return { pages };
}
