---
title: ターンを重ねるゲーム
description: 対戦を、状態ごとに行列ゲームを解く確率ゲームとして書く。状態と遷移確率、状態の値の再帰式、後ろ向き帰納法と動的計画法とメモ化、ターン数の打ち切りと評価関数、打ち切りで積み技の評価が変わるホライズン効果、pkdx の値が評価値である理由と、pkdx の DP の実装(メモ化、純粋な鞍点の近道、α 側と β 側の枝刈り、ひんし後の交代の扱い)。
sidebar:
  label: 10. ターンを重ねるゲーム
---

この章でわかること:

- 対戦を、状態が移り変わり、状態ごとに行列ゲームを解く確率ゲームとして書く方法
- 状態の値の再帰式と、それを後ろ向き帰納法・動的計画法・メモ化で計算する方法(実験)
- ターン数の打ち切りと評価関数によって、積み技の評価と結論が変わること(実験)
- pkdx の値が勝率ではなく評価値である理由
- pkdx の `value` の実装(メモ化、純粋な鞍点の近道、α 側と β 側の枝刈り)と、ひんし後の交代の扱い

## 1つのセルの中にある対戦

[9章](/battle/09-selection/)では、選出ゲームの利得行列の各セルが、選出した3体どうしの対戦全体の評価であることを見ました。[1章](/model/01-game/)の交代読みの行列でも、セルの値は「この局面から先の自分の勝率」で、次のターン以降に両者がどう行動し、対戦がどう終わるかまでを含めた値でした。この章では、その値を計算する方法を扱います。

対戦は何ターンも続きます。各ターンでは、両者が相手の選択を知らないまま技や交代を選ぶので、1ターンは1章と同じ[同時手番ゲーム](/model/01-game/)です。ただし、ターンの結果によって HP や場のポケモンが変わり、次のターンのゲームはその変化した局面で行われます。1ターンのゲームを局面ごとに解き、局面の移り変わりでつなぐ、というのがこの章の方法です。

この章では pkdx に合わせて、利得を勝ちが $+1$、負けが $-1$ の尺度 $u$ で書きます(1章の $u = 2w - 1$ です)。

## 状態と遷移

**状態**(state)は、ある時点から先の対戦の進み方を決めるのに必要な情報をまとめたものです。シングルの対戦なら、両者の場のポケモン、全員の残り HP、場のポケモンの能力ランク、状態異常、天候などが状態に入ります。本書では状態を $s$ と書きます。

状態に入れる情報は、「その情報が同じなら、そこから先のゲームは同じになる」ように選びます。例えば、もうどくのダメージがターンごとに増えるなら、経過ターン数のカウンタも状態に入れる必要があります。逆に、そこに至るまでの経緯(どの順で技を使ったか)は、先のゲームに影響しない限り状態に入れません。

**遷移**(transition)は、1ターンの行動によって状態が次の状態に移ることです。自分の行動が $i$、相手の行動が $j$ でも、命中判定やダメージの乱数があるので、次の状態は1つに決まらないことがあります。状態 $s$ で自分が $i$、相手が $j$ を選んだときに次の状態が $s'$ になる確率を**遷移確率**(transition probability)と呼び、$\Pr(s' \mid s, i, j)$ と書きます。どの $s$、$i$、$j$ についても、すべての $s'$ にわたる遷移確率の和は1です。遷移確率を生む運の要素の中身は、[11章](/battle/11-chance/)で扱います。

## 確率ゲーム

状態ごとに両者が同時に行動を選び、その行動と運によって次の状態が確率的に決まるゲームを、**確率ゲーム**(stochastic game)と呼びます。確率ゲームは L. S. Shapley の論文「Stochastic games」(1953年、*Proceedings of the National Academy of Sciences*)が導入しました。この論文は、各段階で正の確率でゲームが終わる2人零和の確率ゲームについて、ゲームの値と、各状態での行動の確率が状態だけで決まる最適戦略が存在することを示しています。

```mermaid
flowchart LR
    S0["状態 s0<br/>行列ゲーム M(s0)"] -->|"行動の組 (i, j) と運"| S1["状態 s1<br/>行列ゲーム M(s1)"]
    S0 -->|"別の結果"| S2["状態 s2<br/>行列ゲーム M(s2)"]
    S1 --> W["相手が全滅<br/>値 +1"]
    S1 --> S3["状態 s3"]
    S2 --> L["自分が全滅<br/>値 -1"]
    S2 --> S3
```

図は確率ゲームの形です。各状態には、その状態での行動の組ごとの利得を並べた行列ゲーム $M(s)$ があります。行動の組と運によって次の状態に移り、どちらかが全滅した状態で対戦が終わります。図の $s3$ のように、異なる経路から同じ状態に着くこともあります。

ポケモンの対戦では、利得は対戦の終わりにだけ生じます(勝ちなら $+1$、負けなら $-1$)。途中のターンの利得は0なので、状態の行列ゲーム $M(s)$ のセルは、次の状態から先の値で決まります。

## 状態の値の再帰式

**状態の値**(value of a state)は、その状態から対戦を始め、両者が最善を尽くしたときのゲームの値です。状態 $s$ の値を $v(s)$ と書きます。相手が全滅した状態の値は $+1$、自分が全滅した状態の値は $-1$ です。

それ以外の状態の値は、次の2つの式で決まります。

