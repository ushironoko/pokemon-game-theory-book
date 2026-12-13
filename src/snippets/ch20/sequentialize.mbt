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
/// 交互手番のゲーム木の節点
enum Node {
  Leaf(Double)
  Max(Array[(String, Node)])
  Min(Array[(String, Node)])
}

///|
/// ミニマックス探索: Max の節点は子の最大、Min の節点は子の最小をとる
fn minimax(node : Node) -> Double {
  match node {
    Leaf(v) => v
    Max(children) => {
      let mut best = -1.0e300
      for c in children {
        let v = minimax(c.1)
        if v > best {
          best = v
        }
      }
      best
    }
    Min(children) => {
      let mut best = 1.0e300
      for c in children {
        let v = minimax(c.1)
        if v < best {
          best = v
        }
      }
      best
    }
  }
}

///|
/// 自分が先に選び、相手は自分の行動を見てから選ぶ木
fn me_first(a : Array[Array[Double]], rows : Array[String], cols : Array[String]) -> Node {
  Max(
    Array::makei(rows.length(), fn(i) {
      (rows[i], Min(Array::makei(cols.length(), fn(j) { (cols[j], Leaf(a[i][j])) })))
    }),
  )
}

///|
/// 相手が先に選び、自分は相手の行動を見てから選ぶ木
fn opp_first(a : Array[Array[Double]], rows : Array[String], cols : Array[String]) -> Node {
  Min(
    Array::makei(cols.length(), fn(j) {
      (cols[j], Max(Array::makei(rows.length(), fn(i) { (rows[i], Leaf(a[i][j])) })))
    }),
  )
}

///|
/// 根の子ごとの値を表示し、根の値を返す
fn report(title : String, root : Node) -> Double {
  println(title)
  match root {
    Max(children) | Min(children) =>
      for c in children {
        println("  \{c.0} を選ぶと、その先の値 \{fmt(minimax(c.1), 4)}")
      }
    Leaf(_) => ()
  }
  let v = minimax(root)
  println("  根の値: \{fmt(v, 4)}")
  v
}

///|
fn analyze(a : Array[Array[Double]], rows : Array[String], cols : Array[String]) -> Unit {
  let lower = report(
    "[自分が先に選び、相手は見てから選ぶ]",
    me_first(a, rows, cols),
  )
  let upper = report(
    "[相手が先に選び、自分は見てから選ぶ]",
    opp_first(a, rows, cols),
  )
  let sol = solve_zero_sum(a)
  println("[同時手番: 混合戦略の均衡]")
  let ps = Array::makei(rows.length(), fn(i) { "\{rows[i]} \{fmt(sol.row[i], 4)}" })
  println("  自分の均衡: " + ps.join(", "))
  let qs = Array::makei(cols.length(), fn(j) { "\{cols[j]} \{fmt(sol.col[j], 4)}" })
  println("  相手の均衡: " + qs.join(", "))
  println("  値: \{fmt(sol.value, 4)}")
  println(
    "  下界 \{fmt(lower, 4)} <= 値 \{fmt(sol.value, 4)} <= 上界 \{fmt(upper, 4)}",
  )
  // 均衡の確率で選んでも、相手が実際の行動を見てから選べる場合
  let mut seen = 0.0
  let mut hidden = 1.0e300
  for i in 0..<rows.length() {
    let mut mn = 1.0e300
    for j in 0..<cols.length() {
      if a[i][j] < mn {
        mn = a[i][j]
      }
    }
    seen = seen + sol.row[i] * mn
  }
  for j in 0..<cols.length() {
    let mut s = 0.0
    for i in 0..<rows.length() {
      s = s + sol.row[i] * a[i][j]
    }
    if s < hidden {
      hidden = s
    }
  }
  println(
    "  均衡の確率で選び、相手が実際の行動を見てから選ぶ場合の勝率: \{fmt(seen, 4)}",
  )
  println(
    "  均衡の確率で選び、相手が確率だけを知っている場合の勝率: \{fmt(hidden, 4)}",
  )
}

///|
fn main {
  // 交代読みの利得行列(自分の勝率、例示のための値)
  let cols = ["居座る", "交代"]
  println("== 2×2 の交代読み ==")
  analyze([[0.80, 0.30], [0.40, 0.75]], ["じしん", "げきりん"], cols)
  println("")
  println("== つるぎのまい を加えた 3×2 ==")
  analyze(
    [[0.80, 0.30], [0.40, 0.75], [0.55, 0.50]],
    ["じしん", "げきりん", "つるぎのまい"],
    cols,
  )
}
