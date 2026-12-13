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
/// 相手の混合戦略 q に対する最良応答(期待勝率が最大の構築の添字)
fn best_response(a : Array[Array[Double]], q : Array[Double]) -> Int {
  let n = a.length()
  let mut best = 0
  let mut best_val = -1.0
  for i in 0..<n {
    let mut s = 0.0
    for j in 0..<n {
      s = s + a[i][j] * q[j]
    }
    if s > best_val + 1.0e-12 {
      best = i
      best_val = s
    }
  }
  best
}

///|
/// 最新の自分への最良応答を繰り返す自己対戦。生成した構築の列を返す
fn naive_self_play(a : Array[Array[Double]], start : Int, gens : Int) -> Array[Int] {
  let n = a.length()
  let seq = [start]
  let mut cur = start
  for _ in 0..<gens {
    let latest = Array::make(n, 0.0)
    latest[cur] = 1.0
    cur = best_response(a, latest)
    seq.push(cur)
  }
  seq
}

///|
/// 構築の列の頻度(平均戦略)
fn frequency(seq : Array[Int], n : Int) -> Array[Double] {
  let f = Array::make(n, 0.0)
  for k in seq {
    f[k] = f[k] + 1.0 / seq.length().to_double()
  }
  f
}

///|
fn show(names : Array[String], p : Array[Double]) -> String {
  Array::makei(p.length(), fn(i) { "\{names[i]} \{fmt(p[i], 3)}" }).join(", ")
}

///|
fn main {
  let names = ["A", "B", "C", "D"]
  // 構築どうしの勝率(行の構築の勝率。例示のための値)
  let meta = [
    [0.50, 0.70, 0.30, 0.37],
    [0.30, 0.50, 0.70, 0.44],
    [0.70, 0.30, 0.50, 0.54],
    [0.63, 0.56, 0.46, 0.50],
  ]
  let rps = [[0.50, 0.70, 0.30], [0.30, 0.50, 0.70], [0.70, 0.30, 0.50]]
  println("== 3すくみ(A, B, C)で最新の自分に最良応答し続ける ==")
  let seq3 = naive_self_play(rps, 0, 299)
  println(
    "最初の10世代: " +
    Array::makei(10, fn(k) { names[seq3[k]] }).join(" → "),
  )
  let f3 = frequency(seq3, 3)
  println("300世代の頻度: \{show(names, f3)}")
  println("頻度の搾取可能性: \{fmt(exploitability(rps, f3, f3), 4)}")
  println("")
  println("== 構築 D を加えたメタで同じことをする ==")
  let seq4 = naive_self_play(meta, 0, 299)
  println(
    "最初の10世代: " +
    Array::makei(10, fn(k) { names[seq4[k]] }).join(" → "),
  )
  let f4 = frequency(seq4, 4)
  println("300世代の頻度: \{show(names, f4)}")
  println("頻度の搾取可能性: \{fmt(exploitability(meta, f4, f4), 4)}")
  let eq = solve_zero_sum(meta)
  println("均衡: \{show(names, eq.row)}(値 \{fmt(eq.value, 4)})")
  println("相手側の均衡: \{show(names, eq.col)}")
  println("")
  println("== 仮想自己対戦: 過去の全世代の平均に最良応答する ==")
  let counts = [1.0, 0.0, 0.0, 0.0]
  for t in 1..=10000 {
    let avg = counts.map(fn(c) { c / t.to_double() })
    let b = best_response(meta, avg)
    counts[b] = counts[b] + 1.0
    if t == 10 || t == 100 || t == 1000 || t == 10000 {
      let p = counts.map(fn(c) { c / (t + 1).to_double() })
      println(
        "\{t} 世代: \{show(names, p)} | 搾取可能性 \{fmt(exploitability(meta, p, p), 4)}",
      )
    }
  }
}
