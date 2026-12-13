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
/// 2×2 の公式: 行列 [[a, b], [c, d]] から (p1, q1, v) を返す。
/// p1 は自分が1行目を選ぶ確率、q1 は相手が1列目を選ぶ確率
fn formula(m : Array[Array[Double]]) -> (Double, Double, Double) {
  let a = m[0][0]
  let b = m[0][1]
  let c = m[1][0]
  let d = m[1][1]
  let den = a - b - c + d
  ((d - c) / den, (d - b) / den, (a * d - b * c) / den)
}

///|
/// 自分の混合戦略 p と相手の混合戦略 q の期待利得 pᵀAq
fn payoff(m : Array[Array[Double]], p : Array[Double], q : Array[Double]) -> Double {
  let mut s = 0.0
  for i in 0..<2 {
    for j in 0..<2 {
      s = s + p[i] * m[i][j] * q[j]
    }
  }
  s
}

///|
fn main {
  // 交代読みの利得行列(例示のための値)。セルは自分の勝率
  let a : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75]]
  let (p1, q1, v) = formula(a)
  println("== 2×2 の公式で求めた均衡 ==")
  println("  自分: じしん \{fmt(p1, 4)} / げきりん \{fmt(1.0 - p1, 4)}")
  println("  相手: 居座る \{fmt(q1, 4)} / 交代 \{fmt(1.0 - q1, 4)}")
  println("  値 v = \{fmt(v, 4)}")
  println(
    "  分数との比較: 7/17 = \{fmt(7.0 / 17.0, 4)}、9/17 = \{fmt(9.0 / 17.0, 4)}、48/85 = \{fmt(48.0 / 85.0, 4)}",
  )
  let p = [p1, 1.0 - p1]
  let q = [q1, 1.0 - q1]
  println("== 相手の均衡戦略に対する、自分の各技の期待勝率 ==")
  println("  じしん   = \{fmt(payoff(a, [1.0, 0.0], q), 4)}")
  println("  げきりん = \{fmt(payoff(a, [0.0, 1.0], q), 4)}")
  println("== 自分の均衡戦略に対する、相手の各行動での自分の期待勝率 ==")
  println("  居座る = \{fmt(payoff(a, p, [1.0, 0.0]), 4)}")
  println("  交代   = \{fmt(payoff(a, p, [0.0, 1.0]), 4)}")
  println("== 相手が均衡戦略のときの、自分の混合戦略ごとの期待勝率 ==")
  for x in [0.0, 0.25, 0.5, 0.75, 1.0] {
    println("  じしんの確率 \{fmt(x, 2)}: \{fmt(payoff(a, [x, 1.0 - x], q), 4)}")
  }
  println("== 自分が純粋戦略のときの、相手の最良応答に対する勝率 ==")
  println(
    "  いつも じしん  : \{fmt(payoff(a, [1.0, 0.0], [0.0, 1.0]), 4)} (相手は交代)",
  )
  println(
    "  いつも げきりん: \{fmt(payoff(a, [0.0, 1.0], [1.0, 0.0]), 4)} (相手は居座る)",
  )
  // 値を変えると: げきりん × 交代 を 0.75 から 0.85 にする
  let c : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.85]]
  let (cp, cq, cv) = formula(c)
  println("== 値を変えると: げきりん × 交代 を 0.85 にした行列 ==")
  println("  自分: じしん \{fmt(cp, 4)} / げきりん \{fmt(1.0 - cp, 4)}")
  println("  相手: 居座る \{fmt(cq, 4)} / 交代 \{fmt(1.0 - cq, 4)}")
  println("  値 v = \{fmt(cv, 4)}")
  // 鞍点がある行列(例示のための値)に公式を当てはめる
  let s : Array[Array[Double]] = [[0.60, 0.80], [0.50, 0.30]]
  let (sp, sq, sv) = formula(s)
  println("== 鞍点がある行列 [[0.60, 0.80], [0.50, 0.30]] に公式を当てはめると ==")
  println("  p1 = \{fmt(sp, 4)}、q1 = \{fmt(sq, 4)}、v = \{fmt(sv, 4)}")
}
