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
fn grad_x(a : Array[Array[Double]], y : Double) -> Double {
  (a[0][0] - a[1][0]) * y + (a[0][1] - a[1][1]) * (1.0 - y)
}

///|
fn grad_y(a : Array[Array[Double]], x : Double) -> Double {
  (a[0][0] - a[0][1]) * x + (a[1][0] - a[1][1]) * (1.0 - x)
}

///|
/// ロジスティック関数 ℓ(z) = 1 / (1 + e^(-z))
fn sigmoid(z : Double) -> Double {
  1.0 / (1.0 + @math.exp(-z))
}

///|
fn logit(p : Double) -> Double {
  @math.ln(p / (1.0 - p))
}

///|
fn expl(a : Array[Array[Double]], x : Double, y : Double) -> Double {
  let r1 = a[0][0] * y + a[0][1] * (1.0 - y)
  let r2 = a[1][0] * y + a[1][1] * (1.0 - y)
  let c1 = x * a[0][0] + (1.0 - x) * a[1][0]
  let c2 = x * a[0][1] + (1.0 - x) * a[1][1]
  let best_row = if r1 > r2 { r1 } else { r2 }
  let best_col = if c1 < c2 { c1 } else { c2 }
  best_row - best_col
}

///|
/// 基準の方策 (rx, ry) への KL 正則化つきのゲームの均衡を二分法で解く。
/// x = ℓ(logit(rx) + ((Aq)_1 - (Aq)_2)/τ)、y = ℓ(logit(ry) - ((pᵀA)_1 - (pᵀA)_2)/τ)。
/// 基準が一様 (0.5, 0.5) ならロジット均衡になる
fn regularized_eq(
  a : Array[Array[Double]],
  tau : Double,
  rx : Double,
  ry : Double,
) -> (Double, Double) {
  let zr = logit(rx)
  let wr = logit(ry)
  let mut lo = 0.0
  let mut hi = 1.0
  for _ in 0..<200 {
    let m = (lo + hi) / 2.0
    let y = sigmoid(wr - grad_y(a, m) / tau)
    if m > sigmoid(zr + grad_x(a, y) / tau) {
      hi = m
    } else {
      lo = m
    }
  }
  let x = (lo + hi) / 2.0
  (x, sigmoid(wr - grad_y(a, x) / tau))
}

///|
fn main {
  // 交代読みの利得行列(自分の勝率、例示のための値)
  let a = [[0.80, 0.30], [0.40, 0.75]]
  let den = a[0][0] - a[0][1] - a[1][0] + a[1][1]
  let xs = (a[1][1] - a[1][0]) / den
  let ys = (a[1][1] - a[0][1]) / den
  let v = (a[0][0] * a[1][1] - a[0][1] * a[1][0]) / den
  println("ナッシュ均衡: じしん \{fmt(xs, 4)}, 居座る \{fmt(ys, 4)}, 値 \{fmt(v, 4)}")
  println("")
  println("== 正則化の強さ τ とロジット均衡 ==")
  println("      τ  じしん  居座る  期待勝率  L1距離(自分+相手)  搾取可能性")
  for tau in [1.0, 0.5, 0.2, 0.1, 0.05, 0.02, 0.01, 0.005, 0.001] {
    let (x, y) = regularized_eq(a, tau, 0.5, 0.5)
    let f = a[0][0] * x * y + a[0][1] * x * (1.0 - y) + a[1][0] * (1.0 - x) * y +
      a[1][1] * (1.0 - x) * (1.0 - y)
    let l1 = 2.0 * (x - xs).abs() + 2.0 * (y - ys).abs()
    println(
      "\{pad(fmt(tau, 3), 7)}  \{fmt(x, 4)}  \{fmt(y, 4)}  \{pad(fmt(f, 4), 8)}  \{pad(fmt(l1, 4), 17)}  \{pad(fmt(expl(a, x, y), 4), 10)}",
    )
  }
  println("")
  println("== 基準の方策を正則化つきの均衡で置き換えていく ==")
  for tau in [0.1, 0.5] {
    println("τ = \{fmt(tau, 1)}")
    println("  回数  じしん  居座る  搾取可能性  L1距離(自分+相手)")
    let mut rx = 0.5
    let mut ry = 0.5
    for k in 1..<41 {
      let (x, y) = regularized_eq(a, tau, rx, ry)
      rx = x
      ry = y
      if k == 1 || k == 2 || k == 5 || k == 10 || k == 20 || k == 40 {
        let l1 = 2.0 * (x - xs).abs() + 2.0 * (y - ys).abs()
        println(
          "\{pad(k.to_string(), 6)}  \{fmt(x, 4)}  \{fmt(y, 4)}  \{pad(sci(expl(a, x, y)), 10)}  \{pad(sci(l1), 17)}",
        )
      }
    }
  }
}
