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
/// 2×2 の公式(4章): 行列 [[a, b], [c, d]] から (p1, q1, v) を返す。
/// 鞍点のない行列にだけ使う
fn formula(m : Array[Array[Double]]) -> (Double, Double, Double) {
  let a = m[0][0]
  let b = m[0][1]
  let c = m[1][0]
  let d = m[1][1]
  let den = a - b - c + d
  ((d - c) / den, (d - b) / den, (a * d - b * c) / den)
}

///|
fn main {
  let v_stage = 48.0 / 85.0
  // 交代読みの利得行列(例示のための値)。セルは自分の勝率
  let a : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75]]
  // value[x][y]: 自分 x 勝・相手 y 勝のスコアから2本先取を勝ち取る確率
  let value = Array::makei(3, fn(_) { Array::make(3, 0.0) })
  for y in 0..<2 {
    value[2][y] = 1.0
  }
  println("== スコアごとの行列ゲームを後ろ向きに解く(2本先取) ==")
  println("  スコア  勝った場合  負けた場合  値      じしん  居座る")
  for s in [(1, 1), (1, 0), (0, 1), (0, 0)] {
    let (x, y) = s
    let win = value[x + 1][y]
    let lose = value[x][y + 1]
    // この試合に勝てば win、負ければ lose になるので、セルは A_ij * win + (1 - A_ij) * lose
    let m = a.map(fn(row) { row.map(fn(w) { w * win + (1.0 - w) * lose }) })
    let (p1, q1, v) = formula(m)
    value[x][y] = v
    println(
      "  \{x}-\{y}     \{fmt(win, 4)}      \{fmt(lose, 4)}      \{fmt(v, 4)}  \{fmt(p1, 4)}  \{fmt(q1, 4)}",
    )
  }
  let (p_stage, q_stage, _) = formula(a)
  println("== 1試合だけの均衡との比較 ==")
  println("  1試合の均衡: じしん \{fmt(p_stage, 4)}、居座る \{fmt(q_stage, 4)}、値 v = \{fmt(v_stage, 4)}")
  println(
    "  v^2 (3 - 2v) = \{fmt(v_stage * v_stage * (3.0 - 2.0 * v_stage), 4)}、スコア 0-0 の値 = \{fmt(value[0][0], 4)}",
  )
}
