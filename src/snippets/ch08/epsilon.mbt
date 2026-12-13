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
/// 再現可能な擬似乱数(splitmix64)。同じシードからは常に同じ列が出る
struct Rng {
  mut state : UInt64
}

///|
fn Rng::new(seed : UInt64) -> Rng {
  { state: seed }
}

///|
fn Rng::next_u64(self : Rng) -> UInt64 {
  self.state = self.state + 0x9E3779B97F4A7C15UL
  let mut z = self.state
  z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9UL
  z = (z ^ (z >> 27)) * 0x94D049BB133111EBUL
  z ^ (z >> 31)
}

///|
/// [0, 1) の一様乱数
fn Rng::next_double(self : Rng) -> Double {
  (self.next_u64() >> 11).to_double() / 9007199254740992.0
}

///|
/// 戦略の組 (p, q) の搾取可能性: max_i (Aq)_i - min_j (pᵀA)_j
fn exploitability(
  a : Array[Array[Double]],
  p : Array[Double],
  q : Array[Double],
) -> Double {
  let m = a.length()
  let n = a[0].length()
  let mut best_row = -1.0e300
  for i in 0..<m {
    let mut s = 0.0
    for j in 0..<n {
      s = s + a[i][j] * q[j]
    }
    if s > best_row {
      best_row = s
    }
  }
  let mut best_col = 1.0e300
  for j in 0..<n {
    let mut s = 0.0
    for i in 0..<m {
      s = s + p[i] * a[i][j]
    }
    if s < best_col {
      best_col = s
    }
  }
  best_row - best_col
}

///|
/// 仮想プレイを max_t 回まで進め、搾取可能性が各 eps を初めて下回った回数を返す(-1 は未達)
fn fp_first_below(a : Array[Array[Double]], max_t : Int, eps : Array[Double]) -> Array[Int] {
  let m = a.length()
  let n = a[0].length()
  // row_sum[i] = Σ_j A_ij × (相手が j を選んだ回数)、col_sum[j] = Σ_i (自分が i を選んだ回数) × A_ij
  let row_sum = Array::makei(m, fn(i) { a[i][0] })
  let col_sum = Array::makei(n, fn(j) { a[0][j] })
  let first = Array::make(eps.length(), -1)
  for t in 1..=max_t {
    let mut bi = 0
    let mut bj = 0
    for i in 1..<m {
      if row_sum[i] > row_sum[bi] {
        bi = i
      }
    }
    for j in 1..<n {
      if col_sum[j] < col_sum[bj] {
        bj = j
      }
    }
    // t 回目までの経験分布の搾取可能性は (上側 - 下側) / t
    let expl = (row_sum[bi] - col_sum[bj]) / t.to_double()
    for k in 0..<eps.length() {
      if first[k] < 0 && expl < eps[k] {
        first[k] = t
      }
    }
    for i in 0..<m {
      row_sum[i] = row_sum[i] + a[i][bj]
    }
    for j in 0..<n {
      col_sum[j] = col_sum[j] + a[bi][j]
    }
  }
  first
}

///|
/// nash-mbt と同じ方法の乗算型重み更新(η = √(ln max(m,n) / T))の平均戦略の搾取可能性
fn mwu_expl(a : Array[Array[Double]], iters : Int) -> Double {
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
  let big = if m > n { m } else { n }
  let eta = (@math.ln(big.to_double()) / iters.to_double()).sqrt()
  let w_row = Array::make(m, 1.0)
  let w_col = Array::make(n, 1.0)
  let p_sum = Array::make(m, 0.0)
  let q_sum = Array::make(n, 0.0)
  for _t in 0..<iters {
    let sr = w_row.fold(init=0.0, fn(s, v) { s + v })
    let sc = w_col.fold(init=0.0, fn(s, v) { s + v })
    let p = w_row.map(fn(v) { v / sr })
    let q = w_col.map(fn(v) { v / sc })
    for i in 0..<m {
      p_sum[i] = p_sum[i] + p[i]
      let mut gain = 0.0
      for j in 0..<n {
        gain = gain + (a[i][j] - lo) / (hi - lo) * q[j]
      }
      w_row[i] = w_row[i] * @math.exp(eta * gain)
    }
    for j in 0..<n {
      q_sum[j] = q_sum[j] + q[j]
      let mut loss = 0.0
      for i in 0..<m {
        loss = loss + (a[i][j] - lo) / (hi - lo) * p[i]
      }
      w_col[j] = w_col[j] * @math.exp(-eta * loss)
    }
  }
  let t = iters.to_double()
  exploitability(a, p_sum.map(fn(v) { v / t }), q_sum.map(fn(v) { v / t }))
}

///|
fn report(name : String, a : Array[Array[Double]], eps : Array[Double], fp_max : Int, mwu_ts : Array[Int]) -> Unit {
  println("== " + name + " ==")
  let first = fp_first_below(a, fp_max, eps)
  let fp_cells = Array::makei(eps.length(), fn(k) {
    let e = fmt(eps[k], 3)
    if first[k] < 0 {
      e + ": " + fp_max.to_string() + "回まででは未達"
    } else {
      e + ": " + first[k].to_string() + "回"
    }
  })
  println("仮想プレイで搾取可能性が初めて許容誤差を下回った回数")
  println("  " + fp_cells.join(" / "))
  println("乗算型重み更新(反復回数 T を先に決める)の平均戦略の搾取可能性")
  let mwu_cells = mwu_ts.map(fn(t) { "T=" + t.to_string() + ": " + fmt(mwu_expl(a, t), 4) })
  println("  " + mwu_cells.join(" / "))
  println("")
}

///|
fn main {
  let eps = [0.1, 0.05, 0.01, 0.005, 0.001]
  // 交代読みの利得行列(セルは自分の勝率。例示のための値)
  let small : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75]]
  report("交代読み 2×2(勝率)", small, eps, 100000, [1, 10, 100, 1000, 10000, 100000])
  // 選出の行列と同じ 60×60 の大きさで、値を -0.1〜0.1 の乱数で置いた行列(例示のための値)
  let rng = Rng::new(275UL)
  let big = Array::makei(60, fn(_) { Array::makei(60, fn(_) { rng.next_double() * 0.2 - 0.1 }) })
  report("乱数の 60×60(±1 の尺度)", big, eps, 100000, [1, 10, 100, 1000, 10000])
}
