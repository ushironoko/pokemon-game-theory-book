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
/// 構築の「強さ」(power)と2次元の相性ベクトル (x, y)
struct Build {
  label : String
  power : Double
  x : Double
  y : Double
}

///|
/// 2次元の外積 v_i × v_j = x_i y_j - y_i x_j
fn cross(a : Build, b : Build) -> Double {
  a.x * b.y - a.y * b.x
}

///|
/// pkdx の from_characters と同じ式: u_ij = (p_i - p_j) + v_i × v_j
fn payoff(bs : Array[Build]) -> Array[Array[Double]] {
  Array::makei(bs.length(), fn(i) {
    Array::makei(bs.length(), fn(j) { bs[i].power - bs[j].power + cross(bs[i], bs[j]) })
  })
}

///|
/// 原点を (ax, ay) に移す座標の取り替え: p' = p + v × a, v' = v - a
fn convert(b : Build, ax : Double, ay : Double) -> Build {
  {
    label: b.label,
    power: b.power + (b.x * ay - b.y * ax),
    x: b.x - ax,
    y: b.y - ay,
  }
}

///|
/// 全員の強さをそろえる原点 a を求める(n ≥ 3 の場合。正規方程式を解き、厳密に解けたかを確かめる)
fn equal_power_origin(bs : Array[Build]) -> (Double, Double)? {
  let n = bs.length()
  let mut m00 = 0.0
  let mut m01 = 0.0
  let mut m11 = 0.0
  let mut rx = 0.0
  let mut ry = 0.0
  for i in 1..<n {
    let c_ax = -(bs[i].y - bs[0].y)
    let c_ay = bs[i].x - bs[0].x
    let d = bs[0].power - bs[i].power
    m00 = m00 + c_ax * c_ax
    m01 = m01 + c_ax * c_ay
    m11 = m11 + c_ay * c_ay
    rx = rx + c_ax * d
    ry = ry + c_ay * d
  }
  let det = m00 * m11 - m01 * m01
  if det.abs() < 1.0e-12 {
    return None
  }
  let ax = (m11 * rx - m01 * ry) / det
  let ay = (m00 * ry - m01 * rx) / det
  for i in 1..<n {
    let c_ax = -(bs[i].y - bs[0].y)
    let c_ay = bs[i].x - bs[0].x
    let d = bs[0].power - bs[i].power
    if (c_ax * ax + c_ay * ay - d).abs() > 1.0e-6 {
      return None
    }
  }
  Some((ax, ay))
}

///|
fn row_means(u : Array[Array[Double]]) -> Array[Double] {
  u.map(fn(row) { row.fold(init=0.0, fn(s, x) { s + x }) / row.length().to_double() })
}

///|
fn print_matrix(bs : Array[Build], u : Array[Array[Double]]) -> Unit {
  println("    " + bs.map(fn(b) { "  \{b.label}   " }).join(""))
  for i in 0..<u.length() {
    println(
      "\{bs[i].label}  " +
      u[i].map(fn(x) { (if x < 0.0 { "" } else { " " }) + fmt(x, 3) + " " }).join(""),
    )
  }
}

///|
fn max_abs_diff(u : Array[Array[Double]], w : Array[Array[Double]]) -> Double {
  let mut m = 0.0
  for i in 0..<u.length() {
    for j in 0..<u.length() {
      let d = (u[i][j] - w[i][j]).abs()
      if d > m {
        m = d
      }
    }
  }
  m
}

///|
fn main {
  let bs : Array[Build] = [
    { label: "A", power: 0.0, x: 0.8, y: 0.0 },
    { label: "B", power: 0.0, x: -0.4, y: 0.5 },
    { label: "C", power: 0.0, x: -0.4, y: -0.5 },
    { label: "D", power: 0.1, x: 0.2, y: -0.2 },
  ]
  let n = bs.length()
  let u = payoff(bs)
  println("== 強さ + 相性のモデルで作った利得 u(±1 の尺度) ==")
  print_matrix(bs, u)
  println("== 勝率 w = (1 + u) / 2 ==")
  print_matrix(bs, u.map(fn(row) { row.map(fn(x) { (1.0 + x) / 2.0 }) }))
  println("")
  println("== 推移成分(行の平均 f の差)と巡回成分(残り) ==")
  let f = row_means(u)
  println("f: " + Array::makei(n, fn(i) { "\{bs[i].label} \{fmt(f[i], 4)}" }).join(", "))
  let cyc = Array::makei(n, fn(i) { Array::makei(n, fn(j) { u[i][j] - (f[i] - f[j]) }) })
  println("巡回成分:")
  print_matrix(bs, cyc)
  println(
    "巡回成分の行の和: " +
    row_means(cyc).map(fn(x) { fmt(x * n.to_double(), 4) }).join(", "),
  )
  println("")
  println("== 相性ベクトルの重心を原点にする ==")
  let gx = bs.fold(init=0.0, fn(s, b) { s + b.x }) / n.to_double()
  let gy = bs.fold(init=0.0, fn(s, b) { s + b.y }) / n.to_double()
  println("重心: (\{fmt(gx, 3)}, \{fmt(gy, 3)})")
  let centered = bs.map(fn(b) { convert(b, gx, gy) })
  let mean_p = centered.fold(init=0.0, fn(s, b) { s + b.power }) / n.to_double()
  println(
    "取り替え後の強さ(平均を引いた値): " +
    centered.map(fn(b) { "\{b.label} \{fmt(b.power - mean_p, 4)}" }).join(", "),
  )
  let disc = Array::makei(n, fn(i) { Array::makei(n, fn(j) { cross(centered[i], centered[j]) }) })
  println("巡回成分と、取り替え後のベクトルの外積の差の最大: \{fmt(max_abs_diff(cyc, disc), 6)}")
  println("取り替えの前後の利得の差の最大: \{fmt(max_abs_diff(u, payoff(centered)), 6)}")
  println("")
  println("== 全員の強さをそろえる原点(equal_power_transform と同じ連立方程式) ==")
  match equal_power_origin(bs) {
    Some((ax, ay)) => println("A, B, C, D: a = (\{fmt(ax, 4)}, \{fmt(ay, 4)})")
    None => println("A, B, C, D: 解なし(3本の式を同時に満たす原点がない)")
  }
  let abd = [bs[0], bs[1], bs[3]]
  match equal_power_origin(abd) {
    Some((ax, ay)) => {
      println("A, B, D: a = (\{fmt(ax, 4)}, \{fmt(ay, 4)})")
      let moved = abd.map(fn(b) { convert(b, ax, ay) })
      println(
        "  取り替え後の強さ: " +
        moved.map(fn(b) { "\{b.label} \{fmt(b.power, 4)}" }).join(", "),
      )
      println("  取り替えの前後の利得の差の最大: \{fmt(max_abs_diff(payoff(abd), payoff(moved)), 6)}")
      let f3 = row_means(payoff(abd))
      println(
        "  A, B, D の行の平均 f: " +
        Array::makei(3, fn(i) { "\{abd[i].label} \{fmt(f3[i], 4)}" }).join(", "),
      )
    }
    None => println("A, B, D: 解なし")
  }
}