$$
M(s)_{ij} = \sum_{s'} \Pr(s' \mid s, i, j)\, v(s'), \qquad v(s) = \mathrm{val}\big(M(s)\big)
$$

$\mathrm{val}(M)$ は、行列 $M$ を利得行列とする零和ゲームの[ゲームの値](/solve/05-minimax/)を表す記号です。左の式は、状態 $s$ で自分が $i$、相手が $j$ を選んだときの利得を、次の状態の値を遷移確率で重み付けした平均(期待値)として決めています。右の式は、そうして作った行列ゲームの値を、状態 $s$ の値とする、という意味です。

この式は、$v(s)$ を次の状態の値 $v(s')$ を使って定義しています。このように、求めたいものを、同じ種類のより小さな問題の答えを使って定義することを**再帰**(recursion)と呼びます。対戦が有限のターン数で必ず終わるなら、$v(s')$ をさらに次の状態の値で書き直すことを繰り返すと、最後は全滅した状態の値 $\pm 1$ だけで書けるようになります。

$\mathrm{val}(M(s))$ の計算には、これまでの章の方法がそのまま使えます。$M(s)$ に[鞍点](/model/03-saddle-point/)があればその値、なければ[6章](/solve/06-linear-programming/)の線形計画法で値を求めます。

## 再帰式が値を与える理由

再帰式で求めた $v(s_0)$ が、何ターンも続く対戦全体のゲームの値になっていることを確かめます。前提は次の4つです。

- 2人零和のゲームです
- 対戦は有限のターン数で必ず終わります(この章では、後で述べる打ち切りによってこれを保証します)
- 各ターンの始めに、両者は現在の状態を知っています
- 各ターンには両者が同時に行動を選び、次の状態は現在の状態と行動の組だけで決まる遷移確率に従います

自分の戦略として、「各状態 $s$ で、行列ゲーム $M(s)$ の自分の最適戦略 $p^\ast(s)$ で行動を選ぶ」ものを考えます。この戦略を使うと、相手がどのように行動しても、状態 $s$ から先の期待利得が $v(s)$ 以上になることを、残りのターン数についての帰納法で示します。

対戦が終わった状態では、利得は $\pm 1$ でそのまま $v(s)$ に等しくなります。状態 $s$ から先は、どの次の状態 $s'$ からも期待利得が $v(s')$ 以上になっていると仮定します。状態 $s$ で相手が行動 $j$ を選ぶと、自分の期待利得は

$$
\sum_i p^\ast_i(s) \sum_{s'} \Pr(s' \mid s, i, j)\, (s' \text{ から先の期待利得}) \ \ge\ \sum_i p^\ast_i(s)\, M(s)_{ij} \ \ge\ v(s)
$$

です。1つ目の不等号は仮定から、2つ目の不等号は $p^\ast(s)$ が $M(s)$ の最適戦略であること([5章](/solve/05-minimax/))から成り立ちます。相手が $j$ を確率で選んでも、不等式を確率で重み付けして足せば同じ結論になります。相手の行動がそれまでの経緯に依存していても、$s'$ から先の期待利得が $v(s')$ 以上であることは仮定で保証されているので、議論は変わりません。

相手についても同じ議論が成り立ち、相手は各状態で $M(s)$ の最適戦略を使えば、自分の期待利得を $v(s)$ 以下に抑えられます。自分が $v(s_0)$ 以上を保証でき、相手が $v(s_0)$ 以下に抑えられるので、$v(s_0)$ が対戦全体のゲームの値です。同時に、各状態で $M(s)$ の最適戦略を使う戦略の組が、対戦全体の均衡になっています。

この議論で、「$s'$ から先のゲームは $s'$ だけで決まる」ことを使っています。状態に入れる情報を「それが同じなら先のゲームが同じになる」ように選ぶ理由はここにあります。状態に必要な情報が欠けていると、同じ $s'$ として扱われる局面で先のゲームが異なり、再帰式は正しい値を与えません。

## 例: 攻撃と積み技の撃ち合い

再帰式の計算を、1対1の小さな確率ゲームで行います。自分のポケモンと相手のポケモンが場にいて、どちらも行動は「攻撃」と「積み技」の2つです。設定は次の表のとおりです。数値はすべて例示のための仮定で、特定のポケモンのダメージ計算に基づくものではありません。

| | 自分 | 相手 |
| --- | --- | --- |
| HP(目盛り) | 20 | 20 |
| 攻撃のダメージ(積み技を使う前) | 2 か 3 | 3 か 4 |
| 攻撃のダメージ(積み技を使った後) | 4 か 5 | 4 か 5 |
| 行動の順 | 先に動く | 後に動く |

本書のモデルでは、次のように仮定します。

- HP は整数の目盛りで持ちます。ダメージは表の2通りのどちらかで、それぞれ確率1/2で決まります(ダメージの乱数を2通りに単純化した仮定です)
- 積み技は1回目だけ効果があり、2回目以降は何も起きません(1回で上限に達する積み技を想定しています)
- 自分が先に動きます。自分の攻撃で相手の HP が0以下になれば、相手は行動せずに自分の勝ちです。そうでなければ相手が行動し、自分の HP が0以下になれば自分の負けです

自分は、1回の攻撃では相手より弱いものの、つるぎのまい のような積み技で攻撃を大きく上げられるポケモンを想定しています。相手は、1回の攻撃は自分より強いものの、積み技の効果が小さいポケモンです。

状態は「自分の HP、相手の HP、自分が積み技を使ったか、相手が積み技を使ったか、経過ターン数」の5つの数の組です。各状態の行列ゲーム $M(s)$ は2×2で、各セルは、ダメージの組み合わせ4通り(自分の2通り×相手の2通り)の結果を確率1/4ずつで平均した値です。

## 後ろ向き帰納法と動的計画法

再帰式を計算するには、対戦の終わりに近い状態の値から順に求めていきます。終わりから始めの方へさかのぼって値を決める方法を**後ろ向き帰納法**(backward induction)と呼びます。前の節で値の存在を示した帰納法と同じ順序で、実際に値を計算する方法です。展開形のゲームでの後ろ向き帰納法は[14章](/imperfect/14-extensive-form/)で扱います。

**動的計画法**(dynamic programming)は、大きな問題を部分問題に分け、各部分問題を1回だけ解いて答えを保存し、それを組み合わせて元の問題の答えを得る方法の総称です。R. Bellman の書籍「Dynamic Programming」(1957年、Princeton University Press)が、多段階の意思決定の数学理論として、この名称と基本原理を示しました。確率ゲームの再帰式では、各状態の値 $v(s)$ が部分問題です。

同じ状態には、異なる経路から到達することがあります。例の撃ち合いで両者が攻撃を続けると、1ターン目に自分が2、2ターン目に3のダメージを与えた経路と、1ターン目に3、2ターン目に2を与えた経路は、相手の HP が同じ15になります。相手のダメージも同じなら、2つの経路は同じ状態に着きます。再帰式をそのままプログラムにすると、同じ状態の値を経路の数だけ計算し直すことになります。

**メモ化**(memoization)は、関数の計算結果を引数ごとに表に保存しておき、同じ引数で呼ばれたときは計算せずに表の値を返す方法です。状態を引数とする値の計算にメモ化を使うと、各状態の値を1回だけ計算すれば済みます。メモ化した再帰は、動的計画法を実装する一般的な方法の1つです。

