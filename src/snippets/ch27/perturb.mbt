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
/// 零和ゲームの解(行プレイヤーが最大化、列プレイヤーが最小化)
struct GameSolution {
  value : Double
  row : Array[Double]
  col : Array[Double]
}

///|
/// 利得行列 a の均衡をシンプレックス法で求める。
/// 全要素が正になるようにずらした行列 a' について
/// max Σx s.t. a'x ≤ 1, x ≥ 0 を解き、x から列の戦略、双対変数から行の戦略を得る。
/// 原点が実行可能解なので1段階で解ける。ピボットはブランドの規則で選ぶ
fn solve_zero_sum(a : Array[Array[Double]]) -> GameSolution {
  let m = a.length()
  let n = a[0].length()
  let mut min_e = a[0][0]
  for i in 0..<m {
    for j in 0..<n {
      if a[i][j] < min_e {
        min_e = a[i][j]
      }
    }
  }
  let shift = 1.0 - min_e
  // 表の列: 0..n が x、n..n+m がスラック変数、最後が右辺
  let w = n + m + 1
  let t : Array[Array[Double]] = Array::makei(m + 1, fn(_) { Array::make(w, 0.0) })
  for i in 0..<m {
    for j in 0..<n {
      t[i][j] = a[i][j] + shift
    }
    t[i][n + i] = 1.0
    t[i][w - 1] = 1.0
  }
  for j in 0..<n {
    t[m][j] = -1.0
  }
  let basis = Array::makei(m, fn(i) { n + i })
  let eps = 1.0e-12
  while true {
    let mut enter = -1
    for c in 0..<(n + m) {
      if t[m][c] < -1.0e-9 {
        enter = c
        break
      }
    }
    if enter < 0 {
      break
    }
    let mut leave = -1
    let mut best = 0.0
    for r in 0..<m {
      if t[r][enter] > eps {
        let ratio = t[r][w - 1] / t[r][enter]
        if leave < 0 ||
          ratio < best - 1.0e-12 ||
          (ratio < best + 1.0e-12 && basis[r] < basis[leave]) {
          leave = r
          best = ratio
        }
      }
    }
    let pv = t[leave][enter]
    for c in 0..<w {
      t[leave][c] = t[leave][c] / pv
    }
    for r in 0..<(m + 1) {
      if r != leave {
        let f = t[r][enter]
        if f != 0.0 {
          for c in 0..<w {
            t[r][c] = t[r][c] - f * t[leave][c]
          }
        }
      }
    }
    basis[leave] = enter
  }
  let x = Array::make(n, 0.0)
  for r in 0..<m {
    if basis[r] < n {
      x[basis[r]] = t[r][w - 1]
    }
  }
  let y = Array::makei(m, fn(i) { t[m][n + i] })
  let sx = x.fold(init=0.0, fn(s, v) { s + v })
  let sy = y.fold(init=0.0, fn(s, v) { s + v })
  {
    value: 1.0 / sx - shift,
    row: y.map(fn(v) { v / sy }),
    col: x.map(fn(v) { v / sx }),
  }
}

///|
/// 自分の混合戦略 p の保証: min_j (pᵀA)_j
fn row_guarantee(a : Array[Array[Double]], p : Array[Double]) -> Double {
  let mut best = 1.0e300
  for j in 0..<a[0].length() {
    let mut s = 0.0
    for i in 0..<a.length() {
      s = s + p[i] * a[i][j]
    }
    if s < best {
      best = s
    }
  }
  best
}

///|
/// 相手の混合戦略 q に対する最良応答値: max_i (Aq)_i
fn col_guarantee(a : Array[Array[Double]], q : Array[Double]) -> Double {
  let mut best = -1.0e300
  for i in 0..<a.length() {
    let mut s = 0.0
    for j in 0..<q.length() {
      s = s + a[i][j] * q[j]
    }
    if s > best {
      best = s
    }
  }
  best
}

///|
fn max_abs_diff(x : Array[Double], y : Array[Double]) -> Double {
  let mut d = 0.0
  for i in 0..<x.length() {
    let e = (x[i] - y[i]).abs()
    if e > d {
      d = e
    }
  }
  d
}

