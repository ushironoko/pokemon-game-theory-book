import { test } from 'node:test';
import assert from 'node:assert/strict';
import { pagePathOf, sourcePathOf, switchHtml, injectSwitch, wrapTitle } from './edition-switch.mjs';
import { EDITIONS } from '../config/editions.mjs';

const { main, easy } = EDITIONS;

test('出力の HTML と原稿の Markdown から同じページのパスを求める', () => {
  assert.equal(pagePathOf('dist/index.html', 'dist'), '/');
  assert.equal(pagePathOf('dist/model/01-game/index.html', 'dist'), '/model/01-game/');
  assert.equal(sourcePathOf('docs-easy/index.md', 'docs-easy'), '/');
  assert.equal(sourcePathOf('docs-easy/model/01-game.md', 'docs-easy'), '/model/01-game/');
});

test('相手の版に同じページがあればそのページへ、なければトップへリンクする', () => {
  const easyPages = new Set(['/', '/model/01-game/']);
  const a = switchHtml(main, '/model/01-game/', easyPages);
  assert.match(a, /<a href="\/model\/01-game\/" aria-current="page">通常版<\/a>/);
  assert.match(a, /<a href="https:\/\/easy-pokemon-game-theory-book\.void\.app\/model\/01-game\/">やさしい版<\/a>/);
  const b = switchHtml(main, '/appendix/notation/', easyPages);
  assert.match(b, /<a href="https:\/\/easy-pokemon-game-theory-book\.void\.app\/">やさしい版<\/a>/);
});

test('やさしい版では通常版の同じページへリンクし、並びは常に 通常版・やさしい版 の順', () => {
  const mainPages = new Set(['/', '/model/01-game/']);
  const html = switchHtml(easy, '/model/01-game/', mainPages);
  assert.ok(html.indexOf('通常版') < html.indexOf('やさしい版'));
  assert.match(html, /<a href="https:\/\/pokemon-game-theory-book\.void\.app\/model\/01-game\/">通常版<\/a>/);
  assert.match(html, /aria-current="page">やさしい版<\/a>/);
});

test('スマートフォン幅で隠れる操作ボタンの外(直前)に1回だけ入れる', () => {
  const page = '<header class="header"><div class="header-actions"><button class="search-button"></button></div></header>';
  const once = injectSwitch(page, '<nav class="edition-switch"></nav>');
  assert.equal(once, '<header class="header"><nav class="edition-switch"></nav><div class="header-actions"><button class="search-button"></button></div></header>');
  assert.equal(injectSwitch(once, '<nav class="edition-switch"></nav>'), once);
  assert.equal(injectSwitch('<p>no header</p>', '<nav></nav>'), '<p>no header</p>');
});

test('ヘッダーの題名の文字を span で包み、狭い幅で省略できるようにする(1回だけ)', () => {
  const page =
    '<a href="/index.html" class="header-title" aria-label="本">\n\n      <img src="/logo.svg" alt="" class="header-logo" />\n\n      ポケモンではじめるゲーム理論 やさしい版\n\n    </a>';
  const once = wrapTitle(page);
  assert.match(once, /<img [^>]*\/><span class="header-title-text">ポケモンではじめるゲーム理論 やさしい版<\/span><\/a>$/);
  assert.equal(wrapTitle(once), once);
});
