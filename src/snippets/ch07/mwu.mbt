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
/// 均衡との L1 距離(自分と相手の和)
fn dist(p : Array[Double], q : Array[Double], ps : Array[Double], qs : Array[Double]) -> Double {
  let mut s = 0.0
  for i in 0..<p.length() {
    s = s + (p[i] - ps[i]).abs()
  }
  for j in 0..<q.length() {
    s = s + (q[j] - qs[j]).abs()
  }
  s
}

///|
/// 仮想プレイ。1回目は両者とも添字0を選び、同点は添字の小さい方をとる
fn fictitious(a : Array[Array[Double]], iters : Int) -> (Array[Double], Array[Double]) {
  let m = a.length()
  let n = a[0].length()
  let pc = Array::make(m, 0)
  let qc = Array::make(n, 0)
  pc[0] = 1
  qc[0] = 1
  for t in 1..<iters {
    let total = t.to_double()
    let q = qc.map(fn(c) { c.to_double() / total })
    let p = pc.map(fn(c) { c.to_double() / total })
    let mut bi = 0
    let mut bv = 0.0
    for i in 0..<m {
      let mut s = 0.0
      for j in 0..<n {
        s = s + a[i][j] * q[j]
      }
      if i == 0 || s > bv {
        bi = i
        bv = s
      }
    }
    let mut bj = 0
    let mut bw = 0.0
    for j in 0..<n {
      let mut s = 0.0
      for i in 0..<m {
        s = s + p[i] * a[i][j]
      }
      if j == 0 || s < bw {
        bj = j
        bw = s
      }
    }
    pc[bi] = pc[bi] + 1
    qc[bj] = qc[bj] + 1
  }
  let t = iters.to_double()
  (pc.map(fn(c) { c.to_double() / t }), qc.map(fn(c) { c.to_double() / t }))
}

///|
/// 乗算型重み更新の結果: 平均戦略と、[0,1] に変換した利得で測った両者の後悔と、
/// 平均戦略の組に対する最良応答の利得の差(上側 - 下側)
struct MwuResult {
  p_avg : Array[Double]
  q_avg : Array[Double]
  regret_row : Double
  regret_col : Double
  gap : Double
}

///|
/// 乗算型重み更新。利得を最小値と最大値で [0,1] に変換してから更新する
fn mwu(a : Array[Array[Double]], iters : Int, eta : Double) -> MwuResult {
  let m = a.length()
  let n = a[0].length()
  let mut lo = a[0][0]
  let mut hi = a[0][0]
  for i in 0..<m {
    for j in 0..<n {
      lo = if a[i][j] < lo { a[i][j] } else { lo }
      hi = if a[i][j] > hi { a[i][j] } else { hi }
    }
  }
  let g = a.map(fn(r) { r.map(fn(x) { (x - lo) / (hi - lo) }) })
  let w_row = Array::make(m, 1.0)
  let w_col = Array::make(n, 1.0)
  let p_sum = Array::make(m, 0.0)
  let q_sum = Array::make(n, 0.0)
  // 各行動を毎回選び続けた場合の累積利得と、実際に得た累積利得
  let fixed_row = Array::make(m, 0.0)
  let fixed_col = Array::make(n, 0.0)
  let mut got_row = 0.0
  let mut got_col = 0.0
  for _t in 0..<iters {
    let sr = w_row.fold(init=0.0, fn(s, v) { s + v })
    let sc = w_col.fold(init=0.0, fn(s, v) { s + v })
    let p = w_row.map(fn(v) { v / sr })
    let q = w_col.map(fn(v) { v / sc })
    for i in 0..<m {
      p_sum[i] = p_sum[i] + p[i]
    }
    for j in 0..<n {
      q_sum[j] = q_sum[j] + q[j]
    }
    let gain = Array::makei(m, fn(i) {
      let mut s = 0.0
      for j in 0..<n {
        s = s + g[i][j] * q[j]
      }
      s
    })
    let loss = Array::makei(n, fn(j) {
      let mut s = 0.0
      for i in 0..<m {
        s = s + g[i][j] * p[i]
      }
      s
    })
    for i in 0..<m {
      fixed_row[i] = fixed_row[i] + gain[i]
      got_row = got_row + p[i] * gain[i]
      w_row[i] = w_row[i] * @math.exp(eta * gain[i])
    }
    for j in 0..<n {
      fixed_col[j] = fixed_col[j] + loss[j]
      got_col = got_col + q[j] * loss[j]
      w_col[j] = w_col[j] * @math.exp(-eta * loss[j])
    }
  }
  let best_row = fixed_row.fold(init=fixed_row[0], fn(s, v) { if v > s { v } else { s } })
  let best_col = fixed_col.fold(init=fixed_col[0], fn(s, v) { if v < s { v } else { s } })
  let t = iters.to_double()
  let p_avg = p_sum.map(fn(v) { v / t })
  let q_avg = q_sum.map(fn(v) { v / t })
  let mut upper = -1.0
  for i in 0..<m {
    let mut s = 0.0
    for j in 0..<n {
      s = s + g[i][j] * q_avg[j]
    }
    upper = if s > upper { s } else { upper }
  }
  let mut lower = 2.0
  for j in 0..<n {
    let mut s = 0.0
    for i in 0..<m {
      s = s + p_avg[i] * g[i][j]
    }
    lower = if s < lower { s } else { lower }
  }
  {
    p_avg,
    q_avg,
    regret_row: best_row - got_row,
    regret_col: got_col - best_col,
    gap: upper - lower,
  }
}

///|
fn main {
  // 交代読みの利得行列(セルは自分の勝率。例示のための値)
  let a : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75]]
  let p_star = [7.0 / 17.0, 10.0 / 17.0]
  let q_star = [9.0 / 17.0, 8.0 / 17.0]
  let horizons = [10, 100, 1000, 10000, 100000]
  let results = horizons.map(fn(t) {
    let eta = (@math.ln(2.0) / t.to_double()).sqrt()
    (t, eta, fictitious(a, t), mwu(a, t, eta))
  })
  println("== 平均戦略と均衡の L1 距離(自分と相手の和) ==")
  println("      T | 仮想プレイ | 乗算型重み更新 | じしん(乗算型) | 居座る(乗算型)")
  for r in results {
    let (t, _, (fp_p, fp_q), mw) = r
    println(
      pad(t.to_string(), 7) + " | " + pad(fmt(dist(fp_p, fp_q, p_star, q_star), 4), 10) +
      " | " + pad(fmt(dist(mw.p_avg, mw.q_avg, p_star, q_star), 4), 14) + " | " +
      pad(fmt(mw.p_avg[0], 4), 14) + " | " + pad(fmt(mw.q_avg[0], 4), 14),
    )
  }
  println("")
  println("== 乗算型重み更新の後悔([0,1] に変換した利得の単位) ==")
  println("      T |     η  | 自分の後悔 | 相手の後悔 | 上界 ln2/η+ηT/8 | 平均後悔の和 | 上側-下側")
  for r in results {
    let (t, eta, _, mw) = r
    let bound = @math.ln(2.0) / eta + eta * t.to_double() / 8.0
    println(
      pad(t.to_string(), 7) + " | " + fmt(eta, 4) + " | " + pad(fmt(mw.regret_row, 3), 10) +
      " | " + pad(fmt(mw.regret_col, 3), 10) + " | " + pad(fmt(bound, 3), 15) + " | " +
      pad(fmt((mw.regret_row + mw.regret_col) / t.to_double(), 5), 12) + " | " +
      pad(fmt(mw.gap, 5), 9),
    )
  }
}
