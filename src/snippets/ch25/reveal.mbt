///|
/// 小数点以下 digits 桁に四捨五入した文字列を返す
fn fmt(x : Double, digits : Int) -> String {
  let mut scale = 1.0
  for _ in 0..<digits {
    scale = scale * 10.0
  }
  let neg = x < 0.0
  let n = ((if neg { -x } else { x }) * scale + 0.5).floor().to_int64()
  let s = scale.to_int64()
  let int_part = n / s
  let mut frac = (n % s).to_string()
  while frac.length() < digits {
    frac = "0" + frac
  }
  let body = if digits == 0 {
    int_part.to_string()
  } else {
    int_part.to_string() + "." + frac
  }
  if neg && n != 0L {
    "-" + body
  } else {
    body
  }
}

///|
/// 相手の行動が2つの零和ゲームの値(自分が最大化する)。相手が1列目を選ぶ確率を y とすると、
/// 各行の期待勝率は y の1次関数なので、その最大値が最小になる y は、
/// y = 0、y = 1、2本の直線の交点のどれかにある(5章の図解法を列の側から行う)
fn value_vs_two(rows : Array[Array[Double]]) -> Double {
  let ys = [0.0, 1.0]
  for a in 0..<rows.length() {
    for b in (a + 1)..<rows.length() {
      let sa = rows[a][0] - rows[a][1]
      let sb = rows[b][0] - rows[b][1]
      if (sa - sb).abs() > 1.0e-12 {
        let y = (rows[b][1] - rows[a][1]) / (sa - sb)
        if y >= 0.0 && y <= 1.0 {
          ys.push(y)
        }
      }
    }
  }
  let mut best = 1.0e300
  for y in ys {
    let mut top = -1.0e300
    for r in rows {
      let w = r[0] * y + r[1] * (1.0 - y)
      if w > top {
        top = w
      }
    }
    if top < best {
      best = top
    }
  }
  best
}

///|
/// 相手が型1の確率を r と見ているとき、型を使える自分の1試合の値 V(r)。
/// 自分の純粋戦略は「型1なら行 k1、型2なら行 k2」の4通りで、各列の勝率は r で重みづけた平均
fn value_informed(
  r : Double,
  a1 : Array[Array[Double]],
  a2 : Array[Array[Double]],
) -> Double {
  let rows : Array[Array[Double]] = []
  for k1 in 0..<2 {
    for k2 in 0..<2 {
      rows.push([
        r * a1[k1][0] + (1.0 - r) * a2[k2][0],
        r * a1[k1][1] + (1.0 - r) * a2[k2][1],
      ])
    }
  }
  value_vs_two(rows)
}

///|
/// 型によらず同じ確率で行動を選ぶ(型を隠す)ときの1試合の値 H(r)。
/// 相手から見ると、型で平均した行列のゲームになる
fn value_hidden(
  r : Double,
  a1 : Array[Array[Double]],
  a2 : Array[Array[Double]],
) -> Double {
  let avg = Array::makei(2, fn(i) {
    Array::makei(2, fn(j) { r * a1[i][j] + (1.0 - r) * a2[i][j] })
  })
  value_vs_two(avg)
}

///|
/// 1試合目に型1が1行目を選ぶ確率 x1、型2が x2 のとき、相手が最良応答したときの1試合目の勝率
fn first_game(
  prior : Double,
  x1 : Double,
  x2 : Double,
  a1 : Array[Array[Double]],
  a2 : Array[Array[Double]],
) -> Double {
  let mut worst = 1.0e300
  for j in 0..<2 {
    let w = prior * (x1 * a1[0][j] + (1.0 - x1) * a1[1][j]) +
      (1.0 - prior) * (x2 * a2[0][j] + (1.0 - x2) * a2[1][j])
    if w < worst {
      worst = w
    }
  }
  worst
}

///|
/// 2試合目の勝率の期待値と、1行目を見た後の型1の確率を返す。
/// 相手は1試合目に見た行動からベイズの定理(13章)で型1の確率を更新し、
/// 2試合目は最後の試合なので、自分は型の情報を制限なく使う(値は V(r))
fn second_game(
  prior : Double,
  x1 : Double,
  x2 : Double,
  a1 : Array[Array[Double]],
  a2 : Array[Array[Double]],
) -> (Double, Double) {
  let pt = prior * x1 + (1.0 - prior) * x2
  let mut e = 0.0
  let mut post_t = prior
  if pt > 1.0e-12 {
    post_t = prior * x1 / pt
    e = e + pt * value_informed(post_t, a1, a2)
  }
  if 1.0 - pt > 1.0e-12 {
    let post_b = prior * (1.0 - x1) / (1.0 - pt)
    e = e + (1.0 - pt) * value_informed(post_b, a1, a2)
  }
  (e, post_t)
}

