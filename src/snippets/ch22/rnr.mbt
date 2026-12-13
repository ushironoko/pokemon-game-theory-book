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
/// 混合戦略 p の列ごとの期待勝率 (pᵀA)_j
fn col_values(a : Array[Array[Double]], p : Array[Double]) -> Array[Double] {
  Array::makei(a[0].length(), fn(j) {
    let mut s = 0.0
    for i in 0..<a.length() {
      s = s + p[i] * a[i][j]
    }
    s
  })
}

///|
/// 相手モデル q に対する期待勝率 pᵀAq
fn payoff(a : Array[Array[Double]], p : Array[Double], q : Array[Double]) -> Double {
  let c = col_values(a, p)
  let mut s = 0.0
  for j in 0..<q.length() {
    s = s + c[j] * q[j]
  }
  s
}

///|
/// 最悪の勝率 min_j (pᵀA)_j
fn worst(a : Array[Array[Double]], p : Array[Double]) -> Double {
  col_values(a, p).fold(init=1.0e300, fn(m, x) { if x < m { x } else { m } })
}

///|
/// 制限ナッシュ応答: 相手が確率 rho でモデル q_hat どおりに選び、
/// 残りの確率で自由に選ぶゲーム B = (1 - rho)A + rho (A q_hat) 1ᵀ を解く
fn restricted_nash_response(
  a : Array[Array[Double]],
  q_hat : Array[Double],
  rho : Double,
) -> Array[Double] {
  let m = a.length()
  let n = a[0].length()
  let b = Array::makei(m, fn(i) {
    let mut model = 0.0
    for j in 0..<n {
      model = model + a[i][j] * q_hat[j]
    }
    Array::makei(n, fn(j) { (1.0 - rho) * a[i][j] + rho * model })
  })
  solve_zero_sum(b).row
}

///|
fn strategy_str(p : Array[Double]) -> String {
  "(" + p.map(fn(x) { fmt(x, 3) }).join(", ") + ")"
}

///|
/// ρ を 0 から 1 まで動かして、制限ナッシュ応答と2つの勝率を表示する
fn sweep(a : Array[Array[Double]], q_hat : Array[Double]) -> Unit {
  println("  ρ    戦略                  モデルどおり  最悪の勝率")
  for k in 0..=10 {
    let rho = k.to_double() / 10.0
    let p = restricted_nash_response(a, q_hat, rho)
    println(
      fmt(rho, 1).pad_start(5, ' ') +
      "  " +
      strategy_str(p).pad_end(20, ' ') +
      "  " +
      fmt(payoff(a, p, q_hat), 4) +
      "        " +
      fmt(worst(a, p), 4),
    )
  }
}

///|
/// 均衡 p* と純粋戦略 br を混ぜて、最悪の勝率が target になる割合を二分法で求める
fn mix_for_worst(
  a : Array[Array[Double]],
  p_star : Array[Double],
  br : Int,
  target : Double,
) -> Array[Double] {
  let mut lo = 0.0
  let mut hi = 1.0
  for _ in 0..<60 {
    let mid = (lo + hi) / 2.0
    let p = Array::makei(p_star.length(), fn(i) {
      (1.0 - mid) * p_star[i] + (if i == br { mid } else { 0.0 })
    })
    if worst(a, p) > target {
      lo = mid
    } else {
      hi = mid
    }
  }
  Array::makei(p_star.length(), fn(i) {
    (1.0 - lo) * p_star[i] + (if i == br { lo } else { 0.0 })
  })
}

///|
/// 3×3 の連立1次方程式をクラメルの公式で解く(解けなければ None)
fn solve3(m : Array[Array[Double]], r : Array[Double]) -> Array[Double]? {
  fn det(x : Array[Array[Double]]) -> Double {
    x[0][0] * (x[1][1] * x[2][2] - x[1][2] * x[2][1]) -
    x[0][1] * (x[1][0] * x[2][2] - x[1][2] * x[2][0]) +
    x[0][2] * (x[1][0] * x[2][1] - x[1][1] * x[2][0])
  }
  let d = det(m)
  if d.abs() < 1.0e-12 {
    return None
  }
  Some(
    Array::makei(3, fn(c) {
      det(Array::makei(3, fn(i) { Array::makei(3, fn(k) { if k == c { r[i] } else { m[i][k] } }) })) / d
    }),
  )
}

