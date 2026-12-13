// ```chart フェンスの JSON を、ビルド時に表(HTML)とグラフ(SVG)へ変換する。
// 色は CSS 変数(src/theme/custom.css の .fig)だけで指定し、ライト/ダークの切り替えはテーマに任せる。
// 出力は空行を含まない1行の HTML にする(Markdown の HTML ブロックは空行で終わるため)。

const esc = (s) =>
  String(s)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

const num = (v) => (Number.isInteger(v) ? String(v) : String(Math.round(v * 10) / 10));
const fmt = (v, unit) => (typeof v === 'number' ? `${num(v)}${unit}` : esc(v));
const r1 = (v) => Math.round(v * 10) / 10;

// 全角文字は1文字およそ1em、半角はおよそ0.55emとして文字列の幅を見積もる
const textWidth = (s, px) =>
  [...String(s)].reduce((w, ch) => w + (ch.charCodeAt(0) > 0xff ? px : px * 0.58), 0);

function require(spec, keys) {
  for (const k of keys) {
    if (spec[k] === undefined || spec[k] === '') throw new Error(`${spec.type}: ${k} がありません`);
  }
}

const figure = (type, inner, caption) =>
  `<figure class="fig fig--${type}">${inner}<figcaption>${esc(caption)}</figcaption></figure>`;

function matrix(spec) {
  require(spec, ['caption', 'rows', 'cols', 'values']);
  const unit = spec.unit ?? '%';
  const scale = { min: 0, mid: 50, max: 100, ...spec.scale };
  const colored = spec.color !== false;
  const marks = new Set((spec.marks ?? []).map(([r, c]) => `${r},${c}`));
  if (spec.values.length !== spec.rows.length || spec.values.some((r) => r.length !== spec.cols.length)) {
    throw new Error('matrix: values の大きさが rows × cols と一致しません');
  }
  const cell = (v, r, c) => {
    const mark = marks.has(`${r},${c}`) ? ' marked' : '';
    if (typeof v !== 'number' || !colored) return `<td class="fig-cell text${mark}">${fmt(v, unit)}</td>`;
    const side = v > scale.mid ? 'pos' : v < scale.mid ? 'neg' : 'mid';
    const span = side === 'pos' ? scale.max - scale.mid : scale.mid - scale.min;
    const t = side === 'mid' ? 0 : Math.min(1, Math.abs(v - scale.mid) / span);
    const strong = t >= 0.7 ? ' strong' : '';
    return `<td class="fig-cell ${side}${mark}${strong}" style="--t:${r1(t * 100) / 100}">${fmt(v, unit)}</td>`;
  };
  const numeric = (row) => row.filter((v) => typeof v === 'number');
  const head =
    `<tr><th class="fig-corner"><span>${esc(spec.colLabel ?? '相手')} →</span><span>${esc(spec.rowLabel ?? '自分')} ↓</span></th>` +
    spec.cols.map((c) => `<th scope="col">${esc(c)}</th>`).join('') +
    (spec.rowMin ? `<th scope="col" class="fig-extra-h">${esc(spec.rowMin)}</th>` : '') +
    '</tr>';
  const body = spec.values
    .map(
      (row, r) =>
        `<tr><th scope="row">${esc(spec.rows[r])}</th>` +
        row.map((v, c) => cell(v, r, c)).join('') +
        (spec.rowMin ? `<td class="fig-extra">${fmt(Math.min(...numeric(row)), unit)}</td>` : '') +
        '</tr>'
    )
    .join('');
  const foot = spec.colMax
    ? `<tr><th scope="row" class="fig-extra-h">${esc(spec.colMax)}</th>` +
      spec.cols
        .map((_, c) => `<td class="fig-extra">${fmt(Math.max(...numeric(spec.values.map((row) => row[c]))), unit)}</td>`)
        .join('') +
      (spec.rowMin ? '<td></td>' : '') +
      '</tr>'
    : '';
  const [up, down] = spec.legend ?? ['自分に有利', '自分に不利'];
  const legend =
    colored && spec.legend !== false
      ? `<div class="fig-legend"><span><i class="sw pos"></i>${esc(up)}</span><span><i class="sw neg"></i>${esc(down)}</span></div>`
      : '';
  return figure(
    'matrix',
    `<div class="fig-scroll"><table class="fig-matrix"><thead>${head}</thead><tbody>${body}${foot}</tbody></table></div>${legend}`,
    spec.caption
  );
}

