---
title: pkdx を手元で動かす
description: 本文で使った pkdx の計算を手元で再現する手順。準備、データとダメージの確認、行列を解く nash solve、使用率の後悔を求める meta-divergence、選出ゲームを解く select の入力と設定、各章の実験の入力と出力をまとめる。
sidebar:
  label: pkdx を手元で動かす
---

この付録でわかること:

- 本書が使った pkdx の版と、手元で動かす準備
- データとダメージの確認に使ったコマンド(`query`、`moves`、`type-chart`、`stat-calc`、`damage`)とオプション
- 行列を解く `nash solve` と、使用率の後悔を求める `meta-divergence` の入力と出力
- 選出ゲームを解く `select` の入力(種族値と実数値、技、持ち物)、評価のモデルの指定、出力
- 各章の実験を再現する入力と出力

本文はゲーム理論の説明に絞り、pkdx の入力の書き方やオプションは書いていません。この付録は、本文の pkdx の計算を手元で確かめたい読者のためのものです。どのコマンドも pkdx の commit dbded21 で実行し、出力は2026年12月13日に確かめた値です。

## 準備

本書は pkdx(リポジトリ pkdxtools/pkdx)の commit dbded21 を、本のリポジトリの `refs/pkdx` に置いて使いました。データは、pkdx が submodule として持つ champout(commit c58cd0e)から作った `pokedex/champions.db` で、ポケモンチャンピオンズのレギュレーション M-D の内容です。

ビルドとデータの作成は、pkdx の README の手順に従います。本書では次の順に実行しました。MoonBit のツールチェーンは、pkdx の `scripts/install_moon.sh` が入れる版を使います。

```sh
git clone https://github.com/pkdxtools/pkdx.git refs/pkdx
cd refs/pkdx
git checkout dbded21
git submodule update --init champout pokedex
bash scripts/moon_build_native.sh --release
bin/pkdx db init --champout ./champout --out ./pkdx_patch --repo-root .
bin/pkdx migrate --repo-root .
```

以下のコマンドは、どれも `refs/pkdx` の直下で実行します。pkdx はデータベースを現在のディレクトリ(か1つ上)の `pokedex/` から探すので、別の場所から呼ぶときは環境変数 `POKEDEX_DB` に `pokedex/pokedex.db` のパスを渡します。

## データとダメージを確かめる

### ポケモン、技、タイプ相性

本文のポケモンのタイプ・種族値、技の威力・命中・優先度、タイプ相性は、次の3つのコマンドで確かめました。

```sh
./bin/pkdx query ガブリアス
./bin/pkdx moves ガブリアス --format json
./bin/pkdx type-chart ノーマル はがね,ゴースト
```

`moves` の `--format json` の出力は、技ごとに `power`、`accuracy`、`priority`、`stat_effects` などの欄を持ちます。23章の優先度(てだすけ +5、まもる +4、ねこだまし +3、このゆびとまれ +2)は、`./bin/pkdx moves ガオガエン --format json` と `./bin/pkdx moves ピクシー --format json` の `priority` で確かめました。

### 実数値: stat-calc

`pkdx stat-calc` は、ポケモンの名前、能力ポイント、能力補正から Lv.50 の実数値を計算します。`--ev` には能力ポイントを H, A, B, C, D, S の順にカンマで区切って渡し、`--nature` には能力補正の名前を渡します。`--ev` を省くと能力ポイントはすべて0です。

```sh
./bin/pkdx stat-calc ガブリアス --ev 2,32,0,0,0,32 --nature ようき
```

```text
ガブリアス () Lv50 ようき (Spe↑ SpA↓)
──────────────────────────────────────────────────
      HP    Atk   Def   SpA   SpD   Spe   
Base  108   130   95    80    85    102   
SP    2     32    0     0     0     32    
──────────────────────────────────────────────────
Stat  185   182   115   90    105   169   
```

`Stat` の行が実数値です。各章の素早さの表は、次の組み合わせで計算しました。

