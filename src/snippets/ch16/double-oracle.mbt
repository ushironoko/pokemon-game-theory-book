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
/// 評価したセルを数えながら値を返す行列。評価は高価な計算(DP)の代わり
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
fn main {
  // 構造のある 60×60 の行列: 6体どうしの相性から選出の評価値を作り、選出ごとの差を足す
  // (相性と差は例示のための乱数)
  let rng = Rng::new(20261212UL)
  let mu = Array::makei(6, fn(_) {
    Array::makei(6, fn(_) { rng.next_double() * 2.0 - 1.0 })
  })
  let sel = selections()
  let n = sel.length()
  let a = Array::makei(n, fn(i) {
    Array::makei(n, fn(j) {
      // 先発どうしの相性と、選出した3体どうしの相性の平均を半分ずつの重みで足す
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
  let support = (v : Array[Double]) => v.fold(init=0, fn(c, x) {
    if x > 1.0e-9 {
      c + 1
    } else {
      c
    }
  })
  println("== 全評価(\{n}×\{n}) ==")
  println(
    "評価したセル \{n * n}, 値 " +
    fmt(full.value, 6) +
    ", 台の大きさ 自分 \{support(full.row)} 相手 \{support(full.col)}",
  )
  println("")
  // double oracle 法: 制限ゲームを解き、最良応答を加える
  let oracle = {
    a,
    seen: Array::makei(n, fn(_) { Array::make(n, false) }),
    count: 0,
  }
  let rows = [0]
  let cols = [0]
  println("== double oracle 法 ==")
  println("反復\t行\t列\t制限ゲームの値\t下界\t上界\t評価したセル")
  let mut iter = 0
  let mut final_p : Array[Double] = []
  let mut final_q : Array[Double] = []
  while true {
    iter = iter + 1
    let sub = Array::makei(rows.length(), fn(r) {
      Array::makei(cols.length(), fn(c) { oracle.cell(rows[r], cols[c]) })
    })
    let sol = solve_zero_sum(sub)
    // 制限ゲームの戦略を全体の60次元に広げる(制限ゲームにない選出は確率0)
    let p = Array::make(n, 0.0)
    let q = Array::make(n, 0.0)
    for r in 0..<rows.length() {
      p[rows[r]] = sol.row[r]
    }
    for c in 0..<cols.length() {
      q[cols[c]] = sol.col[c]
    }
    // 自分の最良応答: 全行について (Aq)_i。q が正の列のセルだけを評価する
    let mut upper = -2.0
    let mut br_row = 0
    for i in 0..<n {
      let mut s = 0.0
      for j in 0..<n {
        if q[j] > 0.0 {
          s = s + oracle.cell(i, j) * q[j]
        }
      }
      if s > upper {
        upper = s
        br_row = i
      }
    }
    // 相手の最良応答: 全列について (pᵀA)_j
    let mut lower = 2.0
    let mut br_col = 0
    for j in 0..<n {
      let mut s = 0.0
      for i in 0..<n {
        if p[i] > 0.0 {
          s = s + p[i] * oracle.cell(i, j)
        }
      }
      if s < lower {
        lower = s
        br_col = j
      }
    }
    println(
      "\{iter}\t\{rows.length()}\t\{cols.length()}\t" +
      fmt(sol.value, 6) +
      "\t" +
      fmt(lower, 6) +
      "\t" +
      fmt(upper, 6) +
      "\t\{oracle.count}",
    )
    final_p = p
    final_q = q
    let tol = 1.0e-9
    let mut added = false
    if upper > sol.value + tol && !rows.contains(br_row) {
      rows.push(br_row)
      added = true
    }
    if lower < sol.value - tol && !cols.contains(br_col) {
      cols.push(br_col)
      added = true
    }
    if !added {
      break
    }
  }
  // 検算: 得られた戦略の搾取可能性を全行列で計算する(この計算のセルは数えない)
  let mut best_row = -2.0
  let mut best_col = 2.0
  for i in 0..<n {
    let mut s = 0.0
    for j in 0..<n {
      s = s + a[i][j] * final_q[j]
    }
    if s > best_row {
      best_row = s
    }
  }
  for j in 0..<n {
    let mut s = 0.0
    for i in 0..<n {
      s = s + final_p[i] * a[i][j]
    }
    if s < best_col {
      best_col = s
    }
  }
  println("")
  println("== 全評価との比較 ==")
  println(
    "評価したセル \{oracle.count} / \{n * n} (" +
    fmt(oracle.count.to_double() / (n * n).to_double() * 100.0, 1) +
    "%)",
  )
  println("値の差(double oracle - 全評価) " + fmt(best_row - full.value, 9))
  println("全行列での搾取可能性 " + fmt(best_row - best_col, 9))
}
