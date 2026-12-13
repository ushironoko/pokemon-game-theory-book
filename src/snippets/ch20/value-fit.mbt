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
/// 撃ち合いのモデル: 自分が先に動き、命中率 hit で相手の残り発数を1減らす。
/// 相手は必中で自分の残り発数を1減らす。どちらも k 発で倒れる
struct Race {
  k : Int
  hit : Double
}

///|
/// ロジスティック関数 ℓ(z) = 1 / (1 + e^(-z))
fn sigmoid(z : Double) -> Double {
  1.0 / (1.0 + @math.exp(-z))
}

///|
/// HP 割合の差の半分 (評価値 u) を勝率 w = (u + 1)/2 に直した評価
fn hp_eval(g : Race, a : Int, b : Int) -> Double {
  let u = (a.to_double() / g.k.to_double() - b.to_double() / g.k.to_double()) / 2.0
  (u + 1.0) / 2.0
}

///|
/// 学習した評価: ℓ(θ0 + θ1 a/k + θ2 b/k)。ℓ はロジスティック関数
fn learned_eval(g : Race, th : Array[Double], a : Int, b : Int) -> Double {
  let fa = a.to_double() / g.k.to_double()
  let fb = b.to_double() / g.k.to_double()
  sigmoid(th[0] + th[1] * fa + th[2] * fb)
}

///|
/// depth ターン先まで計算し、その先を評価 leaf で置き換えた勝率。
/// depth を十分大きくすると正確な勝率になる
fn search(g : Race, a : Int, b : Int, depth : Int, leaf : (Int, Int) -> Double) -> Double {
  if depth == 0 {
    return leaf(a, b)
  }
  // 自分の攻撃が当たった場合
  let after_hit = if b - 1 == 0 {
    1.0
  } else if a - 1 == 0 {
    0.0
  } else {
    search(g, a - 1, b - 1, depth - 1, leaf)
  }
  // 外れた場合は相手の攻撃だけが当たる
  let after_miss = if a - 1 == 0 {
    0.0
  } else {
    search(g, a - 1, b, depth - 1, leaf)
  }
  g.hit * after_hit + (1.0 - g.hit) * after_miss
}

///|
/// 1回の対戦を最後まで乱数で進め、勝てば 1、負ければ 0 を返す
fn play(g : Race, a0 : Int, b0 : Int, rng : Rng) -> Double {
  let mut a = a0
  let mut b = b0
  while true {
    if rng.next_double() < g.hit {
      b = b - 1
      if b == 0 {
        return 1.0
      }
    }
    a = a - 1
    if a == 0 {
      return 0.0
    }
  }
  0.0
}

///|
fn main {
  let g = { k: 3, hit: 0.8 }
  let rng = Rng::new(7)
  // 学習用のデータ: 状態を一様に選び、最後まで進めた勝敗を記録する
  let n = 2000
  let data_a = Array::make(n, 0)
  let data_b = Array::make(n, 0)
  let data_z = Array::make(n, 0.0)
  for t in 0..<n {
    let a = 1 + (rng.next_double() * 3.0).floor().to_int()
    let b = 1 + (rng.next_double() * 3.0).floor().to_int()
    data_a[t] = a
    data_b[t] = b
    data_z[t] = play(g, a, b, rng)
  }
  // 二乗誤差 (ℓ(θ·特徴) - z)² の平均を勾配法で小さくする
  let th = [0.0, 0.0, 0.0]
  for _ in 0..<3000 {
    let grad = [0.0, 0.0, 0.0]
    for t in 0..<n {
      let f = [
        1.0,
        data_a[t].to_double() / 3.0,
        data_b[t].to_double() / 3.0,
      ]
      let s = sigmoid(th[0] * f[0] + th[1] * f[1] + th[2] * f[2])
      let d = 2.0 * (s - data_z[t]) * s * (1.0 - s)
      for k in 0..<3 {
        grad[k] = grad[k] + d * f[k]
      }
    }
    for k in 0..<3 {
      th[k] = th[k] - 1.0 * grad[k] / n.to_double()
    }
  }
  println("学習した係数: θ0 = \{fmt(th[0], 3)}, θ1 = \{fmt(th[1], 3)}, θ2 = \{fmt(th[2], 3)}")
  println("")
  println("== 状態ごとの正確な勝率と2つの評価 (自分が先、命中率 0.8、相手は必中、3発で倒れる) ==")
  println("自分の残り  相手の残り  正確な勝率  HP割合の評価  学習した評価")
  let mut err_hp = 0.0
  let mut err_learned = 0.0
  for a in 1..<4 {
    for b in 1..<4 {
      let exact = search(g, a, b, 10, fn(_, _) { 0.0 })
      let e1 = hp_eval(g, a, b)
      let e2 = learned_eval(g, th, a, b)
      err_hp = err_hp + (exact - e1).abs()
      err_learned = err_learned + (exact - e2).abs()
      println(
        "         \{a}           \{b}      \{fmt(exact, 4)}        \{fmt(e1, 4)}        \{fmt(e2, 4)}",
      )
    }
  }
  println(
    "平均絶対誤差: HP割合の評価 \{fmt(err_hp / 9.0, 4)}、学習した評価 \{fmt(err_learned / 9.0, 4)}",
  )
  println("")
  println("== 最初の状態 (3, 3) を、探索するターン数を変えて評価する ==")
  println("探索するターン数  HP割合の評価で補う  学習した評価で補う")
  for depth in 0..<4 {
    let v1 = search(g, 3, 3, depth, fn(a, b) { hp_eval(g, a, b) })
    let v2 = search(g, 3, 3, depth, fn(a, b) { learned_eval(g, th, a, b) })
    println("             \{depth}              \{fmt(v1, 4)}              \{fmt(v2, 4)}")
  }
}
