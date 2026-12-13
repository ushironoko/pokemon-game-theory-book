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
/// 正の数を 6.30e-05 の形の文字列にする
fn sci(x : Double) -> String {
  if x < 1.0e-300 {
    return "0"
  }
  let mut e = (@math.ln(x) / @math.ln(10.0)).floor().to_int()
  let mut m = x / @math.pow(10.0, e.to_double())
  if (m * 100.0 + 0.5).floor() >= 1000.0 {
    m = m / 10.0
    e = e + 1
  }
  let es = if e < 0 { "-" } else { "+" }
  let ea = if e < 0 { -e } else { e }
  let ed = if ea < 10 { "0" + ea.to_string() } else { ea.to_string() }
  "\{fmt(m, 2)}e\{es}\{ed}"
}

///|
/// 文字列を幅 w に右寄せする
fn pad(s : String, w : Int) -> String {
  let mut t = s
  while t.length() < w {
    t = " " + t
  }
  t
}

///|
/// (Aq)_1 - (Aq)_2: 自分の x による偏微分
fn grad_x(a : Array[Array[Double]], y : Double) -> Double {
  (a[0][0] - a[1][0]) * y + (a[0][1] - a[1][1]) * (1.0 - y)
}

///|
/// (pᵀA)_1 - (pᵀA)_2: 相手の y による偏微分
fn grad_y(a : Array[Array[Double]], x : Double) -> Double {
  (a[0][0] - a[0][1]) * x + (a[1][0] - a[1][1]) * (1.0 - x)
}

///|
fn clip01(v : Double) -> Double {
  if v < 0.0 {
    0.0
  } else if v > 1.0 {
    1.0
  } else {
    v
  }
}

///|
/// ロジスティック関数 ℓ(z) = 1 / (1 + e^(-z))
fn sigmoid(z : Double) -> Double {
  1.0 / (1.0 + @math.exp(-z))
}

///|
fn dist(x : Double, y : Double, xs : Double, ys : Double) -> Double {
  ((x - xs) * (x - xs) + (y - ys) * (y - ys)).sqrt()
}

///|
/// ロジット均衡 x = ℓ(((Aq)_1 - (Aq)_2)/τ)、y = ℓ(-((pᵀA)_1 - (pᵀA)_2)/τ) を二分法で解く
fn qre(a : Array[Array[Double]], tau : Double) -> (Double, Double) {
  let mut lo = 0.0
  let mut hi = 1.0
  for _ in 0..<200 {
    let m = (lo + hi) / 2.0
    let y = sigmoid(-grad_y(a, m) / tau)
    if m > sigmoid(grad_x(a, y) / tau) {
      hi = m
    } else {
      lo = m
    }
  }
  let x = (lo + hi) / 2.0
  (x, sigmoid(-grad_y(a, x) / tau))
}

///|
/// 勾配法を steps 回行い、checks の反復での均衡との距離を返す。optimistic なら楽観的勾配法
fn run_gradient(
  a : Array[Array[Double]],
  eta : Double,
  optimistic : Bool,
  checks : Array[Int],
  xs : Double,
  ys : Double,
) -> Array[Double] {
  let out = []
  let mut x = 0.5
  let mut y = 0.5
  let mut prev_gx = grad_x(a, y)
  let mut prev_gy = grad_y(a, x)
  let last = checks[checks.length() - 1]
  for t in 0..<(last + 1) {
    if checks.contains(t) {
      out.push(dist(x, y, xs, ys))
    }
    let gx = grad_x(a, y)
    let gy = grad_y(a, x)
    if optimistic {
      // 今の勾配に、前回からの変化分をもう1回足した値で動く
      x = clip01(x + eta * (2.0 * gx - prev_gx))
      y = clip01(y - eta * (2.0 * gy - prev_gy))
    } else {
      x = clip01(x + eta * gx)
      y = clip01(y - eta * gy)
    }
    prev_gx = gx
    prev_gy = gy
  }
  out
}

