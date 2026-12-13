// 版ごとの原稿 (docs/ か docs-easy/) の frontmatter (sidebar.label / title) から ox-content の
// テーマ sidebar 構成を生成する。順序はファイル名の数字プレフィックスに従う。
import { globSync, readFileSync } from 'node:fs';
import { editionOf } from './editions.mjs';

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

export function buildSidebar(edition = editionOf()) {
  const sidebar = [
    { text: 'はじめに', items: [{ text: 'はじめに', link: '/index.md' }] },
  ];
  for (const group of edition.groups) {
    const files = globSync(`${edition.srcDir}/${group.dir}/*.md`).sort();
    if (files.length === 0) continue;
    sidebar.push({
      text: group.text,
      items: files.map((file) => {
        const fm = frontmatterOf(file);
        return {
          text: fm.label ?? fm.title ?? file,
          link: file.slice(edition.srcDir.length).replace(/\\/g, '/'),
        };
      }),
    });
  }
  return sidebar;
}