| 章 | ポケモン | `--ev` | `--nature` | 素早さ |
| --- | --- | --- | --- | --- |
| 3章 | ガブリアス | 2,32,0,0,0,32 | ようき / いじっぱり | 169 / 154 |
| 3章 | ボーマンダ | 0,32,0,0,0,32 | ようき / いじっぱり | 167 / 152 |
| 3章 | ボーマンダ | 0,32,0,0,0,0 | まじめ | 120 |
| 13章 | サーフゴー | 0,0,0,32,0,32 | おくびょう / ひかえめ | 149 / 136 |
| 13章 | サーフゴー | 32,0,0,32,0,0 | ひかえめ | 104(HP 194) |
| 13章 | ガブリアス | 0,32,0,0,0,32 | ようき / いじっぱり | 169 / 154 |
| 13章 | ガブリアス | 32,32,0,0,0,0 | いじっぱり | 122 |
| 23章 | ガブリアスほか | なし | まじめ | 122 ほか |

### ダメージ: damage

`pkdx damage` は、攻撃側、防御側、技の名前の順に渡します。オプションを指定しなければ、攻撃側は攻撃に使う能力の能力ポイント32・その能力が上がる能力補正、防御側は能力ポイント0・無補正で計算し、防御側の HP は満タンです。本文で使ったオプションは次のとおりです。

- `--no-cache`: 計算結果の保存(`box/cache/damage_cache.sqlite`)を使わずに計算します
- `--atk-nature ようき`: 攻撃側の能力補正を指定します
- `--def-hp 194`: 防御側の HP の実数値を指定します
- `--def-item きあいのタスキ`: 防御側の持ち物を指定します。きあいのタスキを指定すると、満タンから1発目を耐える扱いで確定数を数えるので、ダメージは変わらず確定数だけが変わります
- `--critical`: 急所として計算します
- `--atk-rank 2`: 攻撃側の能力ランク($-6$〜$+6$)を指定します
- `--double`: 範囲技のダメージに0.75倍を掛けます。1体から1体へのダメージの計算で、`select` のダブルの計算とは別のものです

```sh
./bin/pkdx damage ガブリアス ドドゲザン じしん --no-cache
```

```text
ガブリアス → ドドゲザン (じしん)
──────────────────────────────────────────────────
Damage: 162 ~ 192 (92.5% ~ 109.7%)
HP: 175
Result: 乱数1発(8/16)

Roll:   85 | 86 | 87 | 88 | 89 | 90 | 91 | 92 | 93 | 94 | 95 | 96 | 97 | 98 | 99 | 100
Damage: 162 | 164 | 164 | 168 | 168 | 170 | 174 | 174 | 176 | 180 | 180 | 182 | 186 | 186 | 188 | 192
%:      92.5% | 93.7% | 93.7% | 96.0% | 96.0% | 97.1% | 99.4% | 99.4% | 100.5% | 102.8% | 102.8% | 104.0% | 106.2% | 106.2% | 107.4% | 109.7%
```

`Roll` の行が乱数の16段階で、その下の `Damage` の行が各段階のダメージです。27章の実験の合計2814と平均175.875は、この16個の値から計算しました。本文で使ったほかの計算は次のとおりです。

| 章 | コマンド | 結果 |
| --- | --- | --- |
| 13章 | `damage ガブリアス サーフゴー じしん --no-cache` | 198〜234(HP 162、確定1発) |
| 13章 | 同上に `--def-hp 194` | 198〜234(HP 194、確定1発) |
| 13章 | 同上に `--def-item きあいのタスキ` | 198〜234(HP 162、確定2発) |
| 13章 | `damage ガブリアス サーフゴー げきりん --no-cache --atk-nature ようき` | 54〜63(33.3%〜38.8%) |
| 13章 | 同上に `--def-hp 194` | 54〜63(27.8%〜32.4%) |
| 23章 | `damage ガブリアス サーフゴー じしん --double --no-cache` | 146〜174(HP 162、乱数1発 7/16) |
| 23章 | `damage ガブリアス ピクシー じしん --double --no-cache` | 91〜108(HP 170、確定2発) |
| 23章 | `damage ガブリアス ガオガエン じしん --double --no-cache` | 152〜182(HP 170、乱数1発 7/16) |
| 27章 | `damage ガブリアス ドドゲザン じしん --critical --no-cache` | 242〜288(確定1発) |
| 27章 | `damage ガブリアス サーフゴー げきりん --atk-rank 2 --no-cache` | 117〜138(確定2発) |
| 27章 | 同上で `--atk-rank 4` | 176〜207(確定1発) |

