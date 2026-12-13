// Safari は word-break: auto-phrase に未対応なので、文節の境界をビルド時に <wbr> で入れ、CSS の keep-all でそれ以外の和文の改行を止める。
import { globSync, readFileSync, writeFileSync } from 'node:fs';
import { loadDefaultJapaneseParser } from 'budoux';

const parser = loadDefaultJapaneseParser();
const HEADING = /(<h([1-3]) id="[^"]*">)([^<]+)(<\/h\2>)/g;

const decode = (s) =>
  s
    .replace(/&#x([0-9a-fA-F]+);/g, (_, h) => String.fromCodePoint(parseInt(h, 16)))
    .replace(/&#(\d+);/g, (_, d) => String.fromCodePoint(Number(d)))
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&amp;', '&');

const escape = (s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

export function phraseBreakHtml(html) {
  let headings = 0;
  const out = html.replace(HEADING, (m, open, _level, text, close) => {
    const phrases = parser.parse(decode(text));
    if (phrases.length < 2) return m;
    headings++;
    return open + phrases.map(escape).join('<wbr>') + close;
  });
  return { html: out, headings };
}

export function phraseBreak(outDir = 'dist') {
  let pages = 0;
  let headings = 0;
  for (const file of globSync(`${outDir}/**/*.html`)) {
    const r = phraseBreakHtml(readFileSync(file, 'utf8'));
    if (r.headings === 0) continue;
    writeFileSync(file, r.html);
    pages++;
    headings += r.headings;
  }
  return { pages, headings };
}