## 実験: メモ化の有無で評価する状態の数を比べる

例の撃ち合いを、打ち切りのターン数 $T$ を1から10まで変えて解き、利得行列を作って解いた状態の数を数えます。打ち切りは次の節で説明する方法で、ここでは「$T$ ターン目で再帰を止める」と考えてください。メモ化なしの再帰は計算量が大きいので、$T = 6$ までにしています。メモ化ありの場合は、解いた状態のうち、鞍点があって値がすぐに決まったものの数と、2×2の解の公式([4章](/model/04-mixed-strategy/))で解いたものの数も表示します。

<MoonPlay snippet="ch10/memo" title="メモ化の有無で評価する状態の数を比べる" />

メモ化なしの数は、$T = 5$ で 69905 です。この値は $1 + 16 + 16^2 + 16^3 + 16^4$ に等しく、各状態から行動の組4通り×ダメージの組4通り=16通りの次の状態に分かれる木の節の数になっています。$T = 6$ では 1113367 で、$1 + 16 + \cdots + 16^5 = 1118481$ より少し少なくなります。決着がついて枝が終わる経路が出てくるからです。1ターン増えるごとに、数はおよそ16倍になります。

メモ化ありの数は、$T = 6$ で 1203、$T = 10$ でも 2965 です。メモ化ありの数は、到達しうる異なる状態の数で、HP の目盛りと積み技の有無とターン数の組み合わせの範囲に収まります。$T = 6$ では、メモ化によって解く状態の数がおよそ925分の1になっています。

鞍点の列は、メモ化ありで解いたすべての状態の数に等しく、2×2の公式の列はすべて0です。この撃ち合いでは、すべての状態の $M(s)$ に鞍点がありました。後で読む pkdx の `value` も、線形計画法を解く前に鞍点を調べ、鞍点があればその値を使います。交代読みのように鞍点のない状態では、2×2の公式や線形計画法で値を求める必要があります。

## 打ち切りと評価関数

実際の対戦の状態は、HP、能力ランク、状態異常、天候などの組み合わせで非常に多く、対戦が終わるまで再帰をたどると計算が終わりません。そこで、決めたターン数で再帰を止めます。再帰を決めた深さ(ここではターン数)で止め、その時点の状態の値を推定値で置き換えることを**打ち切り**(truncation)と呼びます。打ち切った状態の値を与える関数を**評価関数**(evaluation function)と呼びます。

pkdx の評価関数は、HP の割合の差の半分です。選出した各ポケモンの残り HP を最大 HP で割り、ひんしのポケモンは0として平均した値を、自分について $h_{\text{自分}}(s)$、相手について $h_{\text{相手}}(s)$ と書くと、打ち切った状態の評価は次の式です。

$$
e(s) = \frac{h_{\text{自分}}(s) - h_{\text{相手}}(s)}{2}
$$

$h$ は0から1の値なので、$e(s)$ は $-0.5$ から $0.5$ の範囲に入ります。全滅で決着した状態の値 $\pm 1$ とは、常に区別されます。打ち切りのターン数を $T$ とすると、打ち切った再帰は次のようになります。

$$
v_T(s) = \begin{cases} \pm 1 & \text{どちらかが全滅している} \\ e(s) & \text{経過ターン数が } T \text{ に達した} \\ \mathrm{val}\big(M_T(s)\big) & \text{それ以外} \end{cases}
$$

$M_T(s)$ は、$v$ の代わりに $v_T$ を使って作った行列です。打ち切りによって対戦は必ず有限のターンで終わるので、前の節の議論から、$v_T(s_0)$ は「$T$ ターン目で評価関数の値を利得として受け取るゲーム」の値になります。両者がどの行動を選んでも $T$ ターン以内に必ず決着がつくなら、$v_T(s_0)$ は元の対戦のゲームの値と一致します。均衡の戦略どうしで $T$ ターン以内に決着がつくだけでは、一致するとは限りません。どちらかが対戦を打ち切りの先まで延ばす行動を選ぶと、その先は評価関数の値で数えられ、その値が元の対戦の値と異なりうるからです。

## 実験: 打ち切りのターン数で結論が変わる

例の撃ち合いを、打ち切りのターン数 $T$ を1から10まで変えて解きます。出力の1つ目の見出しでは、$T$ ごとに、初めの状態の値、初手の均衡で自分と相手が積み技を選ぶ確率、均衡の戦略どうしで対戦したときに打ち切りのターンまで決着がつかない確率を表示します。2つ目と3つ目の見出しは、$T = 2$ と $T = 6$ の初手の行列 $M(s_0)$ です。4つ目と5つ目の見出しは、$T = 5$ と $T = 6$ で均衡の戦略どうしが対戦したときの、勝ち・負け・打ち切りの確率と、打ち切った経路の評価関数の値が値に加える分です。最後に、打ち切りを十分に深くした $T = 30$ の値と、それを勝率に直した値を表示します。

<MoonPlay snippet="ch10/horizon" title="打ち切りのターン数を変えて撃ち合いを解く" />

行列のセルは、自分から見た $\pm 1$ の尺度の値です。$T = 1$ と $T = 2$ では、初手の均衡は両者とも攻撃で、自分が積み技を選ぶ確率は0です。$T = 2$ の行列を見ると、自分の攻撃の行は、相手が攻撃なら $-0.0500$、積み技なら $0.0125$ で、どちらも積み技の行($-0.0625$、$0.0000$)より大きくなっています。

この結論は、期待ダメージで説明できます。4ターン目までは誰も倒れないので(20の HP に対して、4ターンで与えられるダメージは最大でも16です)、評価関数は HP の線形の式で、両者の期待ダメージの差だけで決まります。自分の期待ダメージは相手の行動によらず、相手の期待ダメージも自分の行動によらないので、両者はそれぞれ自分の期待ダメージを大きくする行動を選びます。自分が攻撃を2回続けると期待ダメージは $2.5 + 2.5 = 5$ です。1ターン目に積み技、2ターン目に攻撃すると $0 + 4.5 = 4.5$ で、攻撃を続けるほうが大きくなります。打ち切りが2ターンでは、積み技で上がった攻撃を1回しか使えないからです。

