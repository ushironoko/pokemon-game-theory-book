// tree-sitter 文法の無い言語は ox-content が <pre><code class="language-*"> のまま出力する。
// SSG 後の dist HTML を走査し、該当ブロックだけを Shiki でハイライトして
// ox-content 本体と同一の CSS 変数(--octc-syntax-*)の markup に置き換える。
import { globSync, readFileSync, writeFileSync } from 'node:fs';
import { createHighlighter, createCssVariablesTheme } from 'shiki';
import moonbit from 'shiki/langs/moonbit.mjs';

const LANGS = [...moonbit];
export const FALLBACK_LANGS = ['moonbit'];

const VARIABLE_DEFAULTS = {
  foreground: '#e6edf3',
  background: '#0d1117',
  'token-comment': '#8b949e',
  'token-constant': '#79c0ff',
  'token-function': '#d2a8ff',
  'token-keyword': '#ff7b72',
  'token-parameter': '#ffa657',
  'token-punctuation': '#c9d1d9',
  'token-string': '#a5d6ff',
  'token-link': '#a5d6ff',
  'token-string-expression': '#a5d6ff',
};

const decodeEntities = (s) =>
  s
    .replace(/&#x([0-9a-fA-F]+);/g, (_, h) => String.fromCodePoint(parseInt(h, 16)))
    .replace(/&#(\d+);/g, (_, d) => String.fromCodePoint(Number(d)))
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&amp;', '&');

const PATTERN = new RegExp(
  `<pre><code class="language-(${FALLBACK_LANGS.join('|')})">([\\s\\S]*?)</code></pre>`,
  'g'
);

export async function highlightFallback(outDir = 'dist') {
  const highlighter = await createHighlighter({
    themes: [
      createCssVariablesTheme({
        name: 'css-variables',
        variablePrefix: '--octc-syntax-',
        variableDefaults: VARIABLE_DEFAULTS,
        fontStyle: true,
      }),
    ],
    langs: LANGS,
  });
  let blocks = 0;
  const langs = new Set();
  try {
    for (const path of globSync(`${outDir}/**/*.html`)) {
      const html = readFileSync(path, 'utf8');
      const next = html.replace(PATTERN, (_whole, lang, body) => {
        blocks++;
        langs.add(lang);
        const code = decodeEntities(body).replace(/\n$/, '');
        return highlighter
          .codeToHtml(code, { lang, theme: 'css-variables' })
          .replace('class="shiki css-variables"', 'class="ox-highlight css-variables"')
          .replace(/\n$/, '');
      });
      if (next !== html) writeFileSync(path, next);
    }
  } finally {
    highlighter.dispose();
  }
  return { blocks, langs: [...langs] };
}

if (process.argv[1] && process.argv[1].endsWith('highlight-fallback.mjs')) {
  const r = await highlightFallback();
  console.log(
    `[highlight-fallback] ${r.blocks} blocks highlighted (${r.langs.join(', ') || 'none'})`
  );
}
