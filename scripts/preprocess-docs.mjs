// docs/ の Markdown を ox-content が処理できる形へ展開して .ox-docs/ に出力する。
//
//   1. <MoonPlay snippet="chNN/name" title="..." /> → 実行ウィジェットの目印 + ```moonbit フェンス
//      (ハイライトは ox-content と highlight-fallback、実行UIは src/theme/moon-play.js が担う)
//   2. frontmatter title の h1 注入 (ox-content のテーマは本文に h1 を出さないため)
//
// :::note は containers オプションが処理するので展開しない
// (タイポ検出のため :::note 以外のディレクティブはエラーにする)。
import { globSync, readFileSync, writeFileSync, mkdirSync, rmSync } from 'node:fs';
import { dirname, join } from 'node:path';

const SRC = 'docs';
const OUT = '.ox-docs';
export const MANIFEST = join(OUT, 'moon-play-manifest.json');

const escapeHtml = (s) =>
  s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

function validateDirectives(src, file) {
  const lines = src.split('\n');
  let inFence = false;
  for (let i = 0; i < lines.length; i++) {
    if (/^(```|~~~)/.test(lines[i])) inFence = !inFence;
    if (inFence) continue;
    if (/^:::/.test(lines[i]) && !/^:::note(\[|\s*$)/.test(lines[i]) && lines[i].trim() !== ':::') {
      throw new Error(`${file}:${i + 1}: unsupported directive: ${lines[i]}`);
    }
  }
}

function expandMoonPlay(src, file, plays) {
  return src.replace(/^<MoonPlay\s+([^>]*?)\/>[ \t]*$/gm, (whole, attrText) => {
    const attrs = {};
    for (const am of attrText.matchAll(/(\w+)="([^"]*)"/g)) attrs[am[1]] = am[2];
    const { snippet, title } = attrs;
    if (!snippet) throw new Error(`${file}: MoonPlay without snippet: ${whole}`);
    const path = join('src/snippets', `${snippet}.mbt`);
    const code = readFileSync(path, 'utf8').replace(/\n+$/, '');
    plays.push(snippet);
    return [
      '',
      ...(title ? [`<div class="play-title">${escapeHtml(title)}</div>`, ''] : []),
      `<div class="moon-play" data-snippet="${escapeHtml(snippet)}"></div>`,
      '',
      '```moonbit',
      code,
      '```',
      '',
    ].join('\n');
  });
}

// ox-content は、開きの `$` の直後が数字の文中数式(`$1/2$` など)を通貨の表記とみなして
// 数式にしない。中身を `{}` で囲んで(`${1/2}$`)数式として認識させる。本文では `$` を
// 数式以外に使わない規約なので安全。コードフェンスとインラインコードの中は変えない。
// (数式中の `'` や `&` が二重にエスケープされて KaTeX に渡る不具合は、
//  patches/ の @ox-content/vite-plugin へのパッチで直している)
function fixMath(tex, inline) {
  return inline && /^[0-9.]/.test(tex) ? `{${tex}}` : tex;
}

function transformMath(src) {
  const out = [];
  let buf = [];
  let inFence = false;
  const flush = () => {
    if (buf.length === 0) return;
    const text = buf
      .join('\n')
      .split(/(`[^`\n]*`)/)
      .map((part, idx) =>
        idx % 2 === 1
          ? part
          : part
              .replace(/\$\$([\s\S]+?)\$\$/g, (_m, body) => `$$${fixMath(body, false)}$$`)
              .replace(/(?<!\$)\$(?!\$)([^$\n]+?)(?<!\$)\$(?!\$)/g, (_m, body) => `$${fixMath(body, true)}$`)
      )
      .join('');
    out.push(text);
    buf = [];
  };
  for (const line of src.split('\n')) {
    if (/^\s*(```|~~~)/.test(line)) {
      if (!inFence) flush();
      inFence = !inFence;
      out.push(line);
      continue;
    }
    if (inFence) out.push(line);
    else buf.push(line);
  }
  flush();
  return out.join('\n');
}

function injectTitleHeading(src) {
  const m = src.match(/^---\n([\s\S]*?)\n---\n/);
  if (!m) return src;
  const title = m[1].match(/^title:\s*(.+)$/m)?.[1]?.trim().replace(/^['"]|['"]$/g, '');
  if (!title) return src;
  const body = src.slice(m[0].length);
  if (/^#\s/m.test(body.split('\n', 3)[0] ?? '') || body.trimStart().startsWith('# ')) return src;
  return `${m[0]}\n# ${title}\n${body}`;
}

export function preprocessDocs() {
  rmSync(OUT, { recursive: true, force: true });
  const files = globSync(`${SRC}/**/*.md`);
  const manifest = {};
  let plays = 0;
  let asides = 0;
  for (const file of files) {
    let text = readFileSync(file, 'utf8');
    asides += (text.match(/^:::note/gm) ?? []).length;
    validateDirectives(text, file);
    text = injectTitleHeading(text);
    text = transformMath(text);
    const found = [];
    text = expandMoonPlay(text, file, found);
    plays += found.length;
    if (found.length > 0) manifest[file.slice(SRC.length + 1).replace(/\.md$/, '')] = found;
    const dest = join(OUT, file.slice(SRC.length + 1));
    mkdirSync(dirname(dest), { recursive: true });
    writeFileSync(dest, text);
  }
  writeFileSync(MANIFEST, JSON.stringify(manifest, null, 2));
  return { files: files.length, plays, asides };
}

if (process.argv[1] && process.argv[1].endsWith('preprocess-docs.mjs')) {
  const r = preprocessDocs();
  console.log(`[preprocess-docs] ${r.files} files, ${r.plays} MoonPlay, ${r.asides} asides`);
}