$T = 3$ から、初手の均衡は自分の積み技に変わります。積み技の後の攻撃を2回使えるので、期待ダメージは $0 + 4.5 + 4.5 = 9$ になり、攻撃を3回続けた $7.5$ を上回るからです。ただし値は $T = 3$ で $-0.0375$、$T = 4$ で $-0.0125$ と、まだ負です。相手は攻撃を続けるほうが期待ダメージが大きく($T = 3$ で $3 \times 3.5 = 10.5$、$T = 4$ で $14$)、自分の期待ダメージ(9 と 13.5)を上回るからです。例えば $T = 4$ の値は $(13.5 - 14)/20/2 = -0.0125$ で、出力と一致します。$T = 5$ では値が $0.0039$ になり、相手も初手で積み技を選びます。このときは、均衡の戦略どうしで確率0.8789の経路が打ち切りまで決着しません。

$T = 6$ では値が $0.8828$ になり、決着がつかない確率は0になります。均衡の戦略どうしでは6ターン以内に必ず決着がつき、値は評価関数を含みません。$T = 6$ の行列では、自分の積み技の行が攻撃の行より大きく、相手は自分の積み技に対して積み技を返す($0.8828 < 0.9414$)のが最善です。$T = 7$ 以降と $T = 30$ の値も $0.8828$ で変わらないので、この例では $T = 6$ で打ち切りの影響がなくなっています。決着がつかない確率が0の値は勝ち負けだけで決まるので、$u = 2w - 1$ で勝率に直せて、自分の勝率は $(1 + 0.8828)/2 = 0.9414$ です。

この例では、打ち切りを4ターンにすると「自分がやや不利」、6ターンにすると「自分が勝率0.94で有利」という、逆の結論になります。積み技の価値は、積み技で上がった攻撃を使い切るまでのターンを読まないと評価に現れません。

## ホライズン効果

探索を決めた深さで打ち切り、評価関数で補うと、打ち切りの深さによって結論が変わることがあります。この現象を**ホライズン効果**(horizon effect)と呼びます。ホライズン(horizon)は、ここでは打ち切りの深さを指します。

ホライズン効果には、向きの異なる2つの形があります。

- **効果が打ち切りの先に現れる行動を、低く評価します**: 実験の積み技がこの形です。評価関数は HP の割合だけを数えるので、積み技で能力ランクが上がった状態は、HP が同じなら何もしていない状態と同じ評価になります。上がった攻撃が HP の差に変わる前に打ち切ると、積み技は1ターンを使っただけの行動として評価されます
- **悪い出来事を打ち切りの先へ送る行動を、高く評価します**: 自分のポケモンが倒される出来事を打ち切りの後に遅らせるだけの行動があると、評価関数はその出来事を数えないので、その行動は実際より高く評価されます

ホライズン効果は、打ち切りを深くすれば弱まりますが、計算量は深さとともに増えます。pkdx の既定の打ち切りは5ターンです(`semantics.mbt` の `DP_TURN_LIMIT`)。3体を倒し切る最短の決着(この章の最後に見るとおり、最低3ターンです)を含めつつ、計算量を抑える値です。打ち切りを4ターン以上にしたときに pkdx が使う計算の工夫(スクリーニング)は、[16章](/imperfect/16-scaling/)の「スクリーニング」の節で扱います。9章の `pkdx select` の例で、打ち切りを2ターンから3ターンにすると均衡が変わったのも、この効果の現れです。評価関数が数えていないもの(能力ランク、状態異常、場のポケモンなど)は、[27章](/advanced/27-model-limits/)で詳しく扱います。

## pkdx の値は評価値である

打ち切ったゲームの値 $v_T(s_0)$ は、均衡の戦略どうしで対戦したときの、最後の利得の期待値です。最後の利得は、全滅で決着した経路では $\pm 1$、打ち切った経路では評価関数の値 $e(s)$ です。このため、$v_T(s_0)$ は次のように分けられます。

$$
v_T(s_0) = \Pr(\text{勝ち}) \cdot 1 + \Pr(\text{負け}) \cdot (-1) + \Pr(\text{打ち切り}) \cdot \mathbb{E}\big[e(s) \mid \text{打ち切り}\big]
$$

確率と期待値は、均衡の戦略どうしで対戦したときのものです。打ち切りの確率が0なら、第3項は消え、$v_T(s_0) = 2\Pr(\text{勝ち}) - 1$ となって勝率に直せます。打ち切りの確率が正なら、$v_T(s_0)$ は勝ちと負けの確率と HP の割合の差が混ざった値で、勝率には直せません。実験の $T = 5$ の内訳は、勝ちが0.0625、負けが0.0586、打ち切りが0.8789で、打ち切った経路の評価関数の値が加える分は0です。両者が1ターン目に積み技を使った後は、どちらの攻撃も4か5のダメージで、打ち切った経路の HP の差が平均で0になるからです。値 $0.0039$ は勝ちと負けの確率の差 $0.0625 - 0.0586$ ですが、87.89%の経路で決着がついていないので、$(1 + 0.0039)/2$ を勝率と読むことはできません。$T = 6$ の内訳は、勝ちが0.9414、負けが0.0586、打ち切りが0で、$v_6(s_0) = 2 \times 0.9414 - 1 = 0.8828$ です。

本書では、pkdx が返す値を**評価値**(evaluation value)と呼びます。評価値は本書の用語で、全滅で決着した経路の $\pm 1$ と、打ち切った経路の評価関数の値を、均衡の戦略のもとで平均した値です。9章の `pkdx select` の `value` も、選出の利得行列のセルも、評価値です。

公式大会のお知らせには、対戦の総合時間が切れると対戦が終わり、残ったポケモンの数と HP で勝敗が決まる、とあります(数と HP の比べ方の細部は公式には書かれていません)。pkdx の打ち切りは計算のための打ち切りで、この規則を表したものではありません。pkdx の評価関数も、HP の割合の差を $-0.5$ から $0.5$ の連続的な値にしたもので、打ち切った状態を勝ちか負けに決める規則とは異なります。

## 実装を読む: pkdx switching_game.mbt SwitchingGameState / terminal_value

pkdx(commit dbded21)で、シングルの対戦の状態を表す型は `SwitchingGameState` です。`refs/pkdx/src/payoff/switching_game.mbt` の22〜39行目、222行目、231行目を引用します。

