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
/// 再現可能な擬似乱数(splitmix64)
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
/// 自分の混合戦略 p の最悪の勝率 min_j (pᵀA)_j
fn worst_case(a : Array[Array[Double]], p : Array[Double]) -> Double {
  let mut worst = 1.0
  for j in 0..<2 {
    let s = p[0] * a[0][j] + p[1] * a[1][j]
    if s < worst {
      worst = s
    }
  }
  worst
}

///|
/// 搾取可能性 expl(p, q*) = max_i (Aq*)_i - min_j (pᵀA)_j
fn expl_vs_eq(
  a : Array[Array[Double]],
  p : Array[Double],
  q_eq : Array[Double],
) -> Double {
  let mut best = 0.0
  for i in 0..<2 {
    let s = a[i][0] * q_eq[0] + a[i][1] * q_eq[1]
    if s > best {
      best = s
    }
  }
  best - worst_case(a, p)
}

///|
fn main {
  // 交代読みの利得行列(自分の勝率。例示のための値)
  // 行: じしん, げきりん / 列: 居座る, 交代
  let a = [[0.80, 0.30], [0.40, 0.75]]
  let names = ["じしん", "げきりん"]
  // 4章で求めた相手の均衡(居座る 9/17, 交代 8/17)
  let q_eq = [9.0 / 17.0, 8.0 / 17.0]
  let eps = 0.1
  let rounds = 5000
  println("== 決まった割合で交代する相手への Q 学習(各 5000 回) ==")
  println("交代率 | Q(じしん) Q(げきりん) | 学習した行動 | この相手への勝率 | 最悪の勝率 | 搾取可能性")
  for q_switch in [0.1, 0.3, 0.5, 0.7, 0.9] {
    let rng = Rng::new(17)
    let qv = [0.5, 0.5]
    let cnt = [0, 0]
    for _ in 0..<rounds {
      // ε 貪欲法: 確率 eps で一様に選び、それ以外は Q が大きい行動を選ぶ
      let greedy = if qv[0] >= qv[1] { 0 } else { 1 }
      let i = if rng.next_double() < eps {
        if rng.next_double() < 0.5 {
          0
        } else {
          1
        }
      } else {
        greedy
      }
      // 相手は決まった割合で交代する(定常な環境)
      let j = if rng.next_double() < q_switch { 1 } else { 0 }
      // 報酬: 勝てば1、負ければ0
      let r = if rng.next_double() < a[i][j] { 1.0 } else { 0.0 }
      // 1ターンで終わるので、目標は報酬そのもの(次の状態の項は0)
      cnt[i] += 1
      let alpha = 1.0 / cnt[i].to_double()
      qv[i] = qv[i] + alpha * (r - qv[i])
    }
    let best = if qv[0] >= qv[1] { 0 } else { 1 }
    let p = if best == 0 { [1.0, 0.0] } else { [0.0, 1.0] }
    let vs_opp = p[0] * (a[0][0] * (1.0 - q_switch) + a[0][1] * q_switch) +
      p[1] * (a[1][0] * (1.0 - q_switch) + a[1][1] * q_switch)
    println(
      "  \{fmt(q_switch, 1)}  | \{fmt(qv[0], 3)}     \{fmt(qv[1], 3)}      | \{names[best]}   | \{fmt(vs_opp, 3)}           | \{fmt(worst_case(a, p), 3)}      | \{fmt(expl_vs_eq(a, p, q_eq), 3)}",
    )
  }
  println("")
  println("== 方策ごとの最悪の勝率と搾取可能性 ==")
  let p_eps = [1.0 - eps / 2.0, eps / 2.0]
  let p_eq = [7.0 / 17.0, 10.0 / 17.0]
  println(
    "じしんだけ           : 最悪の勝率 \{fmt(worst_case(a, [1.0, 0.0]), 4)}, 搾取可能性 \{fmt(expl_vs_eq(a, [1.0, 0.0], q_eq), 4)}",
  )
  println(
    "ε貪欲法(じしん中心)  : 最悪の勝率 \{fmt(worst_case(a, p_eps), 4)}, 搾取可能性 \{fmt(expl_vs_eq(a, p_eps, q_eq), 4)}",
  )
  println(
    "均衡(じしん 7/17)    : 最悪の勝率 \{fmt(worst_case(a, p_eq), 4)}, 搾取可能性 \{fmt(expl_vs_eq(a, p_eq, q_eq), 4)}",
  )
}