///|
/// 3択の行列。つるぎのまい の行の両方のセルに delta を足す
fn three_by_two(delta : Double) -> Array[Array[Double]] {
  [[0.80, 0.30], [0.40, 0.75], [0.55 + delta, 0.50 + delta]]
}

///|
fn main {
  // 交代読みの利得行列(例示のための値)。行: じしん, げきりん / 列: 居座る, 交代
  let a : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75]]
  let base = solve_zero_sum(a)
  println("== 1. 各セルを ±ε の範囲でずらしたときの値と戦略の変化 ==")
  println("元の行列: 値 \{fmt(base.value, 4)}、じしん \{fmt(base.row[0], 4)}、居座る \{fmt(base.col[0], 4)}")
  let rng = Rng::new(27UL)
  let trials = 1000
  for eps in [0.01, 0.05, 0.10] {
    let mut worst_v = 0.0
    let mut worst_p = 0.0
    for _ in 0..<trials {
      let b = a.map(fn(row) {
        row.map(fn(x) { x + eps * (2.0 * rng.next_double() - 1.0) })
      })
      let s = solve_zero_sum(b)
      let dv = (s.value - base.value).abs()
      if dv > worst_v {
        worst_v = dv
      }
      let dp = max_abs_diff(s.row, base.row)
      if dp > worst_p {
        worst_p = dp
      }
    }
    println(
      "ε = \{fmt(eps, 2)}: \{trials} 回の最大 |Δv| = \{fmt(worst_v, 4)} (|Δv|/ε = \{fmt(worst_v / eps, 3)})、最大 |Δp| = \{fmt(worst_p, 4)} (|Δp|/ε = \{fmt(worst_p / eps, 3)})",
    )
  }
  let shifted = a.map(fn(row) { row.map(fn(x) { x + 0.05 }) })
  let s_shift = solve_zero_sum(shifted)
  println("全セルに +0.05: Δv = \{fmt(s_shift.value - base.value, 4)}")
  println("")
  println("== 2. つるぎのまい の行に δ を足したときの均衡 ==")
  let q = base.col
  let threshold = base.value - (0.55 * q[0] + 0.50 * q[1])
  println("つるぎのまい の行が均衡に入る閾値 δ* = v - (0.55 q1 + 0.50 q2) = \{fmt(threshold, 4)}")
  println("δ      値      じしん  げきりん  つるぎのまい  居座る")
  for delta in [0.0, 0.02, 0.03, 0.035, 0.038, 0.039, 0.04, 0.05, 0.06] {
    let s = solve_zero_sum(three_by_two(delta))
    println(
      "\{fmt(delta, 3)}  \{fmt(s.value, 4)}  \{fmt(s.row[0], 4)}  \{fmt(s.row[1], 4)}    \{fmt(s.row[2], 4)}        \{fmt(s.col[0], 4)}",
    )
  }
  println("")
  println("== 3. 計算した戦略を、誤差のある行列で使う ==")
  let model = three_by_two(0.0)
  let truth = three_by_two(0.05)
  let sm = solve_zero_sum(model)
  let st = solve_zero_sum(truth)
  let guar = row_guarantee(truth, sm.row)
  let expl_model = col_guarantee(model, sm.col) - row_guarantee(model, sm.row)
  let expl_truth = col_guarantee(truth, sm.col) - row_guarantee(truth, sm.row)
  println("δ = 0 で計算した戦略を δ = 0.05 の行列で使う (ε = 0.05)")
  println("  真の値 \{fmt(st.value, 4)}、保証 \{fmt(guar, 4)}、失う勝率 \{fmt(st.value - guar, 4)} (2ε = 0.1000 以下)")
  println("  搾取可能性: モデルの行列で \{fmt(expl_model, 4)}、真の行列で \{fmt(expl_truth, 4)}")
  let guar2 = row_guarantee(model, st.row)
  println("δ = 0.05 で計算した戦略を δ = 0 の行列で使う")
  println("  真の値 \{fmt(sm.value, 4)}、保証 \{fmt(guar2, 4)}、失う勝率 \{fmt(sm.value - guar2, 4)} (2ε = 0.1000 以下)")
}
