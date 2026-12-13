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
/// 利得行列 a の均衡をシンプレックス法で求める(plans/lib/game_lib.mbt と同じもの)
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
/// 6体から先発1体と控え2体を選ぶ組(先発, 控え, 控え)。控えの順序は区別しない
fn selections() -> Array[Array[Int]] {
  let out : Array[Array[Int]] = []
  for lead in 0..<6 {
    for b1 in 0..<6 {
      for b2 in (b1 + 1)..<6 {
        if b1 != lead && b2 != lead {
          out.push([lead, b1, b2])
        }
      }
    }
  }
  out
}

///|
/// 1回の試行の結果(勝ち +1、負け -1)の平均。勝つ確率は (1 + 評価値) / 2 とする
fn mc_estimate(mean : Double, trials : Int, seed : UInt64) -> Double {
  let rng = Rng::new(seed)
  let mut s = 0.0
  for _ in 0..<trials {
    s = s + (if rng.next_double() < (1.0 + mean) / 2.0 { 1.0 } else { -1.0 })
  }
  s / trials.to_double()
}

///|
/// スコアの上位 ceil(n × quantile) 個の添字を、元の順に並べて返す(同点は前の添字を優先)
fn retain_top(scores : Array[Double], quantile : Double) -> Array[Int] {
  let n = scores.length()
  let keep = (n.to_double() * quantile).ceil().to_int()
  let picked = Array::make(n, false)
  for _ in 0..<keep {
    let mut best = -1
    for i in 0..<n {
      if !picked[i] && (best < 0 || scores[i] > scores[best]) {
        best = i
      }
    }
    picked[best] = true
  }
  let out : Array[Int] = []
  for i in 0..<n {
    if picked[i] {
      out.push(i)
    }
  }
  out
}

///|
/// 精密な評価(DP の代わり)。評価したセルを数える
struct Oracle {
  a : Array[Array[Double]]
  seen : Array[Array[Bool]]
  mut count : Int
}

///|
fn Oracle::cell(self : Oracle, i : Int, j : Int) -> Double {
  if !self.seen[i][j] {
    self.seen[i][j] = true
    self.count = self.count + 1
  }
  self.a[i][j]
}

///|
/// 行の集合 rows・列の集合 cols に限った制限ゲームを解き、全体の行列での最良応答を調べる。
/// 戻り値は (制限ゲームの値, 制限ゲームの中の搾取可能性, 全体での上界, 全体での下界, 自分の最良応答, 相手の最良応答)
fn restricted(
  o : Oracle,
  rows : Array[Int],
  cols : Array[Int],
) -> (Double, Double, Double, Double, Int, Int) {
  let n = o.a.length()
  let sub = Array::makei(rows.length(), fn(r) {
    Array::makei(cols.length(), fn(c) { o.cell(rows[r], cols[c]) })
  })
  let sol = solve_zero_sum(sub)
  // 制限ゲームの中だけで測った搾取可能性
  let mut in_up = -2.0
  for r in 0..<rows.length() {
    let mut s = 0.0
    for c in 0..<cols.length() {
      s = s + sub[r][c] * sol.col[c]
    }
    if s > in_up {
      in_up = s
    }
  }
  let mut in_lo = 2.0
  for c in 0..<cols.length() {
    let mut s = 0.0
    for r in 0..<rows.length() {
      s = s + sol.row[r] * sub[r][c]
    }
    if s < in_lo {
      in_lo = s
    }
  }
  // 全体の行列での最良応答(確率が正の行・列のセルだけを評価する)
  let mut upper = -2.0
  let mut br_row = 0
  for i in 0..<n {
    let mut s = 0.0
    for c in 0..<cols.length() {
      if sol.col[c] > 0.0 {
        s = s + o.cell(i, cols[c]) * sol.col[c]
      }
    }
    if s > upper {
      upper = s
      br_row = i
    }
  }
  let mut lower = 2.0
  let mut br_col = 0
  for j in 0..<n {
    let mut s = 0.0
    for r in 0..<rows.length() {
      if sol.row[r] > 0.0 {
        s = s + sol.row[r] * o.cell(rows[r], j)
      }
    }
    if s < lower {
      lower = s
      br_col = j
    }
  }
  (sol.value, in_up - in_lo, upper, lower, br_row, br_col)
}