28章の実験の平均ダメージは、`damage <攻撃側> <防御側> <技> --no-cache` の16個の値の平均を、切り捨てて整数にした値です。

### 持ち物の名前

持ち物の名前は、`pokedex/champions.db` の持ち物の表 `items` と照合されます。表にある名前は次のように確かめられます。

```sh
sqlite3 pokedex/champions.db "SELECT name_ja FROM items WHERE name_ja IN ('こだわりスカーフ','きあいのタスキ')"
```

`damage` の `--atk-item` と `--def-item` に表にない名前を渡すと、候補を添えたエラーになります。

```text
Error: --def-item の持ち物 "タスキ" は champions.db の items にありません。候補: きあいのタスキ。使える名前は sqlite3 "pokedex/champions.db" "SELECT name_ja FROM items" で一覧できます。
```

## 行列を解く: nash solve

`pkdx nash solve` は、標準入力から `{"matrix": [[...], ...]}` の形の JSON を受け取り、零和ゲームの均衡を出力します。行が自分(最大化する側)、列が相手で、値は行のプレイヤーの利得です。行列は空でない長方形であればよく、1×N や N×1 の行列も受け付けます。

```sh
echo '{"matrix":[[1,1],[-1,-1]]}' | ./bin/pkdx nash solve
```

```text
{"value":1,"row_strategy":[1,0],"col_strategy":[1,0],"exploitability":0,"nash_solver":"simplex","support":{"row":[0],"col":[0]},"labels":["0","1"]}
```

この行列は3章の上から確定1発の行列を、勝ちを $+1$、負けを $-1$ とする $u = 2w - 1$ の尺度に直したものです。出力の欄は次のとおりです。

- `value`: ゲームの値です
- `row_strategy` と `col_strategy`: 自分と相手の均衡の混合戦略です
- `exploitability`: 求めた戦略の組の搾取可能性で、どの経路で解いた場合も nash-mbt の `exploitability` で計算し直した値です([8章](/solve/08-exploitability/))
- `nash_solver`: 8章の図のどの経路で解が得られたかを表し、`"simplex"`(最初のシンプレックス法か修復経路)、`"fictitious_play"`、`"mwu"` のどれかです。鞍点の行列でも `"simplex"` と表示されるのは、鞍点を調べる近道が nash-mbt の `solve_zero_sum` の内側にあるためです
- `support`: 確率が $10^{-6}$ を超える行動の添字(0から数えます)です
- `labels`: 行動の名前です

4章の行列は `echo '{"matrix":[[0.6,-0.4],[-0.2,0.5]]}' | ./bin/pkdx nash solve` で解けます。

### 8章: 60×60 の行列

8章の実例の行列は、pkdx のテストのデータ `tests/fixtures/nash_simplex_wrong_value_60x60.json` に配列だけで保存されているので、`jq` で `matrix` のキーに包んで渡します。

```sh
jq '{matrix: .}' tests/fixtures/nash_simplex_wrong_value_60x60.json \
  | ./bin/pkdx nash solve \
  | jq -c '{value, exploitability, nash_solver, support}'
```

```json
{"value":-0.022923565109091243,"exploitability":6.591949208711867E-17,"nash_solver":"simplex","support":{"row":[20,55],"col":[0,20]}}
```

### 18章: 強さと相性ベクトルから解く

`nash solve` は、`matrix` の代わりにキャラクターの配列 `characters` を受け取れます(`matrix` と `characters` はどちらか一方だけを指定します)。各キャラクターは名前 `label`、強さ `power`、相性ベクトル `v`(成分 `x` と `y`)を持ち、pkdx は利得行列 $u_{ij} = (p_i - p_j) + v_i \times v_j$ を作ってから均衡を解きます。

