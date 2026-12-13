///|
/// 構築の名前
let names : Array[String] = ["A", "B", "C", "D", "E", "F"]

///|
/// 上三角の値から、A[j][i] = 1 - A[i][j]、対角 0.5 の勝率の行列を作る
fn full_matrix(upper : Array[Double]) -> Array[Array[Double]] {
  let a = Array::makei(6, fn(_) { Array::make(6, 0.5) })
  let mut k = 0
  for i in 0..<6 {
    for j in (i + 1)..<6 {
      a[i][j] = upper[k]
      a[j][i] = 1.0 - upper[k]
      k = k + 1
    }
  }
  a
}

///|
/// 15組それぞれ n 回の対戦結果(勝ち 1、負け 0)を作る
fn play(rng : Rng, upper : Array[Double], n : Int) -> Array[Array[Int]] {
  upper.map(fn(w) {
    Array::makei(n, fn(_) { if rng.next_double() < w { 1 } else { 0 } })
  })
}

///|
/// 対戦結果から勝った割合(推定量)を計算する
fn rates(data : Array[Array[Int]]) -> Array[Double] {
  data.map(fn(d) {
    d.fold(init=0, fn(s, x) { s + x }).to_double() / d.length().to_double()
  })
}

///|
/// 各組の n 個の結果から、復元抽出で n 個を引き直す
fn resample(rng : Rng, data : Array[Array[Int]]) -> Array[Array[Int]] {
  data.map(fn(d) {
    let n = d.length()
    Array::makei(n, fn(_) {
      d[(rng.next_double() * n.to_double()).floor().to_int()]
    })
  })
}

///|
/// 行の平均勝率(6構築への平均)
fn row_means(a : Array[Array[Double]]) -> Array[Double] {
  a.map(fn(r) { r.fold(init=0.0, fn(s, v) { s + v }) / 6.0 })
}

///|
/// 使用率 sigma への最良応答の構築
fn best_vs(a : Array[Array[Double]], sigma : Array[Double]) -> Int {
  let mut best = -1.0
  let mut arg = 0
  for i in 0..<6 {
    let mut s = 0.0
    for j in 0..<6 {
      s = s + a[i][j] * sigma[j]
    }
    if s > best {
      best = s
      arg = i
    }
  }
  arg
}

///|
/// samples[b][i] の列 i ごとに平均・標準偏差・5%点・95%点を表示する。
/// support が true なら、確率が 0.01 を超えた(台に入った)割合も表示する
fn summarize(
  title : String,
  center : Array[Double],
  samples : Array[Array[Double]],
  support : Bool,
) -> Unit {
  let b = samples.length()
  println(title)
  println(
    "構築 | 中心 | 平均 | 標準偏差 | 5%点 | 95%点" +
    (if support { " | 台に入った割合" } else { "" }),
  )
  for i in 0..<6 {
    let xs = samples.map(fn(s) { s[i] })
    let mean = xs.fold(init=0.0, fn(s, v) { s + v }) / b.to_double()
    let variance = xs.fold(init=0.0, fn(s, v) { s + (v - mean) * (v - mean) }) /
      b.to_double()
    xs.sort()
    let lo = xs[b / 20]
    let hi = xs[b - b / 20 - 1]
    let mut inside = 0
    for x in xs {
      if x > 0.01 {
        inside = inside + 1
      }
    }
    let tail = if support {
      " | " + fmt(inside.to_double() / b.to_double(), 3)
    } else {
      ""
    }
    println(
      names[i] + " | " + fmt(center[i], 3) + " | " + fmt(mean, 3) + " | " +
      fmt(variance.sqrt(), 3) + " | " + fmt(lo, 3) + " | " + fmt(hi, 3) + tail,
    )
  }
}

///|
fn main {
  // 構築 A〜F の上三角の真の勝率(例示のための値。実際の分析では未知)
  let upper = [
    0.55, 0.43, 0.56, 0.59, 0.38, 0.64, 0.33, 0.54, 0.62, 0.57, 0.47, 0.52, 0.48,
    0.64, 0.85,
  ]
  let truth = full_matrix(upper)
  let true_eq = solve_zero_sum(truth).row
  let n = 200
  let reps = 1000
  let rng = Rng::new(7)
  // 実際に手に入る1組の対戦結果
  let data = play(rng, upper, n)
  let est = full_matrix(rates(data))
  let est_sol = solve_zero_sum(est)
  let est_eq = est_sol.row
  let mut gap = 0.0
  for i in 0..<6 {
    gap = gap + (est_sol.row[i] - est_sol.col[i]).abs()
  }
  println("== 1組あたり \{n} 戦の対戦結果から推定した均衡 ==")
  println(
    "推定した行列のゲームの値: " + fmt(est_sol.value, 3) + "(行と列の均衡の差 " +
    fmt(gap, 6) + ")",
  )
  println("推定: " + est_eq.map(fn(x) { fmt(x, 3) }).join(" "))
  println("真の均衡: " + true_eq.map(fn(x) { fmt(x, 3) }).join(" "))
  println("")
  // ブートストラップ: 同じ対戦結果から引き直す
  let boot_eq : Array[Array[Double]] = []
  let boot_mean : Array[Array[Double]] = []
  let sigma = [0.30, 0.25, 0.15, 0.10, 0.15, 0.05]
  let br_count = Array::make(6, 0)
  for _ in 0..<reps {
    let m = full_matrix(rates(resample(rng, data)))
    boot_eq.push(solve_zero_sum(m).row)
    boot_mean.push(row_means(m))
    br_count[best_vs(m, sigma)] += 1
  }
  summarize(
    "== ブートストラップ(\{reps} 回)による均衡の確率のばらつき ==",
    est_eq,
    boot_eq,
    true,
  )
  println("")
  // 比較: 真の行列から新しい対戦結果を何度も作る(実際の分析ではできない)
  let fresh_eq : Array[Array[Double]] = []
  for _ in 0..<reps {
    fresh_eq.push(solve_zero_sum(full_matrix(rates(play(rng, upper, n)))).row)
  }
  summarize(
    "== 比較: 新しい対戦結果を \{reps} 回作り直した場合 ==",
    true_eq,
    fresh_eq,
    true,
  )
  println("")
  summarize(
    "== ブートストラップによる平均勝率のばらつき ==",
    row_means(est),
    boot_mean,
    false,
  )
  println("")
  println("== 使用率への最良応答(使用率は例示のための値) ==")
  println("使用率: " + sigma.map(fn(x) { fmt(x, 2) }).join(" "))
  let mut line = ""
  for i in 0..<6 {
    let mut s = 0.0
    for j in 0..<6 {
      s = s + truth[i][j] * sigma[j]
    }
    line = line + names[i] + " " + fmt(s, 3) + "  "
  }
  println("真の行列での期待勝率: " + line)
  println("真の最良応答: " + names[best_vs(truth, sigma)])
  println("推定した行列での最良応答: " + names[best_vs(est, sigma)])
  println(
    "ブートストラップで最良応答になった割合: " +
    names
    .mapi(fn(i, nm) {
      nm + " " + fmt(br_count[i].to_double() / reps.to_double(), 3)
    })
    .join("  "),
  )
}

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

