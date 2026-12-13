// docs/ の frontmatter (sidebar.label / title) から ox-content の
// テーマ sidebar 構成を生成する。順序はファイル名の数字プレフィックスに従う。
import { globSync, readFileSync } from 'node:fs';

const GROUPS = [
  { text: 'Part I: 対戦をゲームとして書く', dir: 'model' },
  { text: 'Part II: 均衡を計算する', dir: 'solve' },
  { text: 'Part III: ポケモン対戦に当てはめる', dir: 'battle' },
  { text: 'Part IV: 不完全情報と大きなゲーム', dir: 'imperfect' },
  { text: 'Part V: 機械学習と比べる', dir: 'learning' },
  { text: 'Part VI: 対戦の広がり', dir: 'advanced' },
  { text: '付録', dir: 'appendix' },
];

function frontmatterOf(file) {
  const src = readFileSync(file, 'utf8');
  const m = src.match(/^---\n([\s\S]*?)\n---/);
  if (!m) return {};
  const fm = {};
  const title = m[1].match(/^title:\s*(.+)$/m);
  if (title) fm.title = title[1].trim().replace(/^['"]|['"]$/g, '');
  const label = m[1].match(/^sidebar:\n\s+label:\s*(.+)$/m);
  if (label) fm.label = label[1].trim().replace(/^['"]|['"]$/g, '');
  return fm;
}

export function buildSidebar() {
  const sidebar = [
    { text: 'はじめに', items: [{ text: 'はじめに', link: '/index.md' }] },
  ];
  for (const group of GROUPS) {
    const files = globSync(`docs/${group.dir}/*.md`).sort();
    sidebar.push({
      text: group.text,
      items: files.map((file) => {
        const fm = frontmatterOf(file);
        return {
          text: fm.label ?? fm.title ?? file,
          link: file.replace(/^docs/, '').replace(/\\/g, '/'),
        };
      }),
    });
  }
  return sidebar;
}
