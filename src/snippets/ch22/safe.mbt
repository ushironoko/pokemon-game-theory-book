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
/// 確率 probs に従って添字を1つ選ぶ
fn Rng::choose(self : Rng, probs : Array[Double]) -> Int {
  let u = self.next_double()
  let mut acc = 0.0
  for i in 0..<probs.length() {
    acc = acc + probs[i]
    if u < acc {
      return i
    }
  }
  probs.length() - 1
}


///|
/// 自分の戦略(じしんの確率 p)の、相手の各行動に対する期待勝率
fn col_values(a : Array[Array[Double]], p : Double) -> Array[Double] {
  Array::makei(a[0].length(), fn(j) { p * a[0][j] + (1.0 - p) * a[1][j] })
}

///|
fn min_of(xs : Array[Double]) -> Double {
  xs.fold(init=1.0e300, fn(m, x) { if x < m { x } else { m } })
}

///|
fn dot(xs : Array[Double], ys : Array[Double]) -> Double {
  let mut s = 0.0
  for j in 0..<xs.length() {
    s = s + xs[j] * ys[j]
  }
  s
}

///|
/// 観察した回数に仮の回数1を足して割った相手モデル
fn model_of(counts : Array[Int]) -> Array[Double] {
  let total = counts.fold(init=0, fn(s, c) { s + c + 1 }).to_double()
  counts.map(fn(c) { (c + 1).to_double() / total })
}

///|
/// 1回分の結果
struct Run {
  avg : Double // 1回あたりの期待勝率
  min_budget : Double // 余剰の最小値
  log : Array[(Int, Double, Double)] // (回, 余剰, じしんの確率)
}

///|
/// kind 0: 均衡、1: 相手モデルへの最良応答、2: 安全な搾取
/// opp が None なら最悪の相手(自分の戦略を知って期待勝率が最小の行動を選ぶ)
fn play(
  a : Array[Array[Double]],
  p_star : Double,
  v : Double,
  kind : Int,
  opp : Array[Double]?,
  rounds : Int,
  seed : UInt64,
) -> Run {
  let rng = Rng::new(seed)
  let counts = Array::make(a[0].length(), 0)
  let mut budget = 0.0
  let mut min_budget = 0.0
  let mut total = 0.0
  let log : Array[(Int, Double, Double)] = []
  for t in 1..=rounds {
    let q_hat = model_of(counts)
    let p = match kind {
      0 => p_star
      1 => if dot(col_values(a, 1.0), q_hat) >= dot(col_values(a, 0.0), q_hat) { 1.0 } else { 0.0 }
      _ => {
        // 最悪の勝率が v - 余剰 以上の戦略の中で、モデルどおりの勝率が最大のもの
        let mut best_p = p_star
        let mut best_val = dot(col_values(a, p_star), q_hat)
        for k in 0..=1000 {
          let cand = k.to_double() / 1000.0
          let cv = col_values(a, cand)
          if min_of(cv) >= v - budget {
            let val = dot(cv, q_hat)
            if val > best_val {
              best_p = cand
              best_val = val
            }
          }
        }
        best_p
      }
    }
    let cv = col_values(a, p)
    let j = match opp {
      Some(q) => rng.choose(q)
      None => {
        let mut arg = 0
        for jj in 1..<cv.length() {
          if cv[jj] < cv[arg] {
            arg = jj
          }
        }
        arg
      }
    }
    // 相手の実際の行動に対する、この回の期待勝率(自分の確率化について平均した値)
    total = total + cv[j]
    budget = budget + cv[j] - v
    if budget < min_budget {
      min_budget = budget
    }
    counts[j] = counts[j] + 1
    if [1, 4, 8, 10, 12, 14, 16, 18, 20, 100, rounds].contains(t) {
      log.push((t, budget, p))
    }
  }
  { avg: total / rounds.to_double(), min_budget, log }
}

///|
fn main {
  // 行: じしん, げきりん。列: 居座る, カイリューに交代, ヒードランに交代(例示のための値)
  let a = [[0.80, 0.30, 0.85], [0.40, 0.75, 0.45]]
  let eq = solve_zero_sum(a)
  let p_star = eq.row[0]
  let v = eq.value
  println("== 2×3 の均衡 ==")
  println(
    "自分 (" + fmt(eq.row[0], 4) + ", " + fmt(eq.row[1], 4) + ")  相手 (" +
    eq.col.map(fn(x) { fmt(x, 4) }).join(", ") + ")  値 " + fmt(v, 4),
  )
  let cv = col_values(a, p_star)
  println("均衡の戦略の、相手の行動ごとの期待勝率: " + cv.map(fn(x) { fmt(x, 4) }).join(", "))
  println("")
  let rounds = 2000
  let opps : Array[(String, Array[Double]?)] = [
    ("誤りのある偏った相手", Some([0.55, 0.25, 0.20])),
    ("誤りのない偏った相手", Some([0.70, 0.30, 0.00])),
    ("最悪の相手          ", None),
  ]
  let kinds = ["均衡                ", "相手モデルへの最良応答", "安全な搾取          "]
  println("== 1回あたりの期待勝率 (\{rounds} 回の平均) ==")
  println("戦略                    誤りのある偏った相手  誤りのない偏った相手  最悪の相手")
  for k in 0..<3 {
    let cells = opps.map(fn(o) { fmt(play(a, p_star, v, k, o.1, rounds, 7UL).avg, 4) })
    println(kinds[k] + "  " + cells.join("                "))
  }
  println("")
  println("== 安全な搾取の余剰の最小値 ==")
  for o in opps {
    let r = play(a, p_star, v, 2, o.1, rounds, 7UL)
    println(o.0 + "  " + fmt(r.min_budget, 4))
  }
  println("")
  println("== 安全な搾取の経過 (誤りのある偏った相手) ==")
  println("   回  余剰      じしんの確率")
  let r = play(a, p_star, v, 2, opps[0].1, rounds, 7UL)
  for e in r.log {
    let (t, b, p) = e
    println(t.to_string().pad_start(5, ' ') + "  " + fmt(b, 4).pad_start(8, ' ') + "  " + fmt(p, 3))
  }
}