```moonbit
///|
/// Immutable state of a `SwitchingGame`: which Pokemon is active on each
/// side, HPs for all Pokemon, stat ranks of the current actives (clamped to
/// `[-2, +2]` per the payoff-layer convention; holders listed in
/// `ability_tracks_full_stages` use `[-6, +6]`, see `clamp_rank_for`; reset on
/// switch), and turn
/// counter. Used as a `HashMap` key for the memoized `value` recursion.
///
/// `my_ranks` / `opp_ranks` have length 5: `[A, B, C, D, S]` (see
/// `move_meta.mbt` for the index convention). They track only the currently-
/// active Pokemon; a `Switch` action resets them to `[0, 0, 0, 0, 0]`.
pub(all) struct SwitchingGameState {
  my_active : Int
  opp_active : Int
  my_hps : Array[Int]
  opp_hps : Array[Int]
  my_ranks : Array[Int]
  opp_ranks : Array[Int]
  // (中略)
  turn : Int
  // (中略)
} derive(Debug, Eq, Hash)
```

この型は、本文の状態 $s$ を表します。ドキュメントコメントのとおり、両者の場のポケモン(`my_active`、`opp_active`)、全員の HP(`my_hps`、`opp_hps`)、場のポケモンの能力ランク(`my_ranks`、`opp_ranks`)、経過ターン数(`turn`)を持ちます。省いた部分には、状態異常、メガシンカの使用、天候、フィールド、壁、設置技、持ち物の消費などの欄が並び、全部で72個の欄があります。「それが同じなら先のゲームが同じになる」ように状態を作る、という本文の考え方を、対戦の仕様ごとに欄を足して実装しています。

能力ランクは、攻撃・防御・特攻・特防・素早さの5つで、交代すると0に戻ります。ランクの範囲は $-2$ から $+2$ に制限しています。状態の数を抑えるためのモデルの単純化で、影響は27章で扱います。例外として、ドキュメントコメントのとおり、一部の特性の持ち主だけはランクを $-6$ から $+6$ の範囲で扱います。`derive(Debug, Eq, Hash)` は、状態どうしを比較し、ハッシュ値を計算できるようにする指定です。これによって状態をそのまま `HashMap` の鍵に使え、ドキュメントコメントのとおり、メモ化した `value` の再帰の表の鍵になります。

評価関数は、同じファイルの499〜552行目の `hp_ratio` と `terminal_value` です。

```moonbit
///|
/// Average HP ratio across a team: `Σ max(hp_i, 0)/max_hp_i / N`, in [0, 1].
fn hp_ratio(hps : Array[Int], team : Array[Combatant]) -> Double {
  let n = hps.length()
  if n == 0 {
    return 0.0
  }
  let mut total = 0.0
  for i in 0..<n {
    let max_hp = combatant_max_hp(team[i])
    if max_hp > 0 {
      let cur = if hps[i] > 0 { hps[i] } else { 0 }
      total += cur.to_double() / max_hp.to_double()
    }
  }
  total / n.to_double()
}

///|
/// Terminal value of `state`:
/// - `Some(-1.0)` if all `my_hps` are 0 (my team wiped)
/// - `Some(+1.0)` if all `opp_hps` are 0 (opp team wiped)
/// - `Some((my_ratio - opp_ratio) / 2)` if both still alive but
///   `turn >= turn_limit`; clamped to [-1, +1]
/// - `None` otherwise (non-terminal)
pub fn terminal_value(
  state : SwitchingGameState,
  my_team : Array[Combatant],
  opp_team : Array[Combatant],
  turn_limit : Int,
) -> Double? {
  let my_alive = any_alive(state.my_hps)
  let opp_alive = any_alive(state.opp_hps)
  if !my_alive {
    return Some(-1.0)
  }
  if !opp_alive {
    return Some(1.0)
  }
  if state.turn >= turn_limit {
    let my_r = hp_ratio(state.my_hps, my_team)
    let opp_r = hp_ratio(state.opp_hps, opp_team)
    let delta = (my_r - opp_r) / 2.0
    let clamped = if delta > 1.0 {
      1.0
    } else if delta < -1.0 {
      -1.0
    } else {
      delta
    }
    return Some(clamped)
  }
  None
}
```

`hp_ratio` は、本文の $h$ を計算します。チームの各ポケモンについて、0未満を0にした残り HP を最大 HP(`combatant_max_hp(team[i])`)で割り、チームの体数 $N$ で割って平均します。選出した3体のうち2体がひんしなら、その2体は0として平均に入ります。`combatant_max_hp` が返すのは、ダメージ計算が防御側の HP に使うのと同じ Lv.50 の最大 HP です。HP の初期値も同じ関数で決まるので、残り HP、ダメージ、分母の単位はそろっています。

`terminal_value` は、状態が終わりかどうかを判定し、終わりならその値を返します。自分が全滅していれば $-1$、相手が全滅していれば $+1$、経過ターン数が `turn_limit` 以上なら `(my_r - opp_r) / 2` を返し、それ以外は `None`(まだ終わっていない)を返します。3つ目の式が本文の評価関数 $e(s)$ です。$h$ は0から1なので `delta` は $-0.5$ から $0.5$ に入り、$[-1, 1]$ への切り詰め(`clamped`)が働くことはありません。

判定の順序には意味があります。自分の全滅を先に調べるので、両者が同時に全滅した状態は $-1$(自分の負け)になります。これは pkdx のモデルの取り決めです。Play! Pokémon の大会規定(VGC Tournament Handbook)は、最終ターンに双方のポケモンが同時に倒れた場合は、ゲームが内部の規則で自動的に勝者を決めるとしていて、その規則の中身は公開されていません。pkdx はこの場合を常に行プレイヤーの負けとして扱うので、9章で触れたとおり、同じ構築どうしでもモデルは厳密には対称になりません。

## 実装を読む: pkdx switching_game_turn.mbt value

状態の値の再帰を計算するのは、`refs/pkdx/src/payoff/switching_game_turn.mbt` の `value` です。3971〜4024行目と4067〜4125行目を引用します。両者の行動を列挙する部分(4025〜4066行目)は省きます。

