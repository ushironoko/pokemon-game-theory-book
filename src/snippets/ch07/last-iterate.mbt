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
/// 文字列を右寄せで width 文字にそろえる
fn pad(s : String, width : Int) -> String {
  let mut out = s
  while out.length() < width {
    out = " " + out
  }
  out
}

///|
fn main {
  // 交代読みの利得行列(セルは自分の勝率。例示のための値)を [0,1] に変換する
  let a : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75]]
  let g = a.map(fn(r) { r.map(fn(x) { (x - 0.30) / 0.50 }) })
  let p_star = 7.0 / 17.0
  let q_star = 9.0 / 17.0
  // 学習率を固定して、最終反復の動きを見やすくする
  let eta = 0.1
  let p = [0.5, 0.5]
  let q = [0.5, 0.5]
  let p_sum = [0.0, 0.0]
  let q_sum = [0.0, 0.0]
  let checkpoints = [100, 500, 1000, 2000, 5000, 10000, 20000]
  let mut next_cp = 0
  let mut laps = 0
  println("== η = 0.1 の乗算型重み更新: 最終反復と平均戦略 ==")
  println(
    "     t | じしん(最終) | 居座る(最終) | L1(最終) | じしん(平均) | 居座る(平均) | L1(平均) | 周回数",
  )
  for t in 1..=20000 {
    p_sum[0] = p_sum[0] + p[0]
    p_sum[1] = p_sum[1] + p[1]
    q_sum[0] = q_sum[0] + q[0]
    q_sum[1] = q_sum[1] + q[1]
    let gain = [g[0][0] * q[0] + g[0][1] * q[1], g[1][0] * q[0] + g[1][1] * q[1]]
    let loss = [g[0][0] * p[0] + g[1][0] * p[1], g[0][1] * p[0] + g[1][1] * p[1]]
    let before = p[0]
    // 重みの代わりに確率そのものを更新し、毎回合計1に正規化する
    let r0 = p[0] * @math.exp(eta * gain[0])
    let r1 = p[1] * @math.exp(eta * gain[1])
    p[0] = r0 / (r0 + r1)
    p[1] = r1 / (r0 + r1)
    let c0 = q[0] * @math.exp(-eta * loss[0])
    let c1 = q[1] * @math.exp(-eta * loss[1])
    q[0] = c0 / (c0 + c1)
    q[1] = c1 / (c0 + c1)
    // じしんの確率が均衡の値を下から上へまたいだら1周と数える
    if before < p_star && p[0] >= p_star {
      laps = laps + 1
    }
    if next_cp < checkpoints.length() && t == checkpoints[next_cp] {
      let tt = t.to_double()
      let pa = p_sum[0] / tt
      let qa = q_sum[0] / tt
      let d_last = 2.0 * (p[0] - p_star).abs() + 2.0 * (q[0] - q_star).abs()
      let d_avg = 2.0 * (pa - p_star).abs() + 2.0 * (qa - q_star).abs()
      println(
        pad(t.to_string(), 6) + " | " + pad(fmt(p[0], 4), 12) + " | " + pad(fmt(q[0], 4), 12) +
        " | " + pad(fmt(d_last, 4), 8) + " | " + pad(fmt(pa, 4), 12) + " | " +
        pad(fmt(qa, 4), 12) + " | " + pad(fmt(d_avg, 4), 8) + " | " + pad(laps.to_string(), 6),
      )
      next_cp = next_cp + 1
    }
  }
}
