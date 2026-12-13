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
/// 15組の構築それぞれで n 回ずつ対戦させ、勝った割合を返す
fn simulate(rng : Rng, upper : Array[Double], n : Int) -> Array[Double] {
  upper.map(fn(w) {
    let mut wins = 0
    for _ in 0..<n {
      if rng.next_double() < w {
        wins = wins + 1
      }
    }
    wins.to_double() / n.to_double()
  })
}

///|
/// 真の行列 a で、混合戦略 p に最良応答したときの勝率と、その構築の番号
fn best_response(a : Array[Array[Double]], p : Array[Double]) -> (Double, Int) {
  let mut best = -1.0
  let mut arg = 0
  for i in 0..<6 {
    let mut s = 0.0
    for j in 0..<6 {
      s = s + a[i][j] * p[j]
    }
    if s > best {
      best = s
      arg = i
    }
  }
  (best, arg)
}

///|
fn show_strategy(p : Array[Double]) -> String {
  p.map(fn(x) { fmt(x, 3) }).join(" ")
}

///|
fn main {
  // 構築 A〜F の上三角の勝率(例示のための値)。順に AB AC AD AE AF BC BD ...
  let upper = [
    0.55, 0.43, 0.56, 0.59, 0.38, 0.64, 0.33, 0.54, 0.62, 0.57, 0.47, 0.52, 0.48,
    0.64, 0.85,
  ]
  let a = full_matrix(upper)
  println("== 真の勝率の行列(行の構築から見た勝率、例示のための値) ==")
  println("    " + names.join("    "))
  for i in 0..<6 {
    println(names[i] + " " + a[i].map(fn(x) { fmt(x, 2) }).join(" "))
  }
  let truth = solve_zero_sum(a)
  println("")
  println("== 真の均衡と平均勝率 ==")
  println("ゲームの値: " + fmt(truth.value, 3))
  println("均衡の確率: " + show_strategy(truth.row))
  let mut gap = 0.0
  for i in 0..<6 {
    gap = gap + (truth.row[i] - truth.col[i]).abs()
  }
  println("行と列の均衡の差(L1距離): " + fmt(gap, 6))
  let means = a.map(fn(r) { r.fold(init=0.0, fn(s, v) { s + v }) / 6.0 })
  println("6構築への平均勝率: " + show_strategy(means))
  println("")
  let rng = Rng::new(2024)
  let counts = [20, 100, 1000]
  for n in counts {
    println("== 1組あたり \{n} 戦で推定した均衡(5回の独立な実験) ==")
    println(
      "         A     B     C     D     E     F   | 誤差の最大 | 最良応答の勝率",
    )
    for r in 0..<5 {
      let est = full_matrix(simulate(rng, upper, n))
      let sol = solve_zero_sum(est)
      let (bv, bi) = best_response(a, sol.row)
      let mut err = 0.0
      for i in 0..<6 {
        for j in 0..<6 {
          let d = (est[i][j] - a[i][j]).abs()
          if d > err {
            err = d
          }
        }
      }
      println(
        "実験\{r + 1}: " + show_strategy(sol.row) + " | " + fmt(err, 3) + "      | " +
        fmt(bv, 3) + " (" + names[bi] + ")",
      )
      if n == 100 && r == 0 {
        println("  (実験1で推定した行列)")
        for i in 0..<6 {
          println(
            "  " + names[i] + " " + est[i].map(fn(x) { fmt(x, 2) }).join(" "),
          )
        }
      }
    }
    println("")
  }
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