function barPath(x, y, w, h) {
  if (w < 5) return `M${r1(x)} ${r1(y)}h${r1(Math.max(w, 0))}v${h}h${-r1(Math.max(w, 0))}z`;
  return `M${r1(x)} ${r1(y)}h${r1(w - 4)}a4 4 0 0 1 4 4v${h - 8}a4 4 0 0 1 -4 4h${-r1(w - 4)}z`;
}

function bars(spec) {
  require(spec, ['caption', 'items']);
  const unit = spec.unit ?? '%';
  const items = spec.items;
  if (items.length === 0) throw new Error('bars: items が空です');
  const max = spec.max ?? (unit === '%' ? 100 : Math.max(...items.map((i) => i.value)) * 1.1);
  const W = 480;
  const left = Math.min(200, Math.max(56, Math.max(...items.map((i) => textWidth(i.label, 15))) + 16));
  const right = 58;
  const top = spec.ref ? 26 : 8;
  const rowH = 34;
  const barH = 22;
  const H = top + items.length * rowH + 6;
  const sx = (v) => left + ((W - left - right) * Math.max(0, v)) / max;
  const parts = [];
  if (spec.ref) {
    const x = r1(sx(spec.ref.value));
    parts.push(
      `<line class="fig-ref" x1="${x}" x2="${x}" y1="${top - 6}" y2="${H - 4}"/>`,
      `<text class="fig-reflabel" x="${x}" y="${top - 12}" text-anchor="middle">${esc(spec.ref.label ?? fmt(spec.ref.value, unit))}</text>`
    );
  }
  items.forEach((it, i) => {
    const y = top + i * rowH + (rowH - barH) / 2;
    const cls = it.highlight ? 'fig-bar hl' : 'fig-bar';
    parts.push(
      `<text class="fig-label" x="${left - 10}" y="${r1(y + barH / 2)}" text-anchor="end" dominant-baseline="central">${esc(it.label)}</text>`,
      `<path class="${cls}" d="${barPath(left, y, sx(it.value) - left, barH)}"><title>${esc(it.label)}: ${fmt(it.value, unit)}</title></path>`,
      `<text class="fig-value" x="${r1(sx(it.value) + 6)}" y="${r1(y + barH / 2)}" dominant-baseline="central">${fmt(it.value, unit)}</text>`
    );
  });
  parts.push(`<line class="fig-axis" x1="${left}" x2="${left}" y1="${top - 4}" y2="${H - 4}"/>`);
  return figure(
    'bars',
    `<svg viewBox="0 0 ${W} ${H}" role="img" aria-label="${esc(spec.caption)}">${parts.join('')}</svg>`,
    spec.caption
  );
}

const MIX_SLOTS = 6;

function mix(spec) {
  require(spec, ['caption', 'rows']);
  const unit = spec.unit ?? '%';
  const slots = new Map();
  for (const row of spec.rows) {
    const total = row.parts.reduce((s, [, v]) => s + v, 0);
    if (unit === '%' && Math.abs(total - 100) > 1.5) {
      throw new Error(`mix: 「${row.label}」の割合の合計が ${num(total)} で、100 になりません`);
    }
    for (const [name] of row.parts) if (!slots.has(name)) slots.set(name, slots.size + 1);
  }
  if (slots.size > MIX_SLOTS) throw new Error(`mix: 区分が ${slots.size} 個あり、${MIX_SLOTS} 個を超えています`);
  const rows = spec.rows
    .map((row) => {
      const segs = row.parts
        .filter(([, v]) => v > 0)
        .map(([name, v]) => {
          const text = v >= 24 ? `${esc(name)} ${fmt(v, unit)}` : v >= 9 ? fmt(v, unit) : '';
          return `<span class="fig-seg s${slots.get(name)}" style="flex:${v}" title="${esc(name)} ${fmt(v, unit)}"><span>${text}</span></span>`;
        })
        .join('');
      return `<div class="fig-mix-row"><div class="fig-mix-label">${esc(row.label)}</div><div class="fig-mix-bar">${segs}</div></div>`;
    })
    .join('');
  const legend = [...slots]
    .map(([name, s]) => `<span><i class="sw s${s}"></i>${esc(name)}</span>`)
    .join('');
  return figure('mix', `<div class="fig-mix">${rows}</div><div class="fig-legend">${legend}</div>`, spec.caption);
}

function niceTicks(min, max) {
  const span = max - min;
  const step = [1, 2, 2.5, 5, 10].map((m) => m * 10 ** Math.floor(Math.log10(span / 4))).find((s) => span / s <= 5);
  const ticks = [];
  for (let v = Math.ceil(min / step) * step; v <= max + 1e-9; v += step) ticks.push(r1(v));
  return ticks;
}

