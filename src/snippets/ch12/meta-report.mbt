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
/// 使用率 sigma に対する各構築の期待勝率 (A sigma)_i
fn mat_vec(a : Array[Array[Double]], sigma : Array[Double]) -> Array[Double] {
  Array::makei(a.length(), fn(i) {
    let mut s = 0.0
    for j in 0..<sigma.length() {
      s = s + a[i][j] * sigma[j]
    }
    s
  })
}

///|
/// KL情報量 D(p || q) = Σ p_i ln(p_i / q_i)。p_i = 0 の項は0、
/// p_i > 0 で q_i = 0 なら無限大(ここでは -1.0 を返して区別する)
fn kl(p : Array[Double], q : Array[Double]) -> Double {
  let mut total = 0.0
  for i in 0..<p.length() {
    if p[i] > 0.0 {
      if q[i] <= 0.0 {
        return -1.0
      }
      total = total + p[i] * @math.ln(p[i] / q[i])
    }
  }
  total
}

///|
fn l1(p : Array[Double], q : Array[Double]) -> Double {
  let mut total = 0.0
  for i in 0..<p.length() {
    total = total + (p[i] - q[i]).abs()
  }
  total
}

///|
fn show_kl(x : Double) -> String {
  if x < 0.0 {
    "無限大"
  } else {
    fmt(x, 4)
  }
}

///|
/// 使用率 sigma のメタ乖離を表示する(pkdx の compute_meta_divergence と同じ計算)
fn report(
  title : String,
  labels : Array[String],
  a : Array[Array[Double]],
  sigma : Array[Double],
  eq : Array[Double],
) -> Unit {
  let n = sigma.length()
  let aq = mat_vec(a, sigma)
  let mut ev = 0.0
  for i in 0..<n {
    ev = ev + sigma[i] * aq[i]
  }
  println("== \{title} ==")
  println("全体の平均勝率 σᵀAσ = \{fmt(ev, 4)}")
  let eps = 1.0e-3
  let mut best = -1.0
  for i in 0..<n {
    let regret = aq[i] - ev
    if regret > best {
      best = regret
    }
    let flag = if sigma[i] > eps && regret < -eps {
      "使われすぎ"
    } else if regret > eps && sigma[i] < eps {
      "使われなさすぎ"
    } else {
      "-"
    }
    println(
      "\{labels[i]}: 使用率 \{fmt(sigma[i], 2)}, 期待勝率 \{fmt(aq[i], 4)}, 後悔 \{fmt(regret, 4)}, 判定 \{flag}",
    )
  }
  if best < 0.0 {
    best = 0.0
  }
  // 対称ゲームで自分も相手も sigma を使うときの、8章の搾取可能性
  let mut col_min = 2.0
  for j in 0..<n {
    let mut s = 0.0
    for i in 0..<n {
      s = s + sigma[i] * a[i][j]
    }
    if s < col_min {
      col_min = s
    }
  }
  let mut row_max = -1.0
  for i in 0..<n {
    if aq[i] > row_max {
      row_max = aq[i]
    }
  }
  println("後悔の最大値 = \{fmt(best, 4)}, 8章の搾取可能性 expl(σ, σ) = \{fmt(row_max - col_min, 4)}")
  println(
    "均衡との距離: L1 = \{fmt(l1(sigma, eq), 4)}, KL(σ* || σ) = \{show_kl(kl(eq, sigma))}, KL(σ || σ*) = \{show_kl(kl(sigma, eq))}",
  )
  println("")
}

///|
fn main {
  let labels = ["構築A", "構築B", "構築C", "構築D"]
  // 行の構築が列の構築と当たったときの行の勝率(例示のための値)
  let a : Array[Array[Double]] = [
    [0.50, 0.65, 0.40, 0.55],
    [0.35, 0.50, 0.65, 0.45],
    [0.60, 0.35, 0.50, 0.40],
    [0.45, 0.55, 0.60, 0.50],
  ]
  let sol = solve_zero_sum(a)
  println("== 均衡(行プレイヤーと列プレイヤーの最適戦略) ==")
  for i in 0..<4 {
    println("\{labels[i]}: 行 \{fmt(sol.row[i], 4)}, 列 \{fmt(sol.col[i], 4)}")
  }
  println("ゲームの値 = \{fmt(sol.value, 4)}")
  println("")
  report("メタ1(使用率は例示のための値)", labels, a, [0.45, 0.35, 0.20, 0.0], sol.row)
  report("メタ2(使用率は例示のための値)", labels, a, [0.30, 0.25, 0.25, 0.20], sol.row)
  report("メタ3(均衡の使用率)", labels, a, sol.row, sol.row)
}