///|
/// 楽観的勾配法を最初の確率 (0.5, 0.5) から実行し、反復 from〜to の点を返す
fn optimistic_points(
  a : Array[Array[Double]],
  eta : Double,
  from : Int,
  to : Int,
) -> Array[(Double, Double)] {
  let out = []
  let mut x = 0.5
  let mut y = 0.5
  let mut prev_gx = grad_x(a, y)
  let mut prev_gy = grad_y(a, x)
  for t in 0..<(to + 1) {
    if t >= from {
      out.push((x, y))
    }
    let gx = grad_x(a, y)
    let gy = grad_y(a, x)
    x = clip01(x + eta * (2.0 * gx - prev_gx))
    y = clip01(y - eta * (2.0 * gy - prev_gy))
    prev_gx = gx
    prev_gy = gy
  }
  out
}

///|
/// エントロピー正則化つきの方策勾配(ソフトマックス、正確な勾配)の1ステップ
fn entropy_pg_step(
  theta : Array[Double],
  rewards : Array[Double],
  tau : Double,
  eta : Double,
) -> Unit {
  let n = theta.length()
  let mut mx = theta[0]
  for v in theta {
    if v > mx {
      mx = v
    }
  }
  let e = theta.map(fn(v) { @math.exp(v - mx) })
  let s = e.fold(init=0.0, fn(acc, v) { acc + v })
  let pi = e.map(fn(v) { v / s })
  let mut j = 0.0
  let mut h = 0.0
  for k in 0..<n {
    j = j + pi[k] * rewards[k]
    h = h - pi[k] * @math.ln(pi[k])
  }
  for k in 0..<n {
    // ∂(J + τH)/∂θ_k = π_k ((R_k - J) - τ (ln π_k + H))
    theta[k] = theta[k] +
      eta * pi[k] * (rewards[k] - j - tau * (@math.ln(pi[k]) + h))
  }
}

///|
/// MMD の1ステップ: log π' = (log π + τη log ρ + η R) / (1 + τη) を正規化する
fn mmd_step(
  logp : Array[Double],
  rho : Array[Double],
  rewards : Array[Double],
  tau : Double,
  eta : Double,
) -> Unit {
  let n = logp.length()
  for k in 0..<n {
    logp[k] = (logp[k] + tau * eta * @math.ln(rho[k]) + eta * rewards[k]) /
      (1.0 + tau * eta)
  }
  let mut mx = logp[0]
  for v in logp {
    if v > mx {
      mx = v
    }
  }
  let mut s = 0.0
  for k in 0..<n {
    s = s + @math.exp(logp[k] - mx)
  }
  let lz = mx + @math.ln(s)
  for k in 0..<n {
    logp[k] = logp[k] - lz
  }
}

