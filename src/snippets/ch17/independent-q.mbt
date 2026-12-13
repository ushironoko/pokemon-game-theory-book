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
/// 戦略の組 (p, q) の搾取可能性 max_i (Aq)_i - min_j (pᵀA)_j
fn expl2(a : Array[Array[Double]], p : Array[Double], q : Array[Double]) -> Double {
  let mut best_row = 0.0
  for i in 0..<2 {
    let s = a[i][0] * q[0] + a[i][1] * q[1]
    if s > best_row {
      best_row = s
    }
  }
  let mut best_col = 1.0
  for j in 0..<2 {
    let s = p[0] * a[0][j] + p[1] * a[1][j]
    if s < best_col {
      best_col = s
    }
  }
  best_row - best_col
}

///|
/// ε 貪欲法で行動を選ぶ。戻り値は (選んだ行動, Q が最大の行動)
fn eps_greedy(rng : Rng, qv : Array[Double], eps : Double) -> (Int, Int) {
  let greedy = if qv[0] >= qv[1] { 0 } else { 1 }
  let act = if rng.next_double() < eps {
    if rng.next_double() < 0.5 {
      0
    } else {
      1
    }
  } else {
    greedy
  }
  (act, greedy)
}

///|
/// ε 貪欲法の方策を確率で表す
fn policy(greedy : Int, eps : Double) -> Array[Double] {
  if greedy == 0 {
    [1.0 - eps / 2.0, eps / 2.0]
  } else {
    [eps / 2.0, 1.0 - eps / 2.0]
  }
}

///|
fn main {
  // 交代読みの利得行列(自分の勝率。例示のための値)
  let a = [[0.80, 0.30], [0.40, 0.75]]
  let my_names = ["じしん", "げきりん"]
  let opp_names = ["居座る", "交代"]
  let rng = Rng::new(7)
  // 自分の Q(自分の勝率の推定)と、相手の Q(相手の勝率の推定)
  let q_me = [0.5, 0.5]
  let q_opp = [0.5, 0.5]
  let eps = 0.1
  let alpha = 0.1
  let count_me = [0, 0]
  let count_opp = [0, 0]
  let rounds = 20000
  println("== 両者が Q 学習する(学習率 0.1、ε = 0.1) ==")
  println("回数  | Qが最大の行動(自分 相手) | Q(じしん) Q(げきりん) | 今の相手に対するじしんの期待勝率 | 現在の方策の組の搾取可能性")
  for t in 1..=rounds {
    let (i, gi) = eps_greedy(rng, q_me, eps)
    let (j, gj) = eps_greedy(rng, q_opp, eps)
    let win = if rng.next_double() < a[i][j] { 1.0 } else { 0.0 }
    // 自分の報酬は勝ちで1、相手の報酬は自分の負けで1
    q_me[i] = q_me[i] + alpha * (win - q_me[i])
    q_opp[j] = q_opp[j] + alpha * (1.0 - win - q_opp[j])
    count_me[i] += 1
    count_opp[j] += 1
    if t % 1000 == 0 && t <= 12000 {
      let qp = policy(gj, eps)
      let e = expl2(a, policy(gi, eps), qp)
      // 相手の今の方策に対する、じしんの期待勝率(自分の Q(じしん) の更新の目標)
      let target = a[0][0] * qp[0] + a[0][1] * qp[1]
      println(
        "\{t} | \{my_names[gi]}  \{opp_names[gj]} | \{fmt(q_me[0], 2)} \{fmt(q_me[1], 2)} | \{fmt(target, 3)} | \{fmt(e, 3)}",
      )
    }
  }
  println("")
  println("== 20000 回の行動の頻度(平均戦略) ==")
  let p_avg = [
    count_me[0].to_double() / rounds.to_double(),
    count_me[1].to_double() / rounds.to_double(),
  ]
  let q_avg = [
    count_opp[0].to_double() / rounds.to_double(),
    count_opp[1].to_double() / rounds.to_double(),
  ]
  println("自分: じしん \{fmt(p_avg[0], 3)}(均衡は 0.412)")
  println("相手: 居座る \{fmt(q_avg[0], 3)}(均衡は 0.529)")
  println("平均戦略の組の搾取可能性: \{fmt(expl2(a, p_avg, q_avg), 3)}")
}
