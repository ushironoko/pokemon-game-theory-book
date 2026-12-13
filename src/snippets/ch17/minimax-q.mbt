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

///|
/// 状態 s の行列 M(s) を作る。セルの値が負なら s2 への遷移で、その値は gamma * v(s2)
fn stage(
  term : Array[Array[Array[Double]]],
  s : Int,
  v_next : Double,
  gamma : Double,
) -> Array[Array[Double]] {
  Array::makei(2, fn(i) {
    Array::makei(2, fn(j) {
      if term[s][i][j] < 0.0 {
        gamma * v_next
      } else {
        term[s][i][j]
      }
    })
  })
}

///|
/// 自分の方策 pi(状態ごとのじしんの確率)を固定し、相手が最良応答したときの勝率
fn worst_value(term : Array[Array[Array[Double]]], pi : Array[Double]) -> Double {
  let mut w2 = 1.0
  for j in 0..<2 {
    let s = pi[1] * term[1][0][j] + (1.0 - pi[1]) * term[1][1][j]
    if s < w2 {
      w2 = s
    }
  }
  let m1 = stage(term, 0, w2, 1.0)
  let mut w1 = 1.0
  for j in 0..<2 {
    let s = pi[0] * m1[0][j] + (1.0 - pi[0]) * m1[1][j]
    if s < w1 {
      w1 = s
    }
  }
  w1
}

///|
fn main {
  // 終局のセルは自分が勝つ確率(例示のための値)。-1.0 は s2 への遷移を表す
  // s1: ガブリアス対サーフゴー(控えにカイリュー)
  // s2: じしんの間にカイリューが出てきた局面(控えにサーフゴー)
  // 行: じしん, げきりん / 列: 居座る, 交代
  let term = [[[0.80, -1.0], [0.40, 0.75]], [[0.10, 0.80], [0.34, 0.20]]]
  let gamma = 1.0
  println("== 動的計画法(Shapley の再帰を繰り返す) ==")
  let v = [0.0, 0.0]
  for k in 1..=3 {
    let sol1 = solve_zero_sum(stage(term, 0, v[1], gamma))
    let sol2 = solve_zero_sum(stage(term, 1, v[1], gamma))
    v[0] = sol1.value
    v[1] = sol2.value
    println(
      "反復 \{k}: v(s1) = \{fmt(v[0], 4)}, v(s2) = \{fmt(v[1], 4)}",
    )
  }
  let eq1 = solve_zero_sum(stage(term, 0, v[1], gamma))
  let eq2 = solve_zero_sum(stage(term, 1, v[1], gamma))
  println(
    "均衡 s1: じしん \{fmt(eq1.row[0], 4)}, 相手の居座る \{fmt(eq1.col[0], 4)}",
  )
  println(
    "均衡 s2: じしん \{fmt(eq2.row[0], 4)}, 相手の居座る \{fmt(eq2.col[0], 4)}",
  )
  println("")
  println("== ミニマックス Q 学習(両者とも一様に行動を選んで試す) ==")
  let rng = Rng::new(2026)
  // q[s][i][j]: 状態 s で自分が i、相手が j を選んだときの行動価値
  let q = Array::makei(2, fn(_) { Array::makei(2, fn(_) { [0.5, 0.5] }) })
  let n = Array::makei(2, fn(_) { Array::makei(2, fn(_) { [0, 0] }) })
  // 比較: 相手を環境の一部とみなす Q 学習。qs[s][i]
  let qs = Array::makei(2, fn(_) { [0.5, 0.5] })
  let ns = Array::makei(2, fn(_) { [0, 0] })
  for ep in 1..=100000 {
    let mut s = 0
    while true {
      let i = if rng.next_double() < 0.5 { 0 } else { 1 }
      let j = if rng.next_double() < 0.5 { 0 } else { 1 }
      let to_s2 = term[s][i][j] < 0.0
      // 報酬: 終局で勝てば1、負ければ0。遷移するときは0
      let r = if to_s2 {
        0.0
      } else if rng.next_double() < term[s][i][j] {
        1.0
      } else {
        0.0
      }
      // ミニマックス Q 学習: 次の状態の値は行列ゲーム Q(s2, ., .) の値
      let v_next = if to_s2 { solve_zero_sum(q[1]).value } else { 0.0 }
      n[s][i][j] += 1
      let alpha = 1.0 / n[s][i][j].to_double()
      q[s][i][j] = q[s][i][j] + alpha * (r + gamma * v_next - q[s][i][j])
      // Q 学習: 次の状態の値は自分の行動についての max
      let max_next = if to_s2 {
        if qs[1][0] > qs[1][1] {
          qs[1][0]
        } else {
          qs[1][1]
        }
      } else {
        0.0
      }
      ns[s][i] += 1
      let alpha2 = 1.0 / ns[s][i].to_double()
      qs[s][i] = qs[s][i] + alpha2 * (r + gamma * max_next - qs[s][i])
      if !to_s2 {
        break
      }
      s = 1
    }
    if ep == 100 || ep == 1000 || ep == 10000 || ep == 100000 {
      let a1 = solve_zero_sum(q[0])
      let a2 = solve_zero_sum(q[1])
      println(
        "\{ep} 回: V(s1) = \{fmt(a1.value, 4)}, じしん \{fmt(a1.row[0], 4)} | V(s2) = \{fmt(a2.value, 4)}, じしん \{fmt(a2.row[0], 4)}",
      )
    }
  }
  println("")
  println("== Q 学習(一様に選ぶ相手を環境の一部とみなす) ==")
  println(
    "s1: Q(じしん) = \{fmt(qs[0][0], 4)}, Q(げきりん) = \{fmt(qs[0][1], 4)}",
  )
  println(
    "s2: Q(じしん) = \{fmt(qs[1][0], 4)}, Q(げきりん) = \{fmt(qs[1][1], 4)}",
  )
  println("")
  println("== 相手が最良応答したときの勝率(s1 から) ==")
  let pi_mq = [solve_zero_sum(q[0]).row[0], solve_zero_sum(q[1]).row[0]]
  let pi_q = [
    if qs[0][0] >= qs[0][1] { 1.0 } else { 0.0 },
    if qs[1][0] >= qs[1][1] { 1.0 } else { 0.0 },
  ]
  println("ミニマックス Q 学習の方策: \{fmt(worst_value(term, pi_mq), 4)}")
  println("Q 学習の方策(じしんの確率 s1: \{fmt(pi_q[0], 0)}, s2: \{fmt(pi_q[1], 0)}): \{fmt(worst_value(term, pi_q), 4)}")
  println("動的計画法の均衡: \{fmt(worst_value(term, [eq1.row[0], eq2.row[0]]), 4)}")
}
