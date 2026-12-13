import { readFileSync, watch } from 'node:fs';
import { defineConfig, type Plugin } from 'vite';
import { oxContent } from '@ox-content/vite-plugin';
import holo from '@ox-content/theme-holo';
import github from '@ox-content/theme-color-github';
import { preprocessDocs } from './scripts/preprocess-docs.mjs';
import { highlightFallback } from './scripts/highlight-fallback.mjs';
import { phraseBreak } from './scripts/phrase-break.mjs';
import { verifyBuild } from './scripts/verify-build.mjs';
import { editionSwitch } from './scripts/edition-switch.mjs';
import { buildSidebar } from './config/sidebar.mjs';
import { editionOf } from './config/editions.mjs';

const EDITION = editionOf();
const SITE_URL = EDITION.siteUrl;
const CF_WEB_ANALYTICS_TOKEN = 'f1d507f665c24d708689f53b419c1f8c';

// SSG・検索・devサーバは srcDir をディスクから直接読むため、
// <MoonPlay> の展開は Vite の transform ではなくビルド前のファイル生成で行う。
function preprocessPlugin(): Plugin {
  return {
    name: 'book:preprocess-docs',
    buildStart() {
      const r = preprocessDocs(EDITION);
      console.log(
        `[preprocess-docs] ${EDITION.srcDir}: ${r.files} files, ${r.plays} MoonPlay, ${r.asides} asides, ${r.charts} charts`
      );
    },
    configureServer() {
      let timer: ReturnType<typeof setTimeout> | undefined;
      watch(EDITION.srcDir, { recursive: true }, (_event, file) => {
        if (!file?.endsWith('.md')) return;
        clearTimeout(timer);
        timer = setTimeout(() => {
          try {
            preprocessDocs(EDITION);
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
// editionSwitch は通常版とやさしい版を行き来するリンクをヘッダーに入れ、
// verifyBuild は mermaid・数式・MoonPlay・図の変換漏れを検出してビルドを失敗させる。
function postBuildPlugin(): Plugin {
  return {
    name: 'book:post-build',
    apply: 'build',
    async closeBundle() {
      const h = await highlightFallback(EDITION.outDir);
      console.log(
        `[highlight-fallback] ${h.blocks} blocks highlighted (${h.langs.join(', ') || 'none'})`
      );
      const p = phraseBreak(EDITION.outDir);
      console.log(`[phrase-break] ${p.headings} headings in ${p.pages} pages`);
      const e = editionSwitch(EDITION);
      console.log(`[edition-switch] ${e.pages} pages`);
      const v = verifyBuild(EDITION);
      console.log(
        `[verify-build] OK: ${v.pages} pages, ${v.mermaid} mermaid, ${v.math} math, ${v.notes} notes, ${v.plays} plays, ${v.charts} charts, ${v.pagers} pagers`
      );
    },
  };
}

export default defineConfig({
  publicDir: EDITION.publicDir,
  build: { outDir: EDITION.outDir, emptyOutDir: true },
  plugins: [
    preprocessPlugin(),
    oxContent({
      srcDir: EDITION.workDir,
      outDir: EDITION.outDir,
      highlight: true,
      mermaid: true,
      math: EDITION.math,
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
        siteName: EDITION.siteName,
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
                (EDITION.math ? '<link rel="stylesheet" href="/katex/katex.min.css">' : '') +
                `<script type="module" src="https://static.cloudflareinsights.com/beacon.min.js" data-cf-beacon='{"token": "${CF_WEB_ANALYTICS_TOKEN}"}'></script>`,
            },
            sidebar: buildSidebar(EDITION),
            css: readFileSync('src/theme/custom.css', 'utf8'),
            js:
              readFileSync('src/theme/ja-ui.js', 'utf8') +
              (EDITION.moonPlay ? '\n' + readFileSync('src/theme/moon-play.js', 'utf8') : ''),
          },
        ],
      },
    }),
    postBuildPlugin(),
  ],
});
