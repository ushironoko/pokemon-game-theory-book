///|
fn main {
  // 行: 自分の結合行動(ガブリアスの対象, ガオガエンの対象)
  let rows = [
    "サーフゴーに集中", "ピクシーに集中", "分担(ガブ→ピ, ガオ→サ)", "逆の分担(ガブ→サ, ガオ→ピ)",
  ]
  // 列: 相手の結合行動(サーフゴー, ピクシー)
  let cols = ["まもる,まもる", "まもる,攻撃", "攻撃,まもる", "攻撃,攻撃"]
  // セルは自分の勝率(例示のための値)
  let a : Array[Array[Double]] = [
    [0.55, 0.20, 0.80, 0.60],
    [0.55, 0.75, 0.20, 0.50],
    [0.55, 0.40, 0.50, 0.80],
    [0.55, 0.40, 0.45, 0.70],
  ]
  println("== 利得行列(自分の勝率、例示のための値) ==")
  println("列: " + cols.join(" | "))
  for i in 0..<4 {
    println(rows[i] + ": " + a[i].map(fn(x) { fmt(x, 2) }).join(" "))
  }
  println("")
  println("== 支配の確認 ==")
  for i in 0..<4 {
    for k in 0..<4 {
      if i != k {
        let mut ge = true
        let mut gt = false
        for j in 0..<4 {
          if a[k][j] < a[i][j] {
            ge = false
          }
          if a[k][j] > a[i][j] {
            gt = true
          }
        }
        if ge && gt {
          println("「" + rows[i] + "」は「" + rows[k] + "」に弱支配される")
        }
      }
    }
  }
  println("")
  println("== 結合行動の均衡 ==")
  let sol = solve_zero_sum(a)
  println("ゲームの値: " + fmt(sol.value, 4))
  for i in 0..<4 {
    println("自分 " + rows[i] + ": " + fmt(sol.row[i], 4))
  }
  for j in 0..<4 {
    println("相手 " + cols[j] + ": " + fmt(sol.col[j], 4))
  }
  // 1体ごとの対象の確率(周辺確率)
  let gab_sur = sol.row[0] + sol.row[3]
  let gao_sur = sol.row[0] + sol.row[2]
  println(
    "ガブリアスがサーフゴーを狙う確率: " + fmt(gab_sur, 4) + "、ガオガエン: " + fmt(gao_sur, 4),
  )
  println("")
  println("== 2体が独立に対象を選ぶ場合 ==")
  // x: ガブリアスがサーフゴーを狙う確率、y: ガオガエンがサーフゴーを狙う確率
  let mut best = -1.0
  let mut bx = 0.0
  let mut by = 0.0
  for xi in 0..=100 {
    for yi in 0..=100 {
      let x = xi.to_double() / 100.0
      let y = yi.to_double() / 100.0
      let p = [x * y, (1.0 - x) * (1.0 - y), (1.0 - x) * y, x * (1.0 - y)]
      let g = guarantee(a, p)
      if g > best {
        best = g
        bx = x
        by = y
      }
    }
  }
  println(
    "0.01刻みの格子: ガブリアス→サーフゴー " + fmt(bx, 2) + "、ガオガエン→サーフゴー " + fmt(
      by, 2,
    ) + "、保証 " + fmt(best, 4),
  )
  // 格子の最良点の周り(前後0.01)を0.0001刻みで探し直す
  let cx = bx
  let cy = by
  for xi in -100..=100 {
    for yi in -100..=100 {
      let x = cx + xi.to_double() / 10000.0
      let y = cy + yi.to_double() / 10000.0
      if x >= 0.0 && x <= 1.0 && y >= 0.0 && y <= 1.0 {
        let p = [x * y, (1.0 - x) * (1.0 - y), (1.0 - x) * y, x * (1.0 - y)]
        let g = guarantee(a, p)
        if g > best {
          best = g
          bx = x
          by = y
        }
      }
    }
  }
  println(
    "最も良い独立な選び方: ガブリアス→サーフゴー " + fmt(bx, 2) + "、ガオガエン→サーフゴー " + fmt(
      by, 2,
    ),
  )
  println("保証できる勝率: " + fmt(best, 4))
  println("均衡との差: " + fmt(sol.value - best, 4))
  let same = [
    gab_sur * gao_sur,
    (1.0 - gab_sur) * (1.0 - gao_sur),
    (1.0 - gab_sur) * gao_sur,
    gab_sur * (1.0 - gao_sur),
  ]
  println(
    "均衡の周辺確率のまま独立に選んだ場合の保証: " + fmt(guarantee(a, same), 4),
  )
  println("")
  println("== 決まった選び方の保証 ==")
  for i in 0..<4 {
    let mut lo = a[i][0]
    for j in 1..<4 {
      if a[i][j] < lo {
        lo = a[i][j]
      }
    }
    println(rows[i] + " だけを選ぶ: " + fmt(lo, 2))
  }
  println(
    "相手が2体とも攻撃するときの最良応答: " + rows[best_reply(a, 3)],
  )
}

///|
/// 混合戦略 p で、相手が何を選んでも得られる勝率(列ごとの期待勝率の最小値)
fn guarantee(a : Array[Array[Double]], p : Array[Double]) -> Double {
  let mut lo = 1.0e300
  for j in 0..<a[0].length() {
    let mut s = 0.0
    for i in 0..<a.length() {
      s = s + p[i] * a[i][j]
    }
    if s < lo {
      lo = s
    }
  }
  lo
}

///|
/// 列 j に対する最良応答の行
fn best_reply(a : Array[Array[Double]], j : Int) -> Int {
  let mut b = 0
  for i in 1..<a.length() {
    if a[i][j] > a[b][j] {
      b = i
    }
  }
  b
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
