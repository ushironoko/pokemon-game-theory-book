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
/// 結合分布 z(行動の組の確率)について、推薦された行動から1人だけ外れたときに
/// 増やせる条件付き期待利得の最大値を、自分と相手のそれぞれについて返す。
/// どちらも0以下なら z は相関均衡
fn max_gain(
  a : Array[Array[Double]],
  b : Array[Array[Double]],
  z : Array[Array[Double]],
) -> (Double, Double) {
  let mut g1 = -1.0e300
  let mut g2 = -1.0e300
  for i in 0..<2 {
    // 自分に i が推薦されたとき(その確率が正のときだけ調べる)
    let pr = z[i][0] + z[i][1]
    if pr > 1.0e-12 {
      for k in 0..<2 {
        if k != i {
          let mut s = 0.0
          for j in 0..<2 {
            s = s + z[i][j] * (a[k][j] - a[i][j])
          }
          if s / pr > g1 {
            g1 = s / pr
          }
        }
      }
    }
  }
  for j in 0..<2 {
    let pr = z[0][j] + z[1][j]
    if pr > 1.0e-12 {
      for k in 0..<2 {
        if k != j {
          let mut s = 0.0
          for i in 0..<2 {
            s = s + z[i][j] * (b[i][k] - b[i][j])
          }
          if s / pr > g2 {
            g2 = s / pr
          }
        }
      }
    }
  }
  (g1, g2)
}

///|
/// 結合分布 z のもとでの各プレイヤーの期待利得
fn expected(
  a : Array[Array[Double]],
  b : Array[Array[Double]],
  z : Array[Array[Double]],
) -> (Double, Double) {
  let mut u1 = 0.0
  let mut u2 = 0.0
  for i in 0..<2 {
    for j in 0..<2 {
      u1 = u1 + z[i][j] * a[i][j]
      u2 = u2 + z[i][j] * b[i][j]
    }
  }
  (u1, u2)
}

///|
/// Hart と Mas-Colell の内部後悔に基づく手続き。前回 j を選んだプレイヤーは、
/// 「j を選んだ回に k を選んでいたら増えた利得の合計」d[j][k] の正の部分を t * mu で割った確率で k に切り替える
fn next_action(d : Array[Array[Double]], cur : Int, t : Int, mu : Double, rng : Rng) -> Int {
  let u = rng.next_double()
  let mut acc = 0.0
  for k in 0..<d.length() {
    if k != cur {
      let r = if d[cur][k] > 0.0 { d[cur][k] } else { 0.0 }
      acc = acc + r / (t.to_double() * mu)
      if u < acc {
        return k
      }
    }
  }
  cur
}

///|
fn main {
  // 準備の分担(例示のための値)。行動0: 自分で計算する、行動1: 相手に任せる
  let a : Array[Array[Double]] = [[6.0, 2.0], [7.0, 0.0]]
  let b : Array[Array[Double]] = [[6.0, 7.0], [2.0, 0.0]]
  let cases : Array[(String, Array[Array[Double]])] = [
    ("信号機型(3つの組を1/3ずつ)", [[1.0 / 3.0, 1.0 / 3.0], [1.0 / 3.0, 0.0]]),
    ("公開のコイン(片方だけ任せる組を1/2ずつ)", [[0.0, 0.5], [0.5, 0.0]]),
    ("混合戦略の均衡(独立に任せる確率1/3)", [[4.0 / 9.0, 2.0 / 9.0], [2.0 / 9.0, 1.0 / 9.0]]),
    ("2人とも計算する組だけ", [[1.0, 0.0], [0.0, 0.0]]),
  ]
  println("== 相関均衡の条件を確かめる ==")
  for c in cases {
    let (name, dist) = c
    let (u1, u2) = expected(a, b, dist)
    let (g1, g2) = max_gain(a, b, dist)
    let ok = if g1 <= 1.0e-9 && g2 <= 1.0e-9 { "相関均衡" } else { "相関均衡ではない" }
    println("  \{name}")
    println(
      "    利得(自分 \{fmt(u1, 4)}, 相手 \{fmt(u2, 4)}) 推薦から外れて増やせる利得の最大(自分 \{fmt(g1, 4)}, 相手 \{fmt(g2, 4)}) => \{ok}",
    )
  }
  println("== 内部後悔に基づく学習で繰り返し対戦したときの経験分布 ==")
  let mu = 20.0
  for seed in [1UL, 2UL, 3UL] {
    let rng = Rng::new(seed)
    let d1 = Array::makei(2, fn(_) { Array::make(2, 0.0) })
    let d2 = Array::makei(2, fn(_) { Array::make(2, 0.0) })
    let cnt = Array::makei(2, fn(_) { Array::make(2, 0.0) })
    let mut x = if rng.next_double() < 0.5 { 0 } else { 1 }
    let mut y = if rng.next_double() < 0.5 { 0 } else { 1 }
    println("  シード \{seed}")
    for t in 1..<100001 {
      cnt[x][y] = cnt[x][y] + 1.0
      for k in 0..<2 {
        d1[x][k] = d1[x][k] + a[k][y] - a[x][y]
        d2[y][k] = d2[y][k] + b[x][k] - b[x][y]
      }
      if t == 100 || t == 1000 || t == 10000 || t == 100000 {
        let mut worst = 0.0
        for j in 0..<2 {
          for k in 0..<2 {
            if d1[j][k] / t.to_double() > worst {
              worst = d1[j][k] / t.to_double()
            }
            if d2[j][k] / t.to_double() > worst {
              worst = d2[j][k] / t.to_double()
            }
          }
        }
        let td = t.to_double()
        println(
          "    T = \{t}: 条件の違反量の最大 \{fmt(worst, 4)}  経験分布 (計算,計算) \{fmt(cnt[0][0] / td, 3)} (計算,任せる) \{fmt(cnt[0][1] / td, 3)} (任せる,計算) \{fmt(cnt[1][0] / td, 3)} (任せる,任せる) \{fmt(cnt[1][1] / td, 3)}",
        )
      }
      let nx = next_action(d1, x, t, mu, rng)
      let ny = next_action(d2, y, t, mu, rng)
      x = nx
      y = ny
    }
  }
}