///|
fn main {
  // double-oracle と同じ 60×60 の行列(相性と選出ごとの差は例示のための乱数)
  let rng = Rng::new(20261212UL)
  let mu = Array::makei(6, fn(_) {
    Array::makei(6, fn(_) { rng.next_double() * 2.0 - 1.0 })
  })
  let sel = selections()
  let n = sel.length()
  let a = Array::makei(n, fn(i) {
    Array::makei(n, fn(j) {
      let mut s = 0.0
      for x in sel[i] {
        for y in sel[j] {
          s = s + mu[x][y]
        }
      }
      0.5 * mu[sel[i][0]][sel[j][0]] +
      0.5 * s / 9.0 +
      0.1 * (rng.next_double() * 2.0 - 1.0)
    })
  })
  let full = solve_zero_sum(a)
  let sup_r : Array[Int] = []
  let sup_c : Array[Int] = []
  for i in 0..<n {
    if full.row[i] > 1.0e-9 {
      sup_r.push(i)
    }
    if full.col[i] > 1.0e-9 {
      sup_c.push(i)
    }
  }
  println("全評価の値 " + fmt(full.value, 6) + "(台の大きさ 自分 \{sup_r.length()} 相手 \{sup_c.length()})")
  let table1 : Array[String] = []
  let table2 : Array[String] = []
  for trials in [32, 100, 1000] {
    // 粗い評価: セルごとに seed = 42 XOR セルの番号 の乱数でロールアウトを平均する
    let screen = Array::makei(n, fn(i) {
      Array::makei(n, fn(j) {
        mc_estimate(a[i][j], trials, 42UL ^ (i * n + j).to_uint64())
      })
    })
    // 粗い行列の均衡で重みを付けたスコア(相手の列は符号を反転する)
    let s_sol = solve_zero_sum(screen)
    let row_score = Array::makei(n, fn(i) {
      let mut s = 0.0
      for j in 0..<n {
        s = s + s_sol.col[j] * screen[i][j]
      }
      s
    })
    let col_score = Array::makei(n, fn(j) {
      let mut s = 0.0
      for i in 0..<n {
        s = s + s_sol.row[i] * screen[i][j]
      }
      -s
    })
    let rows = retain_top(row_score, 0.3)
    let cols = retain_top(col_score, 0.3)
    let kept_r = sup_r.fold(init=0, fn(c, i) { if rows.contains(i) { c + 1 } else { c } })
    let kept_c = sup_c.fold(init=0, fn(c, j) { if cols.contains(j) { c + 1 } else { c } })
    let o = { a, seen: Array::makei(n, fn(_) { Array::make(n, false) }), count: 0 }
    let (v_sub, in_expl, upper, lower, _, _) = restricted(o, rows, cols)
    table1.push(
      "\{trials}\t行 \{kept_r}/\{sup_r.length()} 列 \{kept_c}/\{sup_c.length()}\t" +
      fmt(v_sub, 6) +
      "\t" +
      fmt(in_expl, 6) +
      "\t" +
      fmt(upper - lower, 6),
    )
    // 修正: 全体での最良応答を足しながら解き直す(double oracle と同じ手順)
    let mut iters = 0
    let mut v_fix = v_sub
    while true {
      let (v, _, up, lo, br_r, br_c) = restricted(o, rows, cols)
      v_fix = v
      let mut changed = false
      if up > v + 1.0e-9 && !rows.contains(br_r) {
        rows.push(br_r)
        changed = true
      }
      if lo < v - 1.0e-9 && !cols.contains(br_c) {
        cols.push(br_c)
        changed = true
      }
      if !changed {
        break
      }
      iters = iters + 1
    }
    table2.push(
      "\{trials}\t\{iters}\t\{rows.length()}×\{cols.length()}\t" +
      fmt(v_fix, 6) +
      "\t\{o.count}",
    )
  }
  println("")
  println("== スクリーニング(上位30%の18×18を精密に評価) ==")
  println("試行回数\t台を残せた数\t部分行列の値\t部分行列での搾取可能性\t全体での搾取可能性")
  for line in table1 {
    println(line)
  }
  println("")
  println("== 最良応答を足して修正した結果 ==")
  println("試行回数\t修正の反復\t修正後の行列\t修正後の値\t精密に評価したセル")
  for line in table2 {
    println(line)
  }
}
