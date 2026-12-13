import { readFileSync, watch } from 'node:fs';
import { defineConfig, type Plugin } from 'vite';
import { oxContent } from '@ox-content/vite-plugin';
import holo from '@ox-content/theme-holo';
import github from '@ox-content/theme-color-github';
import { preprocessDocs } from './scripts/preprocess-docs.mjs';
import { highlightFallback } from './scripts/highlight-fallback.mjs';
import { phraseBreak } from './scripts/phrase-break.mjs';
import { verifyBuild } from './scripts/verify-build.mjs';
import { buildSidebar } from './config/sidebar.mjs';

const SITE_URL = 'https://pokemon-game-theory-book.void.app';
const CF_WEB_ANALYTICS_TOKEN = 'f1d507f665c24d708689f53b419c1f8c';

// SSG・検索・devサーバは srcDir をディスクから直接読むため、
// <MoonPlay> の展開は Vite の transform ではなくビルド前のファイル生成で行う。
function preprocessPlugin(): Plugin {
  return {
    name: 'book:preprocess-docs',
    buildStart() {
      const r = preprocessDocs();
      console.log(`[preprocess-docs] ${r.files} files, ${r.plays} MoonPlay, ${r.asides} asides`);
    },
    configureServer() {
      let timer: ReturnType<typeof setTimeout> | undefined;
      watch('docs', { recursive: true }, (_event, file) => {
        if (!file?.endsWith('.md')) return;
        clearTimeout(timer);
        timer = setTimeout(() => {
          try {
            preprocessDocs();
          } catch (err) {
            console.error('[preprocess-docs]', err);
          }
        }, 100);
      });
    },
  };
}

// SSG の closeBundle より後ろで dist を後処理する。
// highlightFallback は tree-sitter 文法の無い言語を Shiki でハイライトし、
// verifyBuild は mermaid・数式・MoonPlay の変換漏れを検出してビルドを失敗させる。
function postBuildPlugin(): Plugin {
  return {
    name: 'book:post-build',
    apply: 'build',
    async closeBundle() {
      const h = await highlightFallback('dist');
      console.log(
        `[highlight-fallback] ${h.blocks} blocks highlighted (${h.langs.join(', ') || 'none'})`
      );
      const p = phraseBreak('dist');
      console.log(`[phrase-break] ${p.headings} headings in ${p.pages} pages`);
      const v = verifyBuild('dist');
      console.log(
        `[verify-build] OK: ${v.pages} pages, ${v.mermaid} mermaid, ${v.math} math, ${v.notes} notes, ${v.plays} plays, ${v.pagers} pagers`
      );
    },
  };
}

export default defineConfig({
  plugins: [
    preprocessPlugin(),
    oxContent({
      srcDir: '.ox-docs',
      highlight: true,
      mermaid: true,
      math: true,
      cjkEmphasis: true,
      containers: {
        types: {
          note: { title: 'ノート' },
        },
      },
      docs: { enabled: false },
      search: {
        placeholder: '検索',
      },
      i18n: {
        enabled: true,
        defaultLocale: 'ja',
        locales: [{ code: 'ja', name: '日本語' }],
      },
      ssg: {
        siteName: 'ポケモンではじめるゲーム理論',
        siteUrl: SITE_URL,
        ogImage: `${SITE_URL}/ogp.png`,
        lang: 'ja',
        pagination: true,
        theme: [
          holo,
          github,
          {
            aside: true,
            header: { logo: '/logo.svg' },
            embed: {
              head:
                '<link rel="icon" type="image/svg+xml" href="/logo.svg">' +
                '<link rel="stylesheet" href="/katex/katex.min.css">' +
                `<script type="module" src="https://static.cloudflareinsights.com/beacon.min.js" data-cf-beacon='{"token": "${CF_WEB_ANALYTICS_TOKEN}"}'></script>`,
            },
            sidebar: buildSidebar(),
            css: readFileSync('src/theme/custom.css', 'utf8'),
            js:
              readFileSync('src/theme/ja-ui.js', 'utf8') +
              '\n' +
              readFileSync('src/theme/moon-play.js', 'utf8'),
          },
        ],
      },
    }),
    postBuildPlugin(),
  ],
});
