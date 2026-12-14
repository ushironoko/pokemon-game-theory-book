// STYLE.md のうち機械的に検出できる規則を docs/・docs-easy/・src/snippets/ に適用する。
// docs-easy/ には STYLE-EASY.md の規則(数式・コード・実装の読解を書かない)も適用する。
// 使い方: node scripts/lint-style.mjs [file ...]
import { globSync, readFileSync } from 'node:fs';

const files =
  process.argv.length > 2
    ? process.argv.slice(2)
    : [...globSync('docs/**/*.md'), ...globSync('docs-easy/**/*.md'), ...globSync('src/snippets/**/*.mbt')];

const RULES = [
  [/—|――|─―/, 'ダッシュ'],
  [/[（）]/, '全角括弧'],
  [/あなた/, '読者を「あなた」と呼ぶ'],
  [/(^|[。、\s])(実は|さて|なんと|いよいよ|いきなり|ついに)/, '演出の語'],
  [/(はこうです|はこれです|注意を1つ|補足を\d+つ|種明かし|答え合わせ)/, '内容のない前置き'],
  [/(爆速|劇的|桁違い|面白い|強力な|美しい)/, '誇張・主観の評価語'],
  [/(罠|心臓部|処方箋|犯人|土台|橋渡し|素通り|殺到|骨格|流儀|儀式|作法|潮流|値段|高くつく|載せる|載る|食う|使い回|打ち手|手の空いた|勝手に|律儀に|黙って|賢く|素直に|大胆に)/, '使わない表現'],
  [/(一つ|(?<!いま)ひとつ|二つ|ふたつ|三つ|みっつ)/, '個数は算用数字'],
  [/ではなく|というより|むしろ|ものではありません|(?<!の)で、[^。]*ではありません|であり、[^。]*ではありません/, '訂正法'],
];

// 否定が結論の文もあるため、直後に同じ動詞で言い直す形だけを検出する。
const restatement = /(わか|分か|決ま|変わ|求ま|残)りません。\s*\1るのは|(でき|見え|使え|得られ|選べ|保証され)ません。\s*\2るのは/;

const EASY_RULES = [
  [/\$/, '数式'],
  [/<MoonPlay/, 'MoonPlay'],
  [/^## 実装を読む/, '実装の読解'],
  [/^```(?!mermaid|chart)\w/, 'コード'],
];

let count = 0;
for (const file of files) {
  const lines = readFileSync(file, 'utf8').split('\n');
  let inFence = false;
  lines.forEach((line, i) => {
    if (/^\s*(```|~~~)/.test(line)) inFence = !inFence;
    const isCode = file.endsWith('.mbt');
    const prose = !inFence && !line.startsWith('>');
    const easy = file.startsWith('docs-easy/');
    const fenceLine = /^\s*(```|~~~)/.test(line);
    if (prose && !isCode && !fenceLine) {
      const text = line.trimEnd() + '\n' + (lines[i + 1] ?? '');
      const match = restatement.exec(text);
      if (match && match.index < line.length) {
        console.log(`${file}:${i + 1}: 訂正法: ${match[0].replace(/\s+/g, ' ')}`);
        count++;
      }
    }
    for (const [re, name] of easy ? [...RULES, ...EASY_RULES] : RULES) {
      const always = name === '全角括弧' || name === 'ダッシュ' || (name === 'コード' && fenceLine);
      if (always ? true : prose || isCode) {
        if (re.test(line)) {
          console.log(`${file}:${i + 1}: ${name}: ${line.trim().slice(0, 90)}`);
          count++;
        }
      }
    }
  });
}
// 強調が成立したかは CommonMark+cjkEmphasis の判定次第なので、生成HTMLで確かめる
for (const html of [...globSync('dist/**/*.html'), ...globSync('dist-easy/**/*.html')]) {
  const text = readFileSync(html, 'utf8')
    .replace(/<(pre|code|script|style)[\s\S]*?<\/\1>/g, '')
    .replace(/<[^>]+>/g, '');
  const hits = text.match(/.{0,20}\*\*.{0,20}/g);
  if (hits) {
    for (const h of hits) console.log(`${html}: 強調記号が文字のまま: ${h.trim()}`);
    count += hits.length;
  }
}
console.log(`[lint-style] ${count} 件`);
process.exit(count > 0 ? 1 : 0);
