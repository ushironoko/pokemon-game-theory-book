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
/// 自分の混合戦略 p の保証水準: 相手の純粋戦略についての期待勝率の最小値 min_j (pᵀA)_j
fn guarantee(a : Array[Array[Double]], p : Array[Double]) -> Double {
  let mut low = 2.0
  for j in 0..<a[0].length() {
    let mut s = 0.0
    for i in 0..<a.length() {
      s = s + p[i] * a[i][j]
    }
    if s < low {
      low = s
    }
  }
  low
}

///|
/// 相手の混合戦略 q に対して自分が得られる期待勝率の最大値 max_i (Aq)_i
fn ceiling(a : Array[Array[Double]], q : Array[Double]) -> Double {
  let mut high = -1.0
  for i in 0..<a.length() {
    let mut s = 0.0
    for j in 0..<q.length() {
      s = s + a[i][j] * q[j]
    }
    if s > high {
      high = s
    }
  }
  high
}

///|
fn main {
  // 行: じしん, げきりん, つるぎのまい / 列: 居座る, カイリューに交代
  let a : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75], [0.55, 0.50]]
  let names = ["じしん:       ", "げきりん:     ", "つるぎのまい: "]
  println("== 利得行列(セルは自分の勝率、例示のための値) ==")
  println("列1: 居座る(サーフゴー) / 列2: カイリューに交代")
  for i in 0..<3 {
    println(names[i] + a[i].map(fn(v) { fmt(v, 2) }).join("  "))
  }
  println("")
  // p = (i1, i2, i3) / 100 で、i1 + i2 + i3 = 100 の点をすべて調べる
  let steps = 100
  println(
    "== 自分の格子探索: p を 0.01 刻みで動かし、保証水準 min_j (pᵀA)_j の最大を探す ==",
  )
  let mut count = 0
  let mut best = -1.0
  let mut best_p = [0.0, 0.0, 0.0]
  for i1 in 0..=steps {
    for i2 in 0..=(steps - i1) {
      let i3 = steps - i1 - i2
      let p = [i1, i2, i3].map(fn(k) { k.to_double() / steps.to_double() })
      let g = guarantee(a, p)
      count = count + 1
      if g > best {
        best = g
        best_p = p
      }
    }
  }
  println("調べた p の数: \{count}")
  println(
    "保証水準の最大: \{fmt(best, 4)} (p = " +
    best_p.map(fn(v) { fmt(v, 2) }).join(", ") +
    ")",
  )
  println("")
  println("== つるぎのまい の確率 p3 を固定したときの保証水準の最大 ==")
  for t in 0..=10 {
    let i3 = t * 10
    let mut row_best = -1.0
    let mut row_p1 = 0.0
    for i1 in 0..=(steps - i3) {
      let i2 = steps - i3 - i1
      let p = [i1, i2, i3].map(fn(k) { k.to_double() / steps.to_double() })
      let g = guarantee(a, p)
      if g > row_best {
        row_best = g
        row_p1 = p[0]
      }
    }
    let p3 = i3.to_double() / steps.to_double()
    println(
      "p3 = \{fmt(p3, 1)}: \{fmt(row_best, 4)} (p1 = \{fmt(row_p1, 2)}, p2 = \{fmt(1.0 - p3 - row_p1, 2)})",
    )
  }
  println("")
  println(
    "== 相手の格子探索: q を 0.01 刻みで動かし、max_i (Aq)_i の最小を探す ==",
  )
  let mut count_q = 0
  let mut low = 2.0
  let mut low_q1 = 0.0
  for k in 0..=steps {
    let q1 = k.to_double() / steps.to_double()
    let c = ceiling(a, [q1, 1.0 - q1])
    count_q = count_q + 1
    if c < low {
      low = c
      low_q1 = q1
    }
  }
  println("調べた q の数: \{count_q}")
  println(
    "max_i (Aq)_i の最小: \{fmt(low, 4)} (q = \{fmt(low_q1, 2)}, \{fmt(1.0 - low_q1, 2)})",
  )
  println("")
  println("== 2つの格子探索が挟む範囲 ==")
  println("\{fmt(best, 4)} ≤ v ≤ \{fmt(low, 4)} (幅 \{fmt(low - best, 4)})")
}