```sh
echo '{"characters":[{"label":"A","power":0,"v":{"x":0.8,"y":0}},{"label":"B","power":0,"v":{"x":-0.4,"y":0.5}},{"label":"C","power":0,"v":{"x":-0.4,"y":-0.5}},{"label":"D","power":0.1,"v":{"x":0.2,"y":-0.2}}]}' | ./bin/pkdx nash solve
```

```json
{"value":-2.220446049250313e-16,"row_strategy":[0,0.13333333333333358,0.2000000000000002,0.6666666666666663],"col_strategy":[0,0.13333333333333378,0.19999999999999996,0.6666666666666664],"exploitability":1.9081958235744878e-16,"nash_solver":"simplex","support":{"row":[1,2,3],"col":[1,2,3]},"labels":["A","B","C","D"]}
```

`value` は丸め誤差を除いて0で、勝率の尺度では $1/2$ にあたります。`row_strategy` は構築 A、B、C、D の均衡の割合 $(0, 0.1333, 0.2000, 0.6667)$ です。

## 使用率の後悔を求める: meta-divergence

`pkdx meta-divergence` は、標準入力から次のキーを持つ JSON を受け取ります。

- `usage`: 各構築の使用率 $\sigma$ です。各成分が0以上で、和と1の差が $10^{-6}$ 以下である必要があります
- `matrix`: 構築どうしの勝率の行列 $A$ です。行の数と各行の長さは `usage` の長さと同じにします。pkdx は $A_{ij} + A_{ji} = 1$ を検査しないので、対称な定和ゲームの行列になっているかは入力を作る側で確かめます
- `labels`: 構築の名前です

12章のメタ1は次のとおりです。

```sh
echo '{"usage":[0.45,0.35,0.20,0.0],"matrix":[[0.50,0.65,0.40,0.55],[0.35,0.50,0.65,0.45],[0.60,0.35,0.50,0.40],[0.45,0.55,0.60,0.50]],"labels":["構築A","構築B","構築C","構築D"]}' | ./bin/pkdx meta-divergence
```

```json
{"exploitability":0.03249999999999997,"expected_value":0.5,"regrets":[0.03249999999999997,-0.03749999999999998,-0.007499999999999951,0.015000000000000013],"over_used":[1,2],"under_used":[3],"labels":["構築A","構築B","構築C","構築D"]}
```

`expected_value` は集団の平均の勝率 $\sigma^\top A \sigma$ です。ほかの欄の読み方は12章の本文のとおりで、`exploitability` は後悔の最大値です。

## 選出ゲームを解く: select

### 入力の JSON

`pkdx select` は、標準入力から両者の構築を JSON で受け取ります。`"team"` が自分、`"opponent"` が相手の6体で、両者がちょうど6体でないとエラーになります。各ポケモンは次の欄を持ちます。

- `name`、`type1`、`type2`: 名前とタイプです
- `hp`、`atk`、`def`、`spa`、`spd`、`spe`: **種族値**です
- `actual_stats`: Lv.50 の**実数値** `{"h", "a", "b", "c", "d", "s"}` です。省略できます
- `item`: 持ち物の名前です。空なら持ち物なしです
- `moves`: 技の配列です。各技は `name`、`type`、`category`、`power`、`accuracy` と、必要なら `priority`、`stat_effects`、`status_effect`、`flinch_chance` などを持ちます。`pkdx moves --format json` の出力をそのまま写せます

9章の入力は次のとおりです。1体を1行に書いています。`hp` から `spe` には `pkdx query` の種族値を、`actual_stats` には9章の表の実数値を入れています。