function interpolate(points, x) {
  if (x < points[0][0] - 1e-9 || x > points[points.length - 1][0] + 1e-9) return undefined;
  for (let k = 1; k < points.length; k++) {
    const [x0, y0] = points[k - 1];
    const [x1, y1] = points[k];
    if (x <= x1 + 1e-9) return x1 === x0 ? y1 : y0 + ((y1 - y0) * (x - x0)) / (x1 - x0);
  }
  return points[points.length - 1][1];
}

function spreadLabels(items, minGap, lo, hi) {
  const sorted = [...items].sort((a, b) => a.y - b.y);
  for (let k = 1; k < sorted.length; k++) {
    if (sorted[k].y - sorted[k - 1].y < minGap) sorted[k].y = sorted[k - 1].y + minGap;
  }
  const overflow = sorted.length ? sorted[sorted.length - 1].y - hi : 0;
  if (overflow > 0) for (const s of sorted) s.y -= overflow;
  for (let k = sorted.length - 2; k >= 0; k--) {
    if (sorted[k + 1].y - sorted[k].y < minGap) sorted[k].y = sorted[k + 1].y - minGap;
  }
  for (const s of sorted) s.y = Math.max(lo, s.y);
  return items;
}

function lines(spec) {
  require(spec, ['caption', 'series', 'x', 'y']);
  if (spec.series.length > 3) throw new Error('lines: 系列は3つまでです');
  const xs = { min: 0, max: 100, unit: '', ...spec.x };
  const ys = { min: 0, max: 100, unit: '%', ...spec.y };
  const labelW = Math.max(
    ...spec.series.map((s) => textWidth(s.label, 14)),
    spec.envelope ? textWidth(spec.envelopeLabel ?? '保証される勝率', 14) : 0
  );
  const W = 480;
  const H = 300;
  const m = { l: 46, r: Math.min(170, labelW + 34), t: 28, b: 46 };
  const px = (x) => m.l + ((W - m.l - m.r) * (x - xs.min)) / (xs.max - xs.min);
  const py = (y) => H - m.b - ((H - m.t - m.b) * (y - ys.min)) / (ys.max - ys.min);
  const parts = [];
  for (const t of niceTicks(ys.min, ys.max)) {
    parts.push(
      `<line class="fig-grid" x1="${m.l}" x2="${W - m.r}" y1="${r1(py(t))}" y2="${r1(py(t))}"/>`,
      `<text class="fig-tick" x="${m.l - 6}" y="${r1(py(t))}" text-anchor="end" dominant-baseline="central">${num(t)}${ys.unit}</text>`
    );
  }
  for (const t of niceTicks(xs.min, xs.max)) {
    parts.push(`<text class="fig-tick" x="${r1(px(t))}" y="${H - m.b + 16}" text-anchor="middle">${num(t)}${xs.unit}</text>`);
  }
  parts.push(
    `<line class="fig-axis" x1="${m.l}" x2="${W - m.r}" y1="${H - m.b}" y2="${H - m.b}"/>`,
    `<text class="fig-axislabel" x="${r1((m.l + W - m.r) / 2)}" y="${H - 8}" text-anchor="middle">${esc(xs.label ?? '')}</text>`,
    `<text class="fig-axislabel" x="${m.l - 40}" y="14">${esc(ys.label ?? '')}</text>`
  );
  const ends = [];
  if (spec.envelope) {
    const pick = spec.envelope === 'max' ? Math.max : Math.min;
    const env = [];
    const N = 480;
    for (let k = 0; k <= N; k++) {
      const x = xs.min + ((xs.max - xs.min) * k) / N;
      const vals = spec.series.map((s) => interpolate(s.points, x)).filter((v) => v !== undefined);
      if (vals.length === spec.series.length) env.push([x, pick(...vals)]);
    }
    if (env.length > 1) {
      const d = env.map(([x, y], k) => `${k ? 'L' : 'M'}${r1(px(x))} ${r1(py(y))}`).join('');
      const area = `${d}L${r1(px(env[env.length - 1][0]))} ${H - m.b}L${r1(px(env[0][0]))} ${H - m.b}z`;
      parts.push(`<path class="fig-envelope-area" d="${area}"/>`, `<path class="fig-envelope" d="${d}"/>`);
      ends.push({ cls: 'fig-envelope', label: spec.envelopeLabel ?? '保証される勝率', y: py(env[env.length - 1][1]) });
    }
  }
  spec.series.forEach((s, k) => {
    if (s.points.length < 2) throw new Error(`lines: 「${s.label}」の点が2つ未満です`);
    const d = s.points.map(([x, y], i) => `${i ? 'L' : 'M'}${r1(px(x))} ${r1(py(y))}`).join('');
    parts.push(`<path class="fig-line s${k + 1}" d="${d}"><title>${esc(s.label)}</title></path>`);
    if (s.dots) {
      for (const [x, y] of s.points) {
        parts.push(
          `<circle class="fig-dot s${k + 1}" cx="${r1(px(x))}" cy="${r1(py(y))}" r="4"><title>${esc(s.label)}: ${num(x)}${xs.unit}, ${num(y)}${ys.unit}</title></circle>`
        );
      }
    }
    const [, ly] = s.points[s.points.length - 1];
    ends.push({ cls: `fig-line s${k + 1}`, label: s.label, y: py(ly) });
  });
  spreadLabels(ends, 17, m.t, H - m.b);
  for (const e of ends) {
    const x = W - m.r + 8;
    parts.push(
      `<line class="fig-swatch ${e.cls}" x1="${x}" x2="${x + 18}" y1="${r1(e.y)}" y2="${r1(e.y)}"/>`,
      `<text class="fig-endlabel" x="${x + 24}" y="${r1(e.y)}" dominant-baseline="central">${esc(e.label)}</text>`
    );
  }
  for (const mk of spec.markers ?? []) {
    const cx = r1(px(mk.x));
    const cy = r1(py(mk.y));
    if (mk.guide) {
      parts.push(`<line class="fig-guide" x1="${cx}" x2="${cx}" y1="${cy}" y2="${H - m.b}"/>`);
    }
    const w = textWidth(mk.label, 15);
    const pos = mk.pos ?? (cy - m.t > 26 ? 'above' : 'below');
    let tx = cx;
    let ty = pos === 'below' ? cy + 20 : pos === 'above' ? cy - 12 : cy + 5;
    let anchor = pos === 'left' ? 'end' : pos === 'right' ? 'start' : 'middle';
    if (pos === 'left') tx = cx - 10;
    if (pos === 'right') tx = cx + 10;
    if (anchor === 'middle' && cx - w / 2 < m.l) [tx, anchor] = [Math.max(cx - 6, m.l + 4), 'start'];
    if (anchor === 'middle' && cx + w / 2 > W - m.r) [tx, anchor] = [cx + 6, 'end'];
    parts.push(
      `<circle class="fig-marker" cx="${cx}" cy="${cy}" r="5"><title>${esc(mk.label)}</title></circle>`,
      `<text class="fig-markerlabel" x="${r1(tx)}" y="${r1(ty)}" text-anchor="${anchor}">${esc(mk.label)}</text>`
    );
  }
  return figure(
    'lines',
    `<svg viewBox="0 0 ${W} ${H}" role="img" aria-label="${esc(spec.caption)}">${parts.join('')}</svg>`,
    spec.caption
  );
}

