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
/// 混合戦略 p の列ごとの期待勝率 (pᵀA)_j
fn col_values(a : Array[Array[Double]], p : Array[Double]) -> Array[Double] {
  Array::makei(a[0].length(), fn(j) {
    let mut s = 0.0
    for i in 0..<a.length() {
      s = s + p[i] * a[i][j]
    }
    s
  })
}

///|
/// 相手の混合戦略 q に対する期待勝率 pᵀAq
fn payoff(a : Array[Array[Double]], p : Array[Double], q : Array[Double]) -> Double {
  let c = col_values(a, p)
  let mut s = 0.0
  for j in 0..<q.length() {
    s = s + c[j] * q[j]
  }
  s
}

///|
/// 最悪の勝率: 相手が最良応答したときの勝率 min_j (pᵀA)_j
fn worst(a : Array[Array[Double]], p : Array[Double]) -> Double {
  col_values(a, p).fold(init=1.0e300, fn(m, x) { if x < m { x } else { m } })
}

///|
/// 相手モデル q への最良応答(純粋戦略の番号)
fn best_response(a : Array[Array[Double]], q : Array[Double]) -> Int {
  let mut best = 0
  let mut best_val = -1.0e300
  for i in 0..<a.length() {
    let val = payoff(a, Array::makei(a.length(), fn(k) { if k == i { 1.0 } else { 0.0 } }), q)
    if val > best_val {
      best = i
      best_val = val
    }
  }
  best
}

///|
/// 均衡 p* と最良応答を割合 alpha で混ぜた戦略
fn mix(p_star : Array[Double], br : Int, alpha : Double) -> Array[Double] {
  Array::makei(p_star.length(), fn(i) {
    (1.0 - alpha) * p_star[i] + (if i == br { alpha } else { 0.0 })
  })
}

///|
fn main {
  // 交代読みの2×2(例示のための値)。行: じしん, げきりん。列: 居座る, 交代
  let a = [[0.80, 0.30], [0.40, 0.75]]
  // 2×2 の解の公式で均衡を求める
  let d = a[0][0] - a[0][1] - a[1][0] + a[1][1]
  let p1 = (a[1][1] - a[1][0]) / d
  let q1 = (a[1][1] - a[0][1]) / d
  let v = (a[0][0] * a[1][1] - a[0][1] * a[1][0]) / d
  let p_star = [p1, 1.0 - p1]
  let q_star = [q1, 1.0 - q1]
  println("== 均衡 ==")
  println("自分 p* = (" + fmt(p1, 4) + ", " + fmt(1.0 - p1, 4) + ")  相手 q* = (" + fmt(q1, 4) + ", " + fmt(1.0 - q1, 4) + ")  値 v = " + fmt(v, 4))
  // 相手モデル: 居座る 0.7、交代 0.3(例示のための値)
  let q_hat = [0.70, 0.30]
  let br = best_response(a, q_hat)
  let moves = ["じしん", "げきりん"]
  println("相手モデル (居座る 0.70, 交代 0.30) への最良応答: " + moves[br])
  println("")
  println("== 均衡と最良応答を割合 α で混ぜた戦略 ==")
  println("  α    じしん   モデルどおり  最悪の勝率  均衡の相手  交代の多い相手")
  let q_other = [0.30, 0.70]
  for k in 0..=10 {
    let alpha = k.to_double() / 10.0
    let p = mix(p_star, br, alpha)
    println(
      fmt(alpha, 1).pad_start(5, ' ') +
      "  " +
      fmt(p[0], 4) +
      "   " +
      fmt(payoff(a, p, q_hat), 4) +
      "        " +
      fmt(worst(a, p), 4) +
      "      " +
      fmt(payoff(a, p, q_star), 4) +
      "      " +
      fmt(payoff(a, p, q_other), 4),
    )
  }
  println("")
  println("== 相手モデルの偏りごとの得と損(最良応答そのものを使う場合) ==")
  println("居座る確率  最良応答  得(モデルどおり - v)  損(v - 最悪)  損 / 得")
  for stay in [0.30, 0.45, 0.50, 0.55, 0.60, 0.70, 0.90] {
    let qh = [stay, 1.0 - stay]
    let b = best_response(a, qh)
    let pb = mix(p_star, b, 1.0)
    let gain = payoff(a, pb, qh) - v
    let loss = v - worst(a, pb)
    println(
      "   " +
      fmt(stay, 2) +
      "      " +
      moves[b] +
      (if b == 0 { "    " } else { "  " }) +
      "     " +
      fmt(gain, 4) +
      "             " +
      fmt(loss, 4) +
      "      " +
      fmt(loss / gain, 2),
    )
  }
  println("")
  println("== モデルが当たる確率 ρ で、外れると相手が最良応答する場合の期待勝率 ==")
  println("  α    ρ=0.5   ρ=0.7   ρ=0.8   ρ=0.9")
  for k in 0..=4 {
    let alpha = k.to_double() / 4.0
    let p = mix(p_star, br, alpha)
    let mut line = fmt(alpha, 2).pad_start(5, ' ') + " "
    for rho in [0.5, 0.7, 0.8, 0.9] {
      line = line + "  " + fmt(rho * payoff(a, p, q_hat) + (1.0 - rho) * worst(a, p), 4)
    }
    println(line)
  }
  let pb = mix(p_star, br, 1.0)
  let gain = payoff(a, pb, q_hat) - v
  let loss = v - worst(a, pb)
  println("α = 1 の期待勝率が v と等しくなる ρ: 損 / (得 + 損) = " + fmt(loss / (gain + loss), 4))
}