```json
{
  "format": "single",
  "team_payoff_model": "switching_game:2",
  "team": [
    {"name": "ガブリアス", "type1": "ドラゴン", "type2": "じめん", "hp": 108, "atk": 130, "def": 95, "spa": 80, "spd": 85, "spe": 102, "actual_stats": {"h": 183, "a": 200, "b": 115, "c": 90, "d": 105, "s": 122}, "moves": [{"name": "じしん", "type": "じめん", "category": "物理", "power": 100, "accuracy": 100}]},
    {"name": "サーフゴー", "type1": "はがね", "type2": "ゴースト", "hp": 87, "atk": 60, "def": 95, "spa": 133, "spd": 91, "spe": 84, "actual_stats": {"h": 162, "a": 72, "b": 115, "c": 203, "d": 111, "s": 104}, "moves": [{"name": "シャドーボール", "type": "ゴースト", "category": "特殊", "power": 80, "accuracy": 100}]},
    {"name": "カイリュー", "type1": "ドラゴン", "type2": "ひこう", "hp": 91, "atk": 134, "def": 95, "spa": 100, "spd": 100, "spe": 80, "actual_stats": {"h": 166, "a": 204, "b": 115, "c": 108, "d": 120, "s": 100}, "moves": [{"name": "ドラゴンクロー", "type": "ドラゴン", "category": "物理", "power": 80, "accuracy": 100}]},
    {"name": "ドドゲザン", "type1": "あく", "type2": "はがね", "hp": 100, "atk": 135, "def": 120, "spa": 60, "spd": 85, "spe": 50, "actual_stats": {"h": 175, "a": 205, "b": 140, "c": 72, "d": 105, "s": 70}, "moves": [{"name": "つじぎり", "type": "あく", "category": "物理", "power": 70, "accuracy": 100}]},
    {"name": "ギャラドス", "type1": "みず", "type2": "ひこう", "hp": 95, "atk": 125, "def": 79, "spa": 60, "spd": 100, "spe": 81, "actual_stats": {"h": 170, "a": 194, "b": 99, "c": 72, "d": 120, "s": 101}, "moves": [{"name": "たきのぼり", "type": "みず", "category": "物理", "power": 80, "accuracy": 100, "flinch_chance": 20}]},
    {"name": "ミミッキュ", "type1": "ゴースト", "type2": "フェアリー", "hp": 55, "atk": 90, "def": 80, "spa": 50, "spd": 105, "spe": 96, "actual_stats": {"h": 130, "a": 156, "b": 100, "c": 63, "d": 125, "s": 116}, "moves": [{"name": "シャドークロー", "type": "ゴースト", "category": "物理", "power": 70, "accuracy": 100}]}
  ],
  "opponent": [
    {"name": "バンギラス", "type1": "いわ", "type2": "あく", "hp": 100, "atk": 134, "def": 110, "spa": 95, "spd": 100, "spe": 61, "actual_stats": {"h": 175, "a": 204, "b": 130, "c": 103, "d": 120, "s": 81}, "moves": [{"name": "かみくだく", "type": "あく", "category": "物理", "power": 80, "accuracy": 100}]},
    {"name": "ブリジュラス", "type1": "はがね", "type2": "ドラゴン", "hp": 90, "atk": 105, "def": 130, "spa": 125, "spd": 65, "spe": 85, "actual_stats": {"h": 165, "a": 112, "b": 150, "c": 194, "d": 85, "s": 105}, "moves": [{"name": "りゅうのはどう", "type": "ドラゴン", "category": "特殊", "power": 85, "accuracy": 100}]},
    {"name": "カバルドン", "type1": "じめん", "type2": "", "hp": 108, "atk": 112, "def": 118, "spa": 68, "spd": 72, "spe": 47, "actual_stats": {"h": 183, "a": 180, "b": 138, "c": 79, "d": 92, "s": 67}, "moves": [{"name": "じしん", "type": "じめん", "category": "物理", "power": 100, "accuracy": 100}]},
    {"name": "メタグロス", "type1": "はがね", "type2": "エスパー", "hp": 80, "atk": 135, "def": 130, "spa": 95, "spd": 90, "spe": 70, "actual_stats": {"h": 155, "a": 205, "b": 150, "c": 103, "d": 110, "s": 90}, "moves": [{"name": "アイアンヘッド", "type": "はがね", "category": "物理", "power": 80, "accuracy": 100, "flinch_chance": 20}]},
    {"name": "ゲンガー", "type1": "ゴースト", "type2": "どく", "hp": 60, "atk": 65, "def": 60, "spa": 130, "spd": 75, "spe": 110, "actual_stats": {"h": 135, "a": 76, "b": 80, "c": 200, "d": 95, "s": 130}, "moves": [{"name": "シャドーボール", "type": "ゴースト", "category": "特殊", "power": 80, "accuracy": 100}]},
    {"name": "リザードン", "type1": "ほのお", "type2": "ひこう", "hp": 78, "atk": 84, "def": 78, "spa": 109, "spd": 85, "spe": 100, "actual_stats": {"h": 153, "a": 93, "b": 98, "c": 177, "d": 105, "s": 120}, "moves": [{"name": "かえんほうしゃ", "type": "ほのお", "category": "特殊", "power": 90, "accuracy": 100, "status_effect": {"kind": "やけど", "chance": 10}}]}
  ]
}
```

