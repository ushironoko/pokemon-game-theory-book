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
/// 文字列を幅 w に右寄せする
fn pad(s : String, w : Int) -> String {
  let mut t = s
  while t.length() < w {
    t = " " + t
  }
  t
}

///|
/// 期待勝率 f(x, y) の x による偏微分: (Aq)_1 - (Aq)_2
fn grad_x(a : Array[Array[Double]], y : Double) -> Double {
  (a[0][0] - a[1][0]) * y + (a[0][1] - a[1][1]) * (1.0 - y)
}

///|
/// 期待勝率 f(x, y) の y による偏微分: (pᵀA)_1 - (pᵀA)_2
fn grad_y(a : Array[Array[Double]], x : Double) -> Double {
  (a[0][0] - a[0][1]) * x + (a[1][0] - a[1][1]) * (1.0 - x)
}

///|
/// 確率を [0, 1] に戻す(射影)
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
/// 2×2 の搾取可能性: max_i (Aq)_i - min_j (pᵀA)_j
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
fn dist(x : Double, y : Double, xs : Double, ys : Double) -> Double {
  ((x - xs) * (x - xs) + (y - ys) * (y - ys)).sqrt()
}

///|
fn main {
  // 交代読みの利得行列(自分の勝率、例示のための値)
  // 行: じしん, げきりん / 列: 居座る, 交代
  let a = [[0.80, 0.30], [0.40, 0.75]]
  // 2×2 の公式(4章)による均衡
  let den = a[0][0] - a[0][1] - a[1][0] + a[1][1]
  let xs = (a[1][1] - a[1][0]) / den
  let ys = (a[1][1] - a[0][1]) / den
  println("均衡: じしん \{fmt(xs, 4)}, 居座る \{fmt(ys, 4)}, c = \{fmt(den, 2)}")
  let eta = 0.1
  println("")
  println("== 同時勾配法の軌跡 (学習率 0.1、最初は じしん 0.5、居座る 0.5) ==")
  println("  反復  じしん  居座る  均衡との距離  理論の距離  搾取可能性")
  let mut x = 0.5
  let mut y = 0.5
  let r0 = dist(x, y, xs, ys)
  let growth = (1.0 + eta * eta * den * den).sqrt()
  let mut first_clip = -1
  let mut clip_note = ""
  for t in 0..<501 {
    if t % 50 == 0 {
      let theory = r0 * @math.pow(growth, t.to_double())
      println(
        "\{pad(t.to_string(), 6)}  \{fmt(x, 4)}  \{fmt(y, 4)}  \{pad(fmt(dist(x, y, xs, ys), 4), 12)}  \{pad(fmt(theory, 4), 10)}  \{pad(fmt(expl(a, x, y), 4), 10)}",
      )
    }
    let gx = grad_x(a, y)
    let gy = grad_y(a, x)
    // 自分は f を大きく、相手は f を小さくする方向へ同時に動く
    let nx = x + eta * gx
    let ny = y - eta * gy
    if first_clip < 0 && (nx != clip01(nx) || ny != clip01(ny)) {
      first_clip = t + 1
      clip_note = if nx < 0.0 {
        "じしんの確率が0を下回った"
      } else if nx > 1.0 {
        "じしんの確率が1を上回った"
      } else if ny < 0.0 {
        "居座るの確率が0を下回った"
      } else {
        "居座るの確率が1を上回った"
      }
    }
    x = clip01(nx)
    y = clip01(ny)
  }
  println("射影が初めて働いた反復: \{first_clip}(\{clip_note})")
  println("")
  println("== 長く続けたときの最終反復と平均戦略 (学習率 0.1) ==")
  println("   反復  最終反復の搾取可能性  平均戦略の搾取可能性  平均戦略の距離")
  x = 0.5
  y = 0.5
  let mut sx = 0.0
  let mut sy = 0.0
  let checks = [1000, 5000, 20000, 100000]
  for t in 1..<100001 {
    sx = sx + x
    sy = sy + y
    let gx = grad_x(a, y)
    let gy = grad_y(a, x)
    x = clip01(x + eta * gx)
    y = clip01(y - eta * gy)
    if checks.contains(t) {
      let ax = sx / t.to_double()
      let ay = sy / t.to_double()
      println(
        "\{pad(t.to_string(), 7)}  \{pad(fmt(expl(a, x, y), 4), 20)}  \{pad(fmt(expl(a, ax, ay), 4), 20)}  \{pad(fmt(dist(ax, ay, xs, ys), 4), 14)}",
      )
    }
  }
  println("")
  println("== 学習率を 0.5/√t で小さくしたとき ==")
  println("   反復  最終反復の搾取可能性  平均戦略の搾取可能性  平均戦略の距離")
  x = 0.5
  y = 0.5
  sx = 0.0
  sy = 0.0
  for t in 1..<100001 {
    sx = sx + x
    sy = sy + y
    let lr = 0.5 / t.to_double().sqrt()
    let gx = grad_x(a, y)
    let gy = grad_y(a, x)
    x = clip01(x + lr * gx)
    y = clip01(y - lr * gy)
    if checks.contains(t) {
      let ax = sx / t.to_double()
      let ay = sy / t.to_double()
      println(
        "\{pad(t.to_string(), 7)}  \{pad(fmt(expl(a, x, y), 4), 20)}  \{pad(fmt(expl(a, ax, ay), 4), 20)}  \{pad(fmt(dist(ax, ay, xs, ys), 4), 14)}",
      )
    }
  }
}
