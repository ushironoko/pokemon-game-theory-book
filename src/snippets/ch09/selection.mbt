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
/// 利得行列 a の均衡をシンプレックス法で求める(6章の方法)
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
/// 4体から先発1体と控え1体を選ぶ組(先発の順、控えは添字の順)
fn selections() -> Array[(Int, Int)] {
  let out : Array[(Int, Int)] = []
  for lead in 0..<4 {
    for back in 0..<4 {
      if back != lead {
        out.push((lead, back))
      }
    }
  }
  out
}

///|
/// 勝ち抜きのモデルで、選出 (l, b) が選出 (l2, b2) に勝つ確率を計算する。
/// w[x][y] は自分の x が相手の y との対面に勝つ確率。
/// 勝ち残ったポケモンは HP が減っているので、次の対面の勝率に d を掛ける
fn battle(
  w : Array[Array[Double]],
  d : Double,
  l : Int,
  b : Int,
  l2 : Int,
  b2 : Int,
) -> Double {
  let x = w[l][l2]
  // 先発どうしで自分が勝った場合: HP の減った自分の先発が相手の控えと戦う
  let y = d * w[l][b2]
  let after_win = y + (1.0 - y) * (1.0 - d * (1.0 - w[b][b2]))
  // 先発どうしで自分が負けた場合: 自分の控えが HP の減った相手の先発と戦い、
  // 勝てば HP の減った状態で相手の控えと戦う
  let z = 1.0 - d * (1.0 - w[b][l2])
  let after_loss = z * d * w[b][b2]
  x * after_win + (1.0 - x) * after_loss
}

///|
/// 選出の利得行列を作る
fn payoff_matrix(w : Array[Array[Double]], d : Double) -> Array[Array[Double]] {
  let sel = selections()
  sel.map(fn(r) { sel.map(fn(c) { battle(w, d, r.0, r.1, c.0, c.1) }) })
}

///|
/// 混合戦略 p が保証する勝率(相手の純粋戦略に対する最小値)
fn guarantee(a : Array[Array[Double]], p : Array[Double]) -> Double {
  let mut worst = 1.0
  for j in 0..<a[0].length() {
    let mut s = 0.0
    for i in 0..<a.length() {
      s = s + p[i] * a[i][j]
    }
    if s < worst {
      worst = s
    }
  }
  worst
}

///|
/// 選出の混合戦略から、各ポケモンの選出率(lead=false)か先発率(lead=true)を計算する
fn marginal(p : Array[Double], k : Int, lead : Bool) -> Double {
  let sel = selections()
  let mut s = 0.0
  for i in 0..<sel.length() {
    if sel[i].0 == k || (!lead && sel[i].1 == k) {
      s = s + p[i]
    }
  }
  s
}

///|
fn print_marginals(names : Array[String], p : Array[Double]) -> Unit {
  for k in 0..<4 {
    let picked = marginal(p, k, false)
    let lead = marginal(p, k, true)
    println("\{names[k]}: 選出率 \{fmt(picked, 3)} / 先発率 \{fmt(lead, 3)}")
  }
}

///|
fn print_support(names : Array[String], p : Array[Double]) -> Unit {
  let sel = selections()
  for i in 0..<sel.length() {
    if p[i] > 1.0e-9 {
      println("\{i}: 先発 \{names[sel[i].0]} / 控え \{names[sel[i].1]}  \{fmt(p[i], 3)}")
    }
  }
}

///|
/// 先発率と「控えになる率」だけから選出の確率を作り直す。
/// 先発を先発率で選び、控えを残りの3体から控えになる率に比例して選ぶ
fn rebuild_from_marginals(p : Array[Double]) -> Array[Double] {
  let sel = selections()
  let lead = Array::makei(4, fn(k) { marginal(p, k, true) })
  let back = Array::makei(4, fn(k) { marginal(p, k, false) - lead[k] })
  sel.map(fn(s) {
    let mut den = 0.0
    for k in 0..<4 {
      if k != s.0 {
        den = den + back[k]
      }
    }
    if den > 0.0 {
      lead[s.0] * back[s.1] / den
    } else {
      0.0
    }
  })
}