### 種族値と実数値

`actual_stats` があれば、pkdx は HP の初期値、評価の HP の割合の分母、ダメージ、行動順に使う素早さのすべてにその実数値を使います。なければ、種族値から Lv.50 の実数値を計算します。このときの既定は、攻撃に使う能力が能力ポイント32・上昇補正、ほかが能力ポイント0・無補正で、`pkdx damage` の既定と同じです。HP はダメージ計算の防御側と同じ数になるので、HP とダメージの単位はどちらの場合もそろいます。

9章の表の実数値はこの既定と一致するので、9章の入力から `actual_stats` を除いても出力は同じです。能力ポイントの配分や能力補正がこの既定と異なる構築では、`actual_stats` に実数値を入れます。例えば HP に能力ポイントを振ったポケモンは、`actual_stats` を渡さなければ能力ポイント0の HP で扱われます。

HP の単位がそろっていることは、次のように確かめられます。自分の6体をガブリアス(技は かみくだく)、相手の6体をカバルドン(技は威力0の変化技だけ)とし、種族値だけを渡して1ターンで打ち切ると、`value` は0.0446でした。これは、カバルドンの HP を183として49を引いた場合の評価値 $(49/183)/3/2 = 49/1098$(選出した3体の HP の割合の平均の差の半分)です。183は種族値108から計算した能力ポイント0の HP で、49は16段階のダメージと急所のときのダメージを混ぜて平均し、整数に切り捨てた量です([11章](/battle/11-chance/))。

### 技と持ち物の欄

- 技の `priority` を省略すると、優先度は0として扱われます。優先度のある技は、`pkdx moves --format json` の `priority` を写します
- 持ち物の名前は、`stat_system` が既定の `"champions"` のとき、計算の前に `pokedex/champions.db` の持ち物の表と照合されます。表にない名前があると、場所(`opponent[0].item` など)と候補を添えたエラーで止まります。`champions.db` が見つからない環境では、次の警告を標準エラー出力に1行書いて、照合せずに計算を続けます

```text
Warning: champions.db が見つからないので、持ち物の名前を確かめずに計算します
```

### 評価のモデル

`"team_payoff_model"` は、選出の行列のセルを計算するモデルです。

- `"switching_game:<N>"`: 打ち切りを $N$ ターンにした switching game([10章](/battle/10-turns/))で評価します。省略すると `switching_game:5` です
- $N$ が4以上のときは、自動でスクリーニング([16章](/imperfect/16-scaling/))に切り替わります。既定ではロールアウトの試行回数1000回、乱数のシード42で、60通りの選出のうち上位30%の18通りを残します。`"screened_switching_game:<trials>:<seed>:<keep_top>"` を指定すると、試行回数、シード、残す割合を自分で決められます。スクリーニングの出力の `selections` と `row_strategy` には残した選出だけが並び、`exploitability` は残した部分行列の上で測った値です
- 環境変数 `PKDX_NO_CRIT=1` を付けて実行すると、ダメージの平均に急所を混ぜない計算になります

ダブルは `"format": "double"` で指定します。選出は先発2体と控え2体の組で、6体から90通りです。モデルは次の3つで、省略すると `double_dp:1` です。

- `double_turn`: 先発の1ターンの結合行動の行列を厳密に評価します
- `double_dp:<turn_limit>`: 深さ `turn_limit` までを動的計画法で評価します。23章で読んだ1体ごとの枝刈りは、深さ2以上で使われます
- `double_rollout:<trials>:<seed>:<turn_limit>`: 先発の1ターンは厳密に評価し、その後をロールアウトの平均で評価します