const RENDERERS = { matrix, bars, mix, lines };

export function renderChart(spec) {
  const render = RENDERERS[spec?.type];
  if (!render) throw new Error(`chart: type は ${Object.keys(RENDERERS).join(' / ')} のどれかにしてください (${spec?.type})`);
  return render(spec);
}

export function expandCharts(markdown, file) {
  const lines = markdown.split('\n');
  const out = [];
  let charts = 0;
  let fence = null;
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    if (fence === null && /^```chart\s*$/.test(line)) {
      const start = i;
      const body = [];
      for (i++; i < lines.length && !/^```\s*$/.test(lines[i]); i++) body.push(lines[i]);
      if (i >= lines.length) throw new Error(`${file}:${start + 1}: chart フェンスが閉じていません`);
      let spec;
      try {
        spec = JSON.parse(body.join('\n'));
      } catch (err) {
        throw new Error(`${file}:${start + 1}: chart の JSON を読めません: ${err.message}`);
      }
      try {
        out.push('', renderChart(spec), '');
      } catch (err) {
        throw new Error(`${file}:${start + 1}: ${err.message}`);
      }
      charts++;
      continue;
    }
    const m = line.match(/^(```|~~~)/);
    if (m) fence = fence === null ? m[1] : fence === m[1] ? null : fence;
    out.push(line);
  }
  return { text: out.join('\n'), charts };
}