///|
/// 1試合目の戦略を刻み 0.01 の格子で探し、2試合の合計が最大になるものを返す
fn grid_search(
  prior : Double,
  a1 : Array[Array[Double]],
  a2 : Array[Array[Double]],
) -> (Double, Double, Double) {
  let mut best = (-1.0, 0.0, 0.0)
  for i in 0..<101 {
    for k in 0..<101 {
      let x1 = i.to_double() / 100.0
      let x2 = k.to_double() / 100.0
      let (e, _) = second_game(prior, x1, x2, a1, a2)
      let total = first_game(prior, x1, x2, a1, a2) + e
      if total > best.0 + 1.0e-9 {
        best = (total, x1, x2)
      }
    }
  }
  best
}

///|
fn main {
  // 相手から見て物理型である確率(例示のための値)
  let prior = 0.5
  // 行: 物理技 / 特殊技、列: 相手が特殊受けを出す / 物理受けを出す。セルは自分の勝率(例示のための値)
  let a1 : Array[Array[Double]] = [[0.80, 0.40], [0.40, 0.40]]
  let a2 : Array[Array[Double]] = [[0.40, 0.40], [0.40, 0.80]]
  let v_use = value_informed(prior, a1, a2)
  let v_hide = value_hidden(prior, a1, a2)
  let v_known = prior * value_informed(1.0, a1, a2) +
    (1.0 - prior) * value_informed(0.0, a1, a2)
  println("== 1試合だけのときの値 ==")
  println("  型を使い切る(相手は型を知らない): \{fmt(v_use, 4)}")
  println("  型を隠す(型によらず同じ確率で選ぶ): \{fmt(v_hide, 4)}")
  println(
    "  相手が型を知っている: 物理型 \{fmt(value_informed(1.0, a1, a2), 4)}、特殊型 \{fmt(value_informed(0.0, a1, a2), 4)}",
  )
  println("== 1試合目の選び方と2試合の合計勝率 ==")
  println("  物理技の確率(物理型/特殊型)  1試合目  物理技を見た後の物理型の確率  2試合目  合計")
  for k in 0..<6 {
    let d = k.to_double() / 10.0
    let x1 = 0.5 + d
    let x2 = 0.5 - d
    let g1 = first_game(prior, x1, x2, a1, a2)
    let (g2, post) = second_game(prior, x1, x2, a1, a2)
    println(
      "  \{fmt(x1, 2)} / \{fmt(x2, 2)}                  \{fmt(g1, 4)}   \{fmt(post, 4)}                        \{fmt(g2, 4)}   \{fmt(g1 + g2, 4)}",
    )
  }
  let (best, b1, b2) = grid_search(prior, a1, a2)
  println("== 1試合目の戦略の格子探索(刻み 0.01) ==")
  println("  最善: 物理型 \{fmt(b1, 2)}、特殊型 \{fmt(b2, 2)}、合計 \{fmt(best, 4)}")
  println("== 試合数 n を増やす(合計勝率と1試合あたりの平均) ==")
  println("  n  1試合目に使い切る      最後の試合まで隠す")
  for n in 1..<6 {
    let rest = (n - 1).to_double()
    let use_first = v_use + rest * v_known
    let hide = rest * v_hide + v_use
    let nd = n.to_double()
    println(
      "  \{n}  \{fmt(use_first, 4)} (\{fmt(use_first / nd, 4)})     \{fmt(hide, 4)} (\{fmt(hide / nd, 4)})",
    )
  }
  // 値を変えた行列(例示のための値)。型2の行列は型1の行と列を入れ替えたもの
  let c1 : Array[Array[Double]] = [[0.90, 0.20], [0.70, 0.60]]
  let c2 : Array[Array[Double]] = [[0.60, 0.70], [0.20, 0.90]]
  let c_use = value_informed(prior, c1, c2)
  let c_known = prior * value_informed(1.0, c1, c2) +
    (1.0 - prior) * value_informed(0.0, c1, c2)
  // 型を完全に分ける分け方は2通りあるので、1試合目の勝率が高いほうをとる
  let sep_a = first_game(prior, 1.0, 0.0, c1, c2)
  let sep_b = first_game(prior, 0.0, 1.0, c1, c2)
  let sep = if sep_a > sep_b { sep_a } else { sep_b }
  let c_hide = value_hidden(prior, c1, c2)
  let (best2, d1, d2) = grid_search(prior, c1, c2)
  println("== 値を変えた行列での2試合の合計 ==")
  println(
    "  1試合目に型を完全に分ける: 1試合目 \{fmt(sep, 4)}、2試合目 \{fmt(c_known, 4)}、合計 \{fmt(sep + c_known, 4)}",
  )
  println(
    "  1試合目は隠す: 1試合目 \{fmt(c_hide, 4)}、2試合目 \{fmt(c_use, 4)}、合計 \{fmt(c_hide + c_use, 4)}",
  )
  println("  格子探索の最善: 型1 \{fmt(d1, 2)}、型2 \{fmt(d2, 2)}、合計 \{fmt(best2, 4)}")
  let (e2, post2) = second_game(prior, d1, d2, c1, c2)
  println(
    "  そのときの1試合目 \{fmt(first_game(prior, d1, d2, c1, c2), 4)}、1行目を見た後の型1の確率 \{fmt(post2, 4)}、2試合目 \{fmt(e2, 4)}",
  )
}