pkdx の README には、ダブルの 90×90 の行列の計算時間の記録があります。debug ビルドの記録で、範囲技を使う入力は深さ1が10.859秒、深さ2が237.736秒、単体技を使う入力は深さ1が36.212秒、深さ2が外挿で約47.66分でした。

### 出力

出力の JSON の主な欄は次のとおりです。

- `selections` と `selection_names`: 自分の選出の組の60通りです。各組は `[先発, 控え, 控え]` の添字と名前で、控えは添字の小さい順です
- `opp_selections` と `opp_selection_names`: 相手の選出の組です
- `row_strategy` と `col_strategy`: 自分と相手の均衡の混合戦略で、選出の組の順に確率が並びます
- `value`: 自分から見たゲームの値で、$\pm 1$ の尺度の評価値です
- `exploitability` と `nash_solver`: 意味は `nash solve` と同じです

### 9章の実行

前の節の入力を `input.json` として保存し、値と、確率が正の選出の組を表示します。

```sh
./bin/pkdx select < input.json > out.json
jq '{value, exploitability, nash_solver}' out.json
jq -c '[.selection_names, .row_strategy] | transpose | map(select(.[1] > 0)) | .[]' out.json
jq -c '[.opp_selection_names, .col_strategy] | transpose | map(select(.[1] > 0)) | .[]' out.json
```

手元の Mac(Apple M5 Pro)で約2秒かかり、次の出力になりました。

```json
{
  "value": 0.01759923566390237,
  "exploitability": 6.765421556309548E-16,
  "nash_solver": "simplex"
}
[["ガブリアス","カイリュー","ミミッキュ"],0.01495800735365082]
[["ドドゲザン","カイリュー","ミミッキュ"],0.25704673626823876]
[["ドドゲザン","ギャラドス","ミミッキュ"],0.08810293729792547]
[["ギャラドス","ドドゲザン","ミミッキュ"],0.639892319080185]
[["ブリジュラス","バンギラス","ゲンガー"],0.035281437563431384]
[["ブリジュラス","バンギラス","リザードン"],0.6047174316910815]
[["リザードン","バンギラス","ブリジュラス"],0.28516746285870415]
[["リザードン","ブリジュラス","メタグロス"],0.0748336678867829]
```

9章の後半の2つの実行は、同じ入力の一部を変えたものです。打ち切りを3ターンにするときは `"team_payoff_model"` を `"switching_game:3"` にします(手元で約10秒)。同じ構築どうしの実行では、`"opponent"` に `"team"` と同じ6体を入れます。

### 11章の実行: 急所を混ぜた平均と混ぜない平均

自分の6体をガブリアス(技は ストーンエッジ だけ)、相手の6体をカイロス(技は つるぎのまい だけ)とし、打ち切りを1ターンにします。ガブリアスの実数値は攻撃の能力ポイント32・いじっぱり、カイロスは能力ポイント0・無補正です。6体は同じなので、1体分だけを示します。`"team"` と `"opponent"` には、それぞれ同じ行を6つ並べます。

```json
{
  "format": "single",
  "team_payoff_model": "switching_game:1",
  "team": [
    {"name": "ガブリアス", "type1": "ドラゴン", "type2": "じめん", "hp": 108, "atk": 130, "def": 95, "spa": 80, "spd": 85, "spe": 102, "actual_stats": {"h": 183, "a": 200, "b": 115, "c": 90, "d": 105, "s": 122}, "moves": [{"name": "ストーンエッジ", "type": "いわ", "category": "物理", "power": 100, "accuracy": 80}]}
  ],
  "opponent": [
    {"name": "カイロス", "type1": "むし", "type2": "", "hp": 65, "atk": 125, "def": 100, "spa": 55, "spd": 70, "spe": 85, "actual_stats": {"h": 140, "a": 145, "b": 120, "c": 75, "d": 90, "s": 105}, "moves": [{"name": "つるぎのまい", "type": "ノーマル", "category": "変化", "power": 0, "accuracy": 101, "stat_effects": [[0, 2, 0]]}]}
  ]
}
```

```sh
./bin/pkdx select < input-ch11.json | jq '{value, exploitability, nash_solver}'
PKDX_NO_CRIT=1 ./bin/pkdx select < input-ch11.json | jq '{value, exploitability, nash_solver}'
```