```moonbit
///|
/// Recursive Nash value of a `SwitchingGameState`. Solves a per-state zero-sum
/// matrix whose cells are `value(next_state, ...)` for each action pair.
/// Memoized by `cache` (state-value memo) and `dmg_cache` (damage-table memo);
/// both caches' hit/miss counters are recorded on `stats` and `dmg_cache`
/// respectively.
///
/// ## αβ-pruning semantics
///
/// `alpha` / `beta` bracket the range of values the caller cares about:
/// `alpha ≤ v ≤ beta`. Both bounds are used, and in either cutoff `value`
/// returns a bound instead of the exact Nash value and does not cache it:
///
/// - β-cutoff: while filling rows, `value` keeps the pure-maximin lower bound
///   `lower = max_i min_j A[i][j]` (Nash ≥ `lower`). Once
///   `lower ≥ beta - VALUE_PRUNE_EPS`, it skips the remaining rows and returns
///   `lower`, a lower bound on the Nash value.
/// - α-cutoff: after all rows are filled, it computes the pure-minimax upper
///   bound `upper = min_j max_i A[i][j]` (Nash ≤ `upper`). If
///   `upper ≤ alpha + VALUE_PRUNE_EPS`, it skips the LP and returns `upper`,
///   an upper bound on the Nash value.
///
/// The recursion is **conservative**: it only prunes at the current node and
/// always calls children with the full range `(-1.0, +1.0)`. Payoffs lie in
/// `[-1, +1]`, so with that range a cutoff fires only when the bound is
/// within `VALUE_PRUNE_EPS` of ±1, and the returned bound is within that
/// margin of the exact value.
pub fn value(
  state : SwitchingGameState,
  my_team : Array[Combatant],
  opp_team : Array[Combatant],
  turn_limit : Int,
  cache : @hashmap.HashMap[SwitchingGameState, Double],
  stats : ValueStats,
  dmg_cache : DamageCache,
  alpha? : Double = -1.0,
  beta? : Double = 1.0,
  depth? : Int = 0,
) -> Double {
  match terminal_value(state, my_team, opp_team, turn_limit) {
    Some(v) => return v
    None => ()
  }
  match cache.get(state) {
    Some(v) => {
      stats.hits = stats.hits + 1
      dp_profile_add(dp_profile_hits)
      return v
    }
    None => {
      stats.misses = stats.misses + 1
      dp_profile_add(dp_profile_nodes)
    }
  }
  // (中略)
  if actions_me.length() == 0 {
    return -1.0
  }
  if actions_opp.length() == 0 {
    return 1.0
  }
  let rows = actions_me.length()
  let cols = actions_opp.length()
  let data = Array::make(rows, ([] : Array[Double]))
  for i in 0..<rows {
    data[i] = Array::make(cols, 0.0)
  }
  let mut total_outcomes = 0
  // Running pure-maximin lower bound on the Nash value. Nash(A) ≥ max_i row_min_i
  // holds for every filled row, so once this lower bound is ≥ β we can
  // return it: the caller only needs `≤ β` to be informative.
  let mut lower = -2.0 // sentinel: any actual row_min ∈ [-1, +1] will dominate
  let mut pruned_early = false
  for i in 0..<rows {
    let mut row_min = 2.0 // sentinel: any actual cell ∈ [-1, +1] will dominate
    for j in 0..<cols {
      let outcomes = attempt_turn_with_cache(
        state,
        actions_me[i],
        actions_opp[j],
        my_team,
        opp_team,
        dmg_cache,
      )
      total_outcomes = total_outcomes + outcomes.length()
      let mut ev = 0.0
      for outcome in outcomes {
        let (prob, next) = outcome
        ev += prob *
          value(
            next,
            my_team,
            opp_team,
            turn_limit,
            cache,
            stats,
            dmg_cache,
            depth=depth + 1,
          )
      }
      data[i][j] = ev
      if ev < row_min {
        row_min = ev
      }
    }
    if row_min > lower {
      lower = row_min
    }
    // β-cutoff: Nash(A) ≥ lower ≥ β ⇒ caller's interest range exhausted.
    if lower >= beta - VALUE_PRUNE_EPS {
      pruned_early = true
      break
    }
  }
```

この関数は、状態 `state` の値 $v_T(s)$ を計算します。最初に `terminal_value` で終わりの状態かを調べ、終わりならその値を返します。次に、表 `cache` に `state` の値があれば、それを返します。`cache` の鍵は `SwitchingGameState` そのもので、これがメモ化です。`stats.hits` と `stats.misses` は、表で見つかった回数と見つからずに計算した回数を数えます。

省いた部分では、両者の行動の一覧 `actions_me` と `actions_opp` を `alive_actions` で作ります。自分の行動が1つもなければ $-1$、相手の行動が1つもなければ $+1$ を返します。

