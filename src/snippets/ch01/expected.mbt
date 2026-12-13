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
/// 確率 probs に従って添字を1つ選ぶ
fn Rng::choose(self : Rng, probs : Array[Double]) -> Int {
  let u = self.next_double()
  let mut acc = 0.0
  for i in 0..<probs.length() {
    acc = acc + probs[i]
    if u < acc {
      return i
    }
  }
  probs.length() - 1
}

///|
/// 行列 a とベクトル q の積 Aq。i 番目の要素は Σ_j a[i][j] q[j]
fn mat_vec(a : Array[Array[Double]], q : Array[Double]) -> Array[Double] {
  Array::makei(a.length(), fn(i) {
    let mut s = 0.0
    for j in 0..<q.length() {
      s = s + a[i][j] * q[j]
    }
    s
  })
}

///|
fn main {
  let rows = ["じしん", "げきりん"]
  // 交代読みの利得行列。セルは自分の勝率(例示のための値)
  let a : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75]]
  println("== 見積もり q = (0.6, 0.4) での期待勝率の計算 ==")
  let q = [0.6, 0.4]
  let aq = mat_vec(a, q)
  for i in 0..<2 {
    println(
      "\{rows[i]}: \{fmt(a[i][0], 2)} × \{fmt(q[0], 1)} + \{fmt(a[i][1], 2)} × \{fmt(q[1], 1)} = \{fmt(aq[i], 3)}",
    )
  }
  println("")
  println("== 相手が居座る確率の見積もりごとの期待勝率 ==")
  println("居座る  交代   じしん  げきりん  高い方")
  for k in 0..=10 {
    let q1 = k.to_double() / 10.0
    let e = mat_vec(a, [q1, 1.0 - q1])
    let better = if e[0] > e[1] { rows[0] } else { rows[1] }
    println(
      "\{fmt(q1, 1)}    \{fmt(1.0 - q1, 1)}    \{fmt(e[0], 3)}   \{fmt(e[1], 3)}     \{better}",
    )
  }
  println("")
  println("== 同じ局面を繰り返したときの勝ちの割合(q = (0.6, 0.4)) ==")
  let rng = Rng::new(20261212UL)
  let n = 100000
  for i in 0..<2 {
    let mut wins = 0
    for _ in 0..<n {
      // 相手の行動を見積もりの確率で選び、そのセルの勝率で勝敗を決める
      let j = rng.choose(q)
      if rng.next_double() < a[i][j] {
        wins = wins + 1
      }
    }
    let rate = wins.to_double() / n.to_double()
    println(
      "\{rows[i]}を\{n}回選んだときの勝ちの割合: \{fmt(rate, 4)}(期待勝率 \{fmt(aq[i], 4)})",
    )
  }
}
