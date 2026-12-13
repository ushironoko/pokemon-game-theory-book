# ポケモンではじめるゲーム理論

ポケモン対戦のプレイヤーのための、選出と読み合いでたどるゲーム理論の教科書。
[ox-content](https://ox-content.void.app/) 製のドキュメントサイトです。

公開: https://pokemon-game-theory-book.void.app/ (通常版) / https://easy-pokemon-game-theory-book.void.app/ (やさしい版)

- **基礎編12章 + 応用編16章 + 付録(用語集・数式の読み方・MoonBitの読み方・pkdx を手元で動かす・実装の索引・参考文献)** の全28章構成
- 零和ゲームのソルバー [nash-mbt](https://github.com/pkdxtools/nash-mbt)(0.1.1)と、選出最適化ツール [pkdx](https://github.com/pkdxtools/pkdx)(commit dbded21)の実装を、各章の「実装を読む」の節で読み解きます
- ポケモンのデータとダメージは、ポケモンチャンピオンズのレギュレーション M-D の範囲で pkdx を使って確かめています
- 応用編では、強化学習・自己対戦・勾配法・Transformer による模倣学習を、均衡の計算と比べます
- 本文中の MoonBit のコードは、ブラウザ内のコンパイラで**その場で実行・編集**できます
- **やさしい版**は、同じ28章を数式とコードを使わずに、対戦の場面と図(表・グラフ・mermaid)で説明します。ヘッダーの切り替えで、もう一方の版の同じ章に移れます

## 読む / 開発する

```sh
bun install
bun run dev      # 開発サーバ (http://localhost:5173)
bun run build        # MoonBit ランナーを用意してから dist/ へ静的ビルド (通常版)
bun run build:easy   # dist-easy/ へ静的ビルド (やさしい版)
bun run preview      # ビルド結果の確認
bun run deploy       # 通常版を void で Cloudflare Workers へデプロイ
bun run deploy:easy  # やさしい版をデプロイ
bun run test         # 図の変換と版の切り替えの単体テスト

# mermaid図のビルドには headless Chromium が必要です。
# mermaid図・数式・実行ウィジェットが1つでも変換されないとビルドは失敗します
# (scripts/verify-build.mjs がビルド後に自動検証)
```

## リポジトリ構成

```
docs/                 # 通常版の本文 (Markdown)
  model/              #   Part I   対戦をゲームとして書く (1-4章)
  solve/              #   Part II  均衡を計算する (5-8章)
  battle/             #   Part III ポケモン対戦に当てはめる (9-12章)
  imperfect/          #   Part IV  不完全情報と大きなゲーム (13-16章)
  learning/           #   Part V   機械学習と比べる (17-22章)
  advanced/           #   Part VI  対戦の広がり (23-28章)
  appendix/           #   用語集・数式の読み方・MoonBitの読み方・pkdx を手元で動かす・実装の索引・参考文献
docs-easy/            # やさしい版の本文 (通常版と同じパス。付録は用語集のみ)
src/snippets/         # 実行可能な MoonBit のコード (表示・実行・検証の単一ソース)
src/moonplay/         # ブラウザ内コンパイラ (moonpad) を呼ぶランナーの入口
src/theme/            # カスタムCSS / 実行ウィジェット / UI日本語化JS
src/glossary/         # 用語集の元データ (章ごとの断片。bun run gen:appendix で docs/appendix/glossary.md を生成)
src/glossary-easy/    # やさしい版の用語集の元データ (docs-easy/appendix/glossary.md を生成)
public-easy/          # やさしい版の静的ファイル (ロゴ・OGP画像)
config/editions.mjs   # 通常版とやさしい版の設定 (原稿・出力先・URL)。BOOK_EDITION=easy でやさしい版
config/sidebar.mjs    # frontmatter からサイドバーを生成
scripts/preprocess-docs.mjs  # <MoonPlay> を展開して .ox-docs/ へ出力
scripts/build-moonplay.mjs   # public/moonplay/ (ランナー) と public/katex/ を生成
scripts/figures.mjs          # ```chart の JSON を表とグラフ (HTML/SVG) に変換 (書き方は STYLE-EASY.md)
scripts/edition-switch.mjs   # ヘッダーに「通常版 / やさしい版」の切り替えを入れる
scripts/verify-build.mjs     # ビルド後検証 (mermaid / 数式 / note / MoonPlay / 図 / 版の切り替え / pager)
scripts/check-snippets.mjs   # スニペットを本番と同じブラウザ内コンパイラで実行
scripts/lint-style.mjs       # STYLE.md と STYLE-EASY.md の機械検査
scripts/e2e.mjs              # 通常版のスモークテスト (e2e-easy.mjs はやさしい版)
scripts/merge-glossary.py    # 用語集の生成
scripts/impl-index.py        # 付録「実装の索引」の生成
```

## スニペットの検証

`src/snippets/` のコードは表示・ブラウザ実行・検証の単一ソースです。
`check-snippets.mjs` は headless Chromium 上で、サイトと同じブラウザ内コンパイラ
(`@moonbit/moonpad-monaco` 0.2.0)を使ってコンパイル・実行します。エラーと警告はどちらも失敗として扱います。

```sh
bun run build:moonplay                       # ランナーを用意 (初回のみ)
node scripts/check-snippets.mjs              # 全スニペットを実行
node scripts/check-snippets.mjs ch04/two-by-two   # 1本だけ
node scripts/lint-style.mjs                  # 文体の機械検査 (ビルド後は dist も検査)
```

## 権利表記

ポケットモンスター・ポケモン・Pokémonは任天堂・クリーチャーズ・ゲームフリークの商標です。
本書はファンによる非公式の教科書で、株式会社ポケモン、任天堂、クリーチャーズ、ゲームフリークとは関係ありません。
