const MAIN_GROUPS = [
  { text: 'Part I: 対戦をゲームとして書く', dir: 'model' },
  { text: 'Part II: 均衡を計算する', dir: 'solve' },
  { text: 'Part III: ポケモン対戦に当てはめる', dir: 'battle' },
  { text: 'Part IV: 不完全情報と大きなゲーム', dir: 'imperfect' },
  { text: 'Part V: 機械学習と比べる', dir: 'learning' },
  { text: 'Part VI: 対戦の広がり', dir: 'advanced' },
  { text: '付録', dir: 'appendix' },
];

const EASY_GROUPS = [
  { text: 'Part I: 読み合いを表にする', dir: 'model' },
  { text: 'Part II: いちばん良い割合を求める', dir: 'solve' },
  { text: 'Part III: ポケモン対戦に当てはめる', dir: 'battle' },
  { text: 'Part IV: 見えない情報と大きなゲーム', dir: 'imperfect' },
  { text: 'Part V: AIと比べる', dir: 'learning' },
  { text: 'Part VI: 対戦の広がり', dir: 'advanced' },
  { text: '付録', dir: 'appendix' },
];

export const EDITIONS = {
  main: {
    id: 'main',
    label: '通常版',
    srcDir: 'docs',
    workDir: '.ox-docs',
    outDir: 'dist',
    publicDir: 'public',
    siteName: 'ポケモンではじめるゲーム理論',
    siteUrl: 'https://pokemon-game-theory-book.void.app',
    groups: MAIN_GROUPS,
    math: true,
    moonPlay: true,
  },
  easy: {
    id: 'easy',
    label: 'やさしい版',
    srcDir: 'docs-easy',
    workDir: '.ox-docs-easy',
    outDir: 'dist-easy',
    publicDir: 'public-easy',
    siteName: 'ポケモンではじめるゲーム理論 やさしい版',
    siteUrl: 'https://easy-pokemon-game-theory-book.void.app',
    groups: EASY_GROUPS,
    math: false,
    moonPlay: false,
  },
};

export function editionOf(id = process.env.BOOK_EDITION || 'main') {
  const edition = EDITIONS[id];
  if (!edition) throw new Error(`unknown BOOK_EDITION: ${id}`);
  return edition;
}

export const otherEdition = (edition) => (edition.id === 'main' ? EDITIONS.easy : EDITIONS.main);