///|
/// 最悪の勝率が target 以上という条件で、モデルどおりの勝率を最大にする(3行2列)。
/// 線形計画問題なので、実行可能領域の頂点を列挙して最大を選ぶ
fn best_with_floor(
  a : Array[Array[Double]],
  q_hat : Array[Double],
  target : Double,
) -> (Double, Array[Double]) {
  // 等式にしうる条件: x_0 = 0, x_1 = 0, x_2 = 0, 列0の勝率 = target, 列1の勝率 = target
  let rows : Array[(Array[Double], Double)] = [
    ([1.0, 0.0, 0.0], 0.0),
    ([0.0, 1.0, 0.0], 0.0),
    ([0.0, 0.0, 1.0], 0.0),
    ([a[0][0], a[1][0], a[2][0]], target),
    ([a[0][1], a[1][1], a[2][1]], target),
  ]
  let mut best = -1.0
  let mut best_p = [0.0, 0.0, 0.0]
  for u in 0..<5 {
    for w in (u + 1)..<5 {
      let m = [[1.0, 1.0, 1.0], rows[u].0, rows[w].0]
      match solve3(m, [1.0, rows[u].1, rows[w].1]) {
        None => ()
        Some(p) =>
          if p.iter().all(fn(x) { x >= -1.0e-9 }) &&
            worst(a, p) >= target - 1.0e-9 {
            let val = payoff(a, p, q_hat)
            if val > best {
              best = val
              best_p = p
            }
          }
      }
    }
  }
  (best, best_p)
}

///|
fn main {
  // 相手モデル: 居座る 0.7、交代 0.3(例示のための値)
  let q_hat = [0.70, 0.30]
  // 交代読みの2×2(例示のための値)。行: じしん, げきりん。列: 居座る, 交代
  let a2 = [[0.80, 0.30], [0.40, 0.75]]
  println("== 2×2 の制限ナッシュ応答 (行: じしん, げきりん) ==")
  sweep(a2, q_hat)
  println("")
  // つるぎのまい を加えた 3×2(例示のための値 0.55 / 0.50)
  let a3 = [[0.80, 0.30], [0.40, 0.75], [0.55, 0.50]]
  let mut max_sd = 0.0
  for k in 0..=100 {
    let p = restricted_nash_response(a3, q_hat, k.to_double() / 100.0)
    if p[2] > max_sd {
      max_sd = p[2]
    }
  }
  println("== つるぎのまい (0.55 / 0.50) を加えた 3×2 ==")
  println("ρ を 0.01 刻みで動かしたときの つるぎのまい の確率の最大値: " + fmt(max_sd, 4))
  println("")
  // 値を変えた 3×2: つるぎのまい が 居座る 0.90 / 交代 0.15
  let b3 = [[0.80, 0.30], [0.40, 0.75], [0.90, 0.15]]
  let eq = solve_zero_sum(b3)
  println("== つるぎのまい の値を 0.90 / 0.15 に変えた 3×2 (行: じしん, げきりん, つるぎのまい) ==")
  println("均衡 自分 " + strategy_str(eq.row) + "  相手 " + strategy_str(eq.col) + "  値 " + fmt(eq.value, 4))
  println("各行のモデルどおりの勝率: じしん " + fmt(payoff(b3, [1.0, 0.0, 0.0], q_hat), 4) + "  げきりん " + fmt(payoff(b3, [0.0, 1.0, 0.0], q_hat), 4) + "  つるぎのまい " + fmt(payoff(b3, [0.0, 0.0, 1.0], q_hat), 4))
  sweep(b3, q_hat)
  println("")
  println("== 同じ最悪の勝率で比べる (均衡と つるぎのまい を混ぜた戦略) ==")
  println("最悪の勝率  混ぜた戦略              モデルどおり  条件付きの最大  その戦略")
  for target in [0.50, 0.40, 0.30, 0.20] {
    let p = mix_for_worst(b3, eq.row, 2, target)
    let (best, best_p) = best_with_floor(b3, q_hat, target)
    println(
      "   " +
      fmt(target, 2) +
      "     " +
      strategy_str(p).pad_end(22, ' ') +
      "  " +
      fmt(payoff(b3, p, q_hat), 4) +
      "        " +
      fmt(best, 4) +
      "          " +
      strategy_str(best_p),
    )
  }
}