///|
fn main {
  let mine = ["ガブリアス", "サーフゴー", "カイリュー", "ドドゲザン"]
  let theirs = ["ミミッキュ", "ギャラドス", "バンギラス", "ブリジュラス"]
  // 対面ごとの自分の勝率(例示のための値)。行: 自分、列: 相手
  let w = [
    [0.35, 0.50, 0.75, 0.60],
    [0.70, 0.50, 0.40, 0.55],
    [0.40, 0.60, 0.35, 0.45],
    [0.75, 0.45, 0.55, 0.50],
  ]
  let a = payoff_matrix(w, 0.7)
  let n = a.length()
  println("== 選出の利得行列(行: 自分の選出、列: 相手の選出。添字は列挙の順) ==")
  let header = Array::makei(n, fn(j) { if j < 10 { "   \{j}" } else { "  \{j}" } })
  println("    \{header.join(" ")}")
  for i in 0..<n {
    let cells = a[i].map(fn(v) { fmt(v, 2) })
    let label = if i < 10 { " \{i}" } else { "\{i}" }
    println("\{label}: \{cells.join(" ")}")
  }
  let sol = solve_zero_sum(a)
  println("")
  println("== 均衡 ==")
  println("ゲームの値(自分の勝率): \{fmt(sol.value, 4)}")
  println("-- 自分の選出の確率 --")
  print_support(mine, sol.row)
  println("-- 相手の選出の確率 --")
  print_support(theirs, sol.col)
  println("")
  println("== 選出率と先発率(周辺確率) ==")
  println("-- 自分 --")
  print_marginals(mine, sol.row)
  println("-- 相手 --")
  print_marginals(theirs, sol.col)
  println("")
  println("== 保証される勝率の比較 ==")
  let sel = selections()
  let mut best = -1.0
  let mut best_i = 0
  for i in 0..<n {
    let pure = Array::makei(n, fn(k) { if k == i { 1.0 } else { 0.0 } })
    let g = guarantee(a, pure)
    if g > best {
      best = g
      best_i = i
    }
  }
  println("1つの選出に決める(最良は \{best_i}: 先発 \{mine[sel[best_i].0]} / 控え \{mine[sel[best_i].1]}): \{fmt(best, 4)}")
  println("均衡の混合戦略: \{fmt(guarantee(a, sol.row), 4)}")
  let rebuilt = rebuild_from_marginals(sol.row)
  println("先発率と控えになる率だけから作り直した戦略: \{fmt(guarantee(a, rebuilt), 4)}")
  println("-- 作り直した戦略の選出の確率 --")
  print_support(mine, rebuilt)
  println("-- 作り直した戦略の選出率と先発率 --")
  print_marginals(mine, rebuilt)
  println("")
  println("== 同じ構築どうし(自分の4体どうし) ==")
  // 自分の4体どうしの対面の勝率(例示のための値)。w_self[x][y] + w_self[y][x] = 1
  let w_self = [
    [0.50, 0.65, 0.40, 0.60],
    [0.35, 0.50, 0.65, 0.35],
    [0.60, 0.35, 0.50, 0.55],
    [0.40, 0.65, 0.45, 0.50],
  ]
  let m = payoff_matrix(w_self, 0.7)
  let mut gap = 0.0
  for i in 0..<n {
    for j in 0..<n {
      let e = (m[i][j] + m[j][i] - 1.0).abs()
      if e > gap {
        gap = e
      }
    }
  }
  println("A[i][j] + A[j][i] と 1 の差の最大: \{fmt(gap, 12)}")
  let mirror = solve_zero_sum(m)
  println("ゲームの値: \{fmt(mirror.value, 4)}")
  print_support(mine, mirror.row)
  let mut best_m = -1.0
  for i in 0..<n {
    let pure = Array::makei(n, fn(k) { if k == i { 1.0 } else { 0.0 } })
    let g = guarantee(m, pure)
    if g > best_m {
      best_m = g
    }
  }
  println("1つの選出に決めた場合の最良の保証: \{fmt(best_m, 4)}")
}
