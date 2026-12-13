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
/// 自分の混合戦略 p に対する、相手の各行動での自分の期待勝率 (pᵀA)_j
fn col_payoffs(a : Array[Array[Double]], p : Array[Double]) -> Array[Double] {
  Array::makei(a[0].length(), fn(j) {
    let mut s = 0.0
    for i in 0..<a.length() {
      s = s + p[i] * a[i][j]
    }
    s
  })
}

///|
fn main {
  // 行: じしん, げきりん / 列: 居座る, 交代。セルは自分の勝率(例示のための値)
  let a_plain = [[0.80, 0.30], [0.40, 0.75]]
  let a_sash = [[0.60, 0.30], [0.40, 0.75]]
  let names = ["タスキなし", "タスキ"]
  let mats = [a_plain, a_sash]
  println("== 型を知っている場合(完備情報) ==")
  let known = Array::make(2, 0.0)
  for t in 0..<2 {
    let sol = solve_zero_sum(mats[t])
    known[t] = sol.value
    println(
      "\{names[t]}: じしん \{fmt(sol.row[0], 3)}, 居座る \{fmt(sol.col[0], 3)}, 値 \{fmt(sol.value, 4)}",
    )
  }
  // μ = Pr(タスキ)。相手の純粋戦略は (タスキのときの行動, タスキなしのときの行動) の4通り
  for mu in [0.3, 0.375, 0.6, 0.8] {
    let b = Array::makei(2, fn(i) {
      Array::makei(4, fn(c) {
        let a_t = c / 2
        let a_n = c % 2
        mu * a_sash[i][a_t] + (1.0 - mu) * a_plain[i][a_n]
      })
    })
    let sol = solve_zero_sum(b)
    let q_sash = sol.col[0] + sol.col[1]
    let q_plain = sol.col[0] + sol.col[2]
    println("")
    println("== 型を知らない場合(ベイジアンゲーム) μ = \{fmt(mu, 3)} ==")
    println("自分: じしん \{fmt(sol.row[0], 3)}, げきりん \{fmt(sol.row[1], 3)}")
    println(
      "相手: タスキの型は居座る \{fmt(q_sash, 3)}, タスキなしの型は居座る \{fmt(q_plain, 3)}",
    )
    let qs = [q_plain, q_sash]
    for t in 0..<2 {
      let u = col_payoffs(mats[t], sol.row)
      println(
        "  \{names[t]}の型から見た自分の期待勝率: 居座る \{fmt(u[0], 4)}, 交代 \{fmt(u[1], 4)} (この型の居座る確率 \{fmt(qs[t], 3)})",
      )
    }
    let informed = mu * known[1] + (1.0 - mu) * known[0]
    println(
      "ゲームの値 \{fmt(sol.value, 4)}, 型を知っている場合の期待値 \{fmt(informed, 4)}, 差 \{fmt(informed - sol.value, 4)}",
    )
    let stay = mu * q_sash + (1.0 - mu) * q_plain
    let post_stay = mu * q_sash / stay
    let post_switch = mu * (1.0 - q_sash) / (1.0 - stay)
    println(
      "居座るを見た後の μ \{fmt(post_stay, 3)}, 交代を見た後の μ \{fmt(post_switch, 3)}",
    )
  }
}