///|
fn main {
  // 交代読みの利得行列(自分の勝率、例示のための値)
  let a = [[0.80, 0.30], [0.40, 0.75]]
  let den = a[0][0] - a[0][1] - a[1][0] + a[1][1]
  let xs = (a[1][1] - a[1][0]) / den
  let ys = (a[1][1] - a[0][1]) / den
  let checks = [0, 100, 500, 1000, 2000, 5000]
  println("== 均衡との距離: 同時勾配法と楽観的勾配法 (最初は 0.5, 0.5) ==")
  println("            方法    反復0     100      500     1000     2000     5000")
  let runs = [
    ("同時勾配法 η=0.1", 0.1, false),
    ("楽観的     η=0.1", 0.1, true),
    ("楽観的     η=0.5", 0.5, true),
    ("楽観的     η=1.0", 1.0, true),
  ]
  for run in runs {
    let (name, eta, opt) = run
    let d = run_gradient(a, eta, opt, checks, xs, ys)
    println("\{name}  " + d.map(fn(v) { pad(sci(v), 8) }).join(" "))
  }
  println("楽観的 η=1.0 の反復100〜104の点 (じしん, 居座る):")
  let corners = optimistic_points(a, 1.0, 100, 104)
  println("  " + corners.map(fn(pt) { "(\{fmt(pt.0, 1)}, \{fmt(pt.1, 1)})" }).join(" → "))
  println("1回あたりの距離の倍率 (射影が働かない範囲の理論値。楽観的勾配法は長い反復での値)")
  for eta in [0.1, 0.5, 1.0] {
    let h = eta * den
    let g = (1.0 + h * h).sqrt()
    // 楽観的勾配法の漸化式の特性方程式の2つの解のうち、絶対値の大きい方
    let o = if 4.0 * h * h < 1.0 {
      ((1.0 + (1.0 - 4.0 * h * h).sqrt()) / 2.0).sqrt()
    } else {
      let k = h + (4.0 * h * h - 1.0).sqrt() / 2.0
      (0.25 + k * k).sqrt()
    }
    println(
      "  η=\{fmt(eta, 1)}: 同時勾配法 \{fmt(g, 5)}、楽観的勾配法 \{fmt(o, 5)}",
    )
  }
  println("")
  println("== エントロピー正則化つきの方策勾配法 (学習率 1.0、最初は半々) ==")
  println("     τ  ロジット均衡(じしん, 居座る)    反復  均衡(ロジット)との距離  ナッシュ均衡との距離")
  for tau in [0.1, 0.05, 0.02] {
    let (qx, qy) = qre(a, tau)
    let th = [0.0, 0.0]
    let ph = [0.0, 0.0]
    for t in 1..<5001 {
      let x = sigmoid(th[0] - th[1])
      let y = sigmoid(ph[0] - ph[1])
      let r_me = [a[0][0] * y + a[0][1] * (1.0 - y), a[1][0] * y + a[1][1] * (1.0 - y)]
      // 相手の報酬は 1 - (自分の勝率)
      let r_op = [
        1.0 - (x * a[0][0] + (1.0 - x) * a[1][0]),
        1.0 - (x * a[0][1] + (1.0 - x) * a[1][1]),
      ]
      entropy_pg_step(th, r_me, tau, 1.0)
      entropy_pg_step(ph, r_op, tau, 1.0)
      if t == 100 || t == 1000 || t == 5000 {
        let x2 = sigmoid(th[0] - th[1])
        let y2 = sigmoid(ph[0] - ph[1])
        println(
          "\{pad(fmt(tau, 2), 6)}  (\{fmt(qx, 4)}, \{fmt(qy, 4)})              \{pad(t.to_string(), 6)}  \{pad(sci(dist(x2, y2, qx, qy)), 22)}  \{pad(fmt(dist(x2, y2, xs, ys), 4), 20)}",
        )
      }
    }
  }
  println("")
  println("== MMD (基準は一様、学習率 0.5) と τ = 0 の場合 ==")
  println("      τ    反復  じしん  居座る  ロジット均衡(τ=0.1)との距離  ナッシュ均衡との距離")
  let (qx, qy) = qre(a, 0.1)
  let rho = [0.5, 0.5]
  for tau in [0.1, 0.0] {
    let lp = [@math.ln(0.5), @math.ln(0.5)]
    let lq = [@math.ln(0.5), @math.ln(0.5)]
    for t in 1..<1001 {
      let x = @math.exp(lp[0])
      let y = @math.exp(lq[0])
      let r_me = [a[0][0] * y + a[0][1] * (1.0 - y), a[1][0] * y + a[1][1] * (1.0 - y)]
      let r_op = [
        1.0 - (x * a[0][0] + (1.0 - x) * a[1][0]),
        1.0 - (x * a[0][1] + (1.0 - x) * a[1][1]),
      ]
      mmd_step(lp, rho, r_me, tau, 0.5)
      mmd_step(lq, rho, r_op, tau, 0.5)
      if t == 10 || t == 100 || t == 1000 {
        let x2 = @math.exp(lp[0])
        let y2 = @math.exp(lq[0])
        println(
          "\{pad(fmt(tau, 1), 7)}  \{pad(t.to_string(), 6)}  \{fmt(x2, 4)}  \{fmt(y2, 4)}  \{pad(sci(dist(x2, y2, qx, qy)), 27)}  \{pad(fmt(dist(x2, y2, xs, ys), 4), 20)}",
        )
      }
    }
  }
}
