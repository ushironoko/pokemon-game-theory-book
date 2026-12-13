import { test } from 'node:test';
import assert from 'node:assert/strict';
import { renderChart, expandCharts } from './figures.mjs';

const count = (s, re) => (s.match(re) ?? []).length;

test('matrix: 勝率を%で表示し、50%を境に有利・不利で色分けする', () => {
  const html = renderChart({
    type: 'matrix',
    caption: '交代読みの勝率表',
    rowLabel: '自分',
    colLabel: '相手',
    rows: ['じしん', 'げきりん'],
    cols: ['居座る', '交代'],
    values: [
      [80, 30],
      [40, 75],
    ],
  });
  assert.match(html, /<figure class="fig fig--matrix">/);
  assert.match(html, /<figcaption>交代読みの勝率表<\/figcaption>/);
  assert.equal(count(html, /class="fig-cell /g), 4);
  assert.match(html, /80%/);
  assert.equal(count(html, /fig-cell pos/g), 2);
  assert.equal(count(html, /fig-cell neg/g), 2);
});

test('matrix: rowMin と colMax は行の最小・列の最大を計算して足す', () => {
  const html = renderChart({
    type: 'matrix',
    caption: 'c',
    rows: ['じしん', 'げきりん'],
    cols: ['居座る', '交代'],
    values: [
      [80, 30],
      [40, 75],
    ],
    rowMin: '最悪の場合',
    colMax: '相手にとって最悪',
  });
  assert.match(html, /最悪の場合/);
  assert.match(html, /<td class="fig-extra">30%<\/td>/);
  assert.match(html, /<td class="fig-extra">40%<\/td>/);
  assert.match(html, /<td class="fig-extra">80%<\/td>/);
  assert.match(html, /<td class="fig-extra">75%<\/td>/);
});

test('matrix: marks で指定したセルに印を付ける', () => {
  const html = renderChart({
    type: 'matrix',
    caption: 'c',
    rows: ['a', 'b'],
    cols: ['x', 'y'],
    values: [
      [60, 50],
      [40, 70],
    ],
    marks: [[1, 1]],
  });
  assert.equal(count(html, /fig-cell [a-z]+ marked/g), 1);
});

test('bars: 値の大きさに比例した棒と値のラベルを描く', () => {
  const svg = renderChart({
    type: 'bars',
    caption: '技ごとの勝率',
    items: [
      { label: 'じしん', value: 65 },
      { label: 'げきりん', value: 52, highlight: true },
    ],
    ref: { value: 50, label: '五分' },
  });
  assert.match(svg, /<svg [^>]*role="img"/);
  assert.equal(count(svg, /class="fig-bar( |")/g), 2);
  assert.equal(count(svg, /fig-bar hl/g), 1);
  assert.match(svg, />65%</);
  assert.match(svg, />五分</);
});

test('mix: 割合を横に積み、合計が100でなければエラーにする', () => {
  const html = renderChart({
    type: 'mix',
    caption: '均衡の割合',
    rows: [{ label: '自分', parts: [['じしん', 41], ['げきりん', 59]] }],
  });
  assert.equal(count(html, /class="fig-seg s\d"/g), 2);
  assert.match(html, /41%/);
  assert.throws(
    () => renderChart({ type: 'mix', caption: 'c', rows: [{ label: 'x', parts: [['a', 40], ['b', 40]] }] }),
    /合計/
  );
});

test('lines: 系列ごとの折れ線と、下側の包絡線と、印を描く', () => {
  const svg = renderChart({
    type: 'lines',
    caption: '割合ごとの勝率',
    x: { label: 'じしんを選ぶ割合', min: 0, max: 100, unit: '%' },
    y: { label: '勝率', min: 0, max: 100, unit: '%' },
    series: [
      { label: '相手が居座る', points: [[0, 40], [100, 80]] },
      { label: '相手が交代', points: [[0, 75], [100, 30]] },
    ],
    envelope: 'min',
    markers: [{ x: 41, y: 56, label: '約56%' }],
  });
  assert.equal(count(svg, /class="fig-line s\d"/g), 2);
  assert.match(svg, /class="fig-envelope"/);
  assert.match(svg, />約56%</);
  assert.match(svg, />相手が居座る</);
});

test('lines: 印の文字は pos で置く向きを変え、左右の端では図の内側に寄せる', () => {
  const base = {
    type: 'lines',
    caption: 'c',
    x: { label: 'x', unit: '%' },
    y: { label: 'y' },
    series: [{ label: 'a', points: [[0, 40], [100, 80]] }],
  };
  const below = renderChart({ ...base, markers: [{ x: 50, y: 60, label: '下', pos: 'below' }] });
  const above = renderChart({ ...base, markers: [{ x: 50, y: 60, label: '上' }] });
  const yOf = (svg, t) => Number(svg.match(new RegExp(`y="([\\d.]+)"[^>]*>${t}<`))[1]);
  assert.ok(yOf(below, '下') > yOf(above, '上'));
  const right = renderChart({ ...base, markers: [{ x: 50, y: 60, label: '右', pos: 'right' }] });
  assert.match(right, /text-anchor="start"[^>]*>右</);
  const edge = renderChart({ ...base, markers: [{ x: 0, y: 40, label: '左端の長い文字' }] });
  assert.match(edge, /text-anchor="start"[^>]*>左端の長い文字</);
});

test('未知の type や必須項目の欠けはエラーにする', () => {
  assert.throws(() => renderChart({ type: 'pie', caption: 'c' }), /type/);
  assert.throws(() => renderChart({ type: 'bars', items: [] }), /caption/);
});

test('expandCharts: chart フェンスを図に置き換え、壊れた JSON は行番号付きで報告する', () => {
  const md = [
    '本文です。',
    '',
    '```chart',
    '{"type":"bars","caption":"c","items":[{"label":"a","value":10}]}',
    '```',
    '',
    '```js',
    'const x = 1;',
    '```',
  ].join('\n');
  const { text, charts } = expandCharts(md, 'x.md');
  assert.equal(charts, 1);
  assert.doesNotMatch(text, /```chart/);
  assert.match(text, /<figure class="fig fig--bars">/);
  assert.match(text, /```js/);
  assert.throws(() => expandCharts('a\n```chart\n{oops}\n```\n', 'y.md'), /y\.md:2/);
});