二重のループは、本文の行列 $M(s)$ を `data` に作ります。`attempt_turn_with_cache` は、状態と行動の組から、次の状態とその確率の組 `(prob, next)` の一覧を返します。`prob` が遷移確率 $\Pr(s' \mid s, i, j)$、`next` が $s'$ で、`ev` に `prob` × `value(next, ...)` を足していく部分が、本文の式 $M(s)_{ij} = \sum_{s'} \Pr(s' \mid s, i, j)\, v(s')$ です。次の状態の値は `value` 自身を呼んで求めるので、関数は再帰になっています。偶然の結果を確率で平均するこの部分の詳細は、11章で読みます。

ループの中で、各行の最小値 `row_min` と、それまでの行の最小値の最大 `lower` を更新しています。`lower` は[3章](/model/03-saddle-point/)のマックスミニで、行列ゲームの値は常にマックスミニ以上なので、`lower` は値の下界([16章](/imperfect/16-scaling/))です。行を足していくと `lower` は大きくなるだけなので、途中の行までで計算した `lower` も、行列全体の値の下界になっています。

`lower` が `beta` 以上になると、残りの行を計算せずにループを抜けます。これが β 側の枝刈りです。`beta` は、呼び出し側が関心を持つ値の上限で、値が `beta` 以上であることさえわかればよい呼び出し側には、それ以上の計算が要りません。続きの部分を引用します(4126〜4192行目)。

```moonbit
  if pruned_early {
    // Do NOT cache: the returned value is a lower bound, not the exact Nash.
    // A different caller with a wider β would miss the true value.
    dp_profile_add(dp_profile_pruned)
    maybe_emit_dp_node(stats, depth, rows, cols, total_outcomes, "pruned")
    return lower
  }
  // All rows filled: compute upper = min over j of col_max[j], which is now
  // the tight minimax bound on this node's Nash value (Nash(A) ≤ upper).
  let mut upper = 2.0
  for j in 0..<cols {
    let mut col_max = -2.0
    for i in 0..<rows {
      let v = data[i][j]
      if v > col_max {
        col_max = v
      }
    }
    if col_max < upper {
      upper = col_max
    }
  }
  // α-cutoff: caller's interest range is `[alpha, beta]`. If Nash ≤ upper ≤ α,
  // we know the value is below the caller's threshold without solving the LP.
  // Return `upper` as a valid upper bound; do NOT cache because a different
  // caller with a tighter `α` would miss the true Nash. Symmetric to the
  // β-cutoff above (which returns `lower` as a valid lower bound).
  if upper <= alpha + VALUE_PRUNE_EPS {
    dp_profile_add(dp_profile_pruned)
    maybe_emit_dp_node(stats, depth, rows, cols, total_outcomes, "alpha_pruned")
    return upper
  }
  // Pure saddle check: maxmin == minmax within tolerance ⇒ skip the LP. Speeds
  // up trivially-resolved subgames and avoids funnelling highly degenerate
  // matrices into the simplex path.
  if upper - lower <= VALUE_SADDLE_TOL {
    let saddle = (upper + lower) / 2.0
    cache.set(state, saddle)
    dp_profile_add(dp_profile_saddle)
    maybe_emit_dp_node(stats, depth, rows, cols, total_outcomes, "saddle")
    return saddle
  }
  let m = match @nash.FiniteMatrix::new(data) {
    Ok(x) => x
    Err(_) => return 0.0
  }
  let lp = @nash.solve_zero_sum(m) catch {
    _ => {
      silent_dp_fallback_count.val = silent_dp_fallback_count.val + 1
      dp_profile_add(dp_profile_lp_fail)
      return 0.0
    }
  }
  let result = match lp {
    Optimal(value~, ..) => {
      dp_profile_add(dp_profile_lp)
      value
    }
    _ => {
      dp_profile_add(dp_profile_lp_fail)
      0.0
    }
  }
  cache.set(state, result)
  maybe_emit_dp_node(stats, depth, rows, cols, total_outcomes, "nash")
  result
}
```

β 側の枝刈りで抜けた場合は `lower` を返し、表 `cache` に保存しません。コード内のコメントのとおり、返す値は下界であり、正確な値ではないからです。この状態を、より広い区間(大きな `beta`)を持つ別の呼び出し側が後で評価すると、表に下界が保存されていれば、正確な値の代わりに下界を受け取ってしまいます。表には、どの呼び出し側にも正しい正確な値だけを保存する必要があります。

ドキュメントコメントの最後の段落は、この実装の枝刈りが保守的(conservative)であると述べています。子の状態を呼ぶときは `alpha` と `beta` を渡さず、常に既定の区間 $(-1, +1)$ で呼びます。このため、`beta` は常に $+1$ で、β 側の枝刈りが起きるのは、ある行の最小値が $1 - 10^{-12}$ 以上になったとき(許容誤差 `VALUE_PRUNE_EPS` は3905行目で $10^{-12}$)、つまり自分がその行動を選べば相手が何を選んでも勝ちが決まる場合だけです。その場合、下界 `lower` と $+1$ の差は $10^{-12}$ 以下で、値はその間にあるので、返す値と正確な値の差も $10^{-12}$ 以下です。それでも表に保存しないのは、関数の取り決めとして、枝刈りで返す値を下界として扱っているからです。

すべての行を計算した後は、各列の最大値の最小 `upper` を求めます。これは3章のミニマックスで、値の上界です。`upper` が `alpha` 以下なら、線形計画法を解かずに `upper` を返し、これも表に保存しません(α 側の枝刈り)。ドキュメントコメントの α-cutoff の項目が、この処理です。子を既定の区間で呼ぶので `alpha` は常に $-1$ で、この枝刈りが起きるのは、相手がある列を選べば自分の負けが決まる場合だけです。

次が純粋な鞍点の近道です。`upper - lower` が `VALUE_SADDLE_TOL`($10^{-10}$、3899行目)以下なら、マックスミニとミニマックスが一致しているので、鞍点があります。その場合は線形計画法を解かずに、両者の平均を値として表に保存して返します。nash-mbt の `detect_pure_saddle` が平均を返すのと同じ考え方です(3章)。実験の撃ち合いのようにすべての状態に鞍点がある対戦では、線形計画法を一度も解かずに値が決まります。

鞍点がなければ、nash-mbt の `solve_zero_sum` で行列ゲームを解き、値を表に保存して返します。ここには実装上の注意点が2つあります。1つ目は、[8章](/solve/08-exploitability/)で読んだ検算(`solve_with_fallback`)を通らないことです。8章の検算は選出の利得行列(スクリーニングの粗い行列を含みます。[16章](/imperfect/16-scaling/))を解くときに使われ、DP の各状態の行列は `solve_zero_sum` の結果をそのまま使います。2つ目は、解けなかった場合に 0.0 を値とすることです。`solve_zero_sum` がエラーを返すと `silent_dp_fallback_count` を1増やして 0.0 を返し、最適解以外の結果のときは 0.0 を表に保存します。0.0 は評価値の尺度で互角を表す値なので、解けなかった状態は互角として扱われます。

## 実装を読む: pkdx switching_game_turn.mbt alive_actions / transition_with_cache

最後に、ひんしの後の交代を pkdx がどう扱うかを確かめます。各状態で両者が選べる行動は、`alive_actions` が決めます。`refs/pkdx/src/payoff/switching_game_turn.mbt` の4430〜4434行目、4447〜4458行目、4481〜4494行目、4506〜4516行目を引用します。

```moonbit
///|
/// Enumerate legal actions for a side whose `active` slot is Pokemon `active`.
/// If `active` is alive, all of its moves (power=0 included) are legal. If
/// `active` is fainted (HP = 0), only `Switch(i)` actions to alive teammates
/// are legal (forced-switch semantics).
// (中略)
pub fn alive_actions(
  active : Int,
  hps : Array[Int],
  team : Array[Combatant],
  mega_used : Bool,
  must_recharge? : Bool = false,
  moves_used? : Array[Int] = [],
  can_switch? : Bool = true,
  choice_lock? : Int = -1,
  two_turn_lock? : Int = -1,
) -> Array[ActionKind] {
  let active_alive = hps[active] > 0
  // (中略)
  let moves = team[active].moves
  let out : Array[ActionKind] = []
  if active_alive {
    for i in 0..<moves.length() {
      if last_resort_barred(moves, i, used_for_slot) {
        continue
      }
      // スカーフ固定。-1 のときは条件が偽で、push 順は従来どおり。
      if choice_lock >= 0 && i != choice_lock {
        continue
      }
      out.push(UseMove(i))
    }
  }
  // (中略)
  // バインド中の生存アクティブは交代できない。ひんしの強制交代は残す。
  // `can_switch` の既定 true は、バインドが 0 の呼び出しと同じ行動列になる。
  if !active_alive || can_switch {
    for i in 0..<hps.length() {
      if i != active && hps[i] > 0 {
        out.push(Switch(i))
      }
    }
  }
  out
}
```

この関数は、場のポケモン `active` の側が選べる行動の一覧を返します。場のポケモンがひんしでなければ、持っている技(威力0の技を含む)を使う `UseMove(i)` と、ひんしでない控えへの `Switch(i)` が並びます。場のポケモンがひんし(HP が0)なら、`active_alive` が偽になって技は並ばず、`!active_alive` の条件で、ひんしでない控えへの `Switch(i)` だけが並びます。ドキュメントコメントの「forced-switch semantics」がこの扱いです。引用に残した `choice_lock` と `can_switch` は、持ち物による技の固定とバインド中の交代の制限で、どちらも選べる行動を減らす条件です。

前の節の `value` は、自分と相手についてこの関数を呼び、返った一覧 `actions_me` と `actions_opp` を行列 $M(s)$ の行と列にします。`alive_actions` が返す一覧が、状態 $s$ の行列ゲームで各プレイヤーが選べる行動の集合です。場のポケモンがひんしの側では、$M(s)$ のその側の行動は交代だけになります。

pkdx のモデルでは、場のポケモンがひんしになった状態も、普通の状態と同じ1ターンの行列ゲームとして解きます。ひんしになった側の行動は交代先の選択だけで、もう一方の側は、同じターンに技も交代も選べます。自分の交代と相手の技の組は $M(s)$ の1つのセルで、その遷移は、`transition_with_cache` の自分の交代と相手の技の組の処理(1803行目からの部分)を通ります。

```moonbit
    (Switch(i), UseMove(mj)) => {
      my_active_new = i
      // (中略)
        pre_dmg_defender_hp = my_hps_new[i]
        attack_event = Some((false, i, opp_team[state.opp_active].moves[mj], mj))
```

自分の場のポケモンを交代先 `i` にし、相手の技の対象 `attack_event` を交代先 `i` にしています。ひんしの後の交代でも、このターンの相手の技は、交代で出たポケモンに当たります。死に出しの交代に専用の処理はなく、通常の交代と技の組と同じ処理を通ります。このターンの終わりに `turn` は1増えるので、死に出しの交代も打ち切りのターン数を1つ使います。

ひんしの後の交代の手順の細部(交代先がいつ場に出るか、相手がそれを見てから次の行動を選べるか)は、本書では公式の資料で確認できていません。比較のため、[14章](/imperfect/14-extensive-form/)のモデル1と同じく、ひんしになったポケモンの代わりがそのターンの行動が終わった後に場に出て、両者がそのポケモンを見てから次のターンの行動を選ぶ手順を考えます。pkdx のモデルとこの手順の違いは次の2つです。

- **相手が1回多く行動できます**: pkdx では、死に出しのターンに相手が技を選べ、その技が交代で出たポケモンに当たります。比較の手順では、死に出しの直後に相手が技を撃つ機会はありません
- **相手は交代先を知らずに行動を選びます**: pkdx では、交代先の選択と相手の行動の選択が同じ行列ゲームの中で同時に行われます。比較の手順では、相手は交代で出たポケモンを見てから次の行動を選べます

このため、pkdx の値には、死に出しのターンに相手が得る行動の分と、交代先を同時に読み合う分が含まれます。打ち切りのターン数も、死に出しのターンを含めて数えます。死に出しのターンにも相手の技が交代先に当たるので、3体を倒すのに必要なターン数は、死に出しのターンを含めて数えても最低3です。ホライズン効果の節で触れた、既定の打ち切りが含める最短の決着は、このターン数です。

## まとめ

- 対戦は、状態ごとに両者が同時に行動を選び、行動と運によって次の状態が確率的に決まる確率ゲームとして書けます。状態は、それが同じなら先のゲームが同じになるように情報を選びます
- 状態の値は再帰式 $v(s) = \mathrm{val}(M(s))$、$M(s)_{ij} = \sum_{s'} \Pr(s' \mid s, i, j)\, v(s')$ で決まります。有限のターンで終わる2人零和の確率ゲームでは、この値が対戦全体のゲームの値で、各状態で $M(s)$ の最適戦略を使うことが均衡になります
- 後ろ向き帰納法で終わりに近い状態から値を求め、メモ化で同じ状態を1回だけ解くのが動的計画法です。実験では、6ターンの打ち切りで解く状態の数が 1113367 から 1203 に減りました
- 打ち切りは、決めたターン数で再帰を止めて評価関数で値を補う方法です。pkdx の評価関数は HP の割合の差の半分で、$-0.5$ から $0.5$ の値をとります
- 打ち切りの深さで結論が変わるホライズン効果があります。実験では、積み技の価値は打ち切りが3ターン以上で初めて現れ、値は4ターンの $-0.0125$ から6ターンの $0.8828$ に変わりました
- pkdx の値は、全滅の $\pm 1$ と打ち切りの評価を均衡のもとで平均した評価値で、打ち切りの確率が0でなければ勝率には直せません
- pkdx の `value` は、状態そのものを鍵にメモ化し、鞍点があれば線形計画法を省きます。α 側と β 側の枝刈りで返す値は上界か下界なので、表に保存しません。ひんしの後の交代は、ひんしの側が交代だけを選ぶ1ターンとして扱い、そのターンに相手の技が交代先に当たるモデルです

次章では、この章でひとまとめに扱った遷移確率の中身を分解します。命中、ダメージの乱数、急所、同速を、プレイヤーの選択と関係なく確率で結果が決まる偶然手番として書き、運のある局面で勝率を最大にする選択を考えます。