`value` は、既定の計算で0.13333333333333336、`PKDX_NO_CRIT=1` で0.13142857142857145でした。

- 0.1333は、命中した枝でカイロスが倒れる場合の評価値 $0.8 \times (1/3)/2$ です。急所を混ぜた平均が HP 140 以上になるので、命中したストーンエッジはカイロスを必ず倒す扱いになります
- 0.1314は、命中した枝でカイロスの HP から急所を混ぜない平均の138を引いた場合の評価値 $0.8 \times (138/140)/3/2$ です

### 27章の実行: たべのこしの回復

自分の6体をガブリアス(技は じだんだ だけ)、相手の6体を たべのこし を持つドドゲザン(技は つるぎのまい だけ)とし、種族値だけを渡して打ち切りを1ターンにします。11章と同じく、同じ行を6つずつ並べます。

```json
{
  "format": "single",
  "team_payoff_model": "switching_game:1",
  "team": [
    {"name": "ガブリアス", "type1": "ドラゴン", "type2": "じめん", "hp": 108, "atk": 130, "def": 95, "spa": 80, "spd": 85, "spe": 102, "moves": [{"name": "じだんだ", "type": "じめん", "category": "物理", "power": 75, "accuracy": 100}]}
  ],
  "opponent": [
    {"name": "ドドゲザン", "type1": "あく", "type2": "はがね", "hp": 100, "atk": 135, "def": 120, "spa": 60, "spd": 85, "spe": 50, "item": "たべのこし", "moves": [{"name": "つるぎのまい", "type": "ノーマル", "category": "変化", "power": 0, "accuracy": 101, "stat_effects": [[0, 2, 0]]}]}
  ]
}
```

```sh
PKDX_NO_CRIT=1 ./bin/pkdx select < input-ch27.json | jq '{value, exploitability, nash_solver}'
```

`value` は0.11809523809523809で、`"item": "たべのこし"` を除くと0.12761904761904758でした。

- 持ち物なしの0.1276は、じだんだ の平均ダメージ134(16段階の122〜146の合計を16で割って切り捨てた値)を HP 175 から引いた場合の評価値 $(134/175)/3/2$ です
- たべのこしを持つ場合の0.1181は、ターン終了に HP 175 の1/16(切り捨てて10)を回復した $(124/175)/3/2$ です

### 28章の実行: 持ち物の名前の照合

自分の6体をガブリアス(技は じしん)、相手の6体を きあいのタスキ を持つサーフゴー(技は変化技の きんぞくおん だけ)とし、種族値だけを渡して打ち切りを1ターンにします。同じ行を6つずつ並べます。

```json
{
  "format": "single",
  "team_payoff_model": "switching_game:1",
  "team": [
    {"name": "ガブリアス", "type1": "ドラゴン", "type2": "じめん", "hp": 108, "atk": 130, "def": 95, "spa": 80, "spd": 85, "spe": 102, "moves": [{"name": "じしん", "type": "じめん", "category": "物理", "power": 100, "accuracy": 100}]}
  ],
  "opponent": [
    {"name": "サーフゴー", "type1": "はがね", "type2": "ゴースト", "hp": 87, "atk": 60, "def": 95, "spa": 133, "spd": 91, "spe": 84, "item": "きあいのタスキ", "moves": [{"name": "きんぞくおん", "type": "はがね", "category": "変化", "power": 0, "accuracy": 100}]}
  ]
}
```

```sh
./bin/pkdx select < input-ch28.json | jq '{value, exploitability, nash_solver}'
```

`value` は0.16563786008230452で、じしん を受けたサーフゴーがタスキで HP1 を残す場合の評価値 $(161/162)/3/2$ です。持ち物の名前を表にない「きあいのたすき」にすると、次のエラーで止まります。

```text
Error: opponent[0].item の持ち物 "きあいのたすき" は champions.db の items にありません。候補: きあいのハチマキ / きあいのタスキ。使える名前は sqlite3 "pokedex/champions.db" "SELECT name_ja FROM items" で一覧できます。
```
