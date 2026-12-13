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
/// 文字列を幅 w に右寄せする
fn pad(s : String, w : Int) -> String {
  let mut t = s
  while t.length() < w {
    t = " " + t
  }
  t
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
/// ソフトマックス関数: ロジット theta から確率を作る
fn softmax(theta : Array[Double]) -> Array[Double] {
  let mut mx = theta[0]
  for v in theta {
    if v > mx {
      mx = v
    }
  }
  let e = theta.map(fn(v) { @math.exp(v - mx) })
  let s = e.fold(init=0.0, fn(acc, v) { acc + v })
  e.map(fn(v) { v / s })
}

///|
/// 搾取可能性: max_i (Aq)_i - min_j (pᵀA)_j
fn expl(a : Array[Array[Double]], p : Array[Double], q : Array[Double]) -> Double {
  let mut best_row = -1.0e300
  for i in 0..<2 {
    let s = a[i][0] * q[0] + a[i][1] * q[1]
    if s > best_row {
      best_row = s
    }
  }
  let mut best_col = 1.0e300
  for j in 0..<2 {
    let s = p[0] * a[0][j] + p[1] * a[1][j]
    if s < best_col {
      best_col = s
    }
  }
  best_row - best_col
}

///|
/// REINFORCE の更新: theta_k += lr * (r - b) * (1[k = act] - π_k)
fn reinforce_step(
  theta : Array[Double],
  pi : Array[Double],
  act : Int,
  r : Double,
  b : Double,
  lr : Double,
) -> Unit {
  for k in 0..<theta.length() {
    let ind = if k == act { 1.0 } else { 0.0 }
    theta[k] = theta[k] + lr * (r - b) * (ind - pi[k])
  }
}

///|
fn main {
  // 交代読みの利得行列(自分の勝率、例示のための値)
  // 行: じしん, げきりん / 列: 居座る, 交代
  let a = [[0.80, 0.30], [0.40, 0.75]]
  let rng = Rng::new(2026)
  println("== REINFORCE の推定と正確な勾配 (自分は半々、相手は居座る 0.8) ==")
  let pi = [0.5, 0.5]
  let q = [0.8, 0.2]
  let r_act = [a[0][0] * q[0] + a[0][1] * q[1], a[1][0] * q[0] + a[1][1] * q[1]]
  let j = pi[0] * r_act[0] + pi[1] * r_act[1]
  let exact = pi[0] * (r_act[0] - j)
  println("じしんのロジットによる偏微分の正確な値: \{fmt(exact, 4)}")
  println("    標本数  推定(b=0)  分散(b=0)  推定(b=0.5)  分散(b=0.5)")
  for n in [100, 1000, 10000, 100000] {
    let mut s0 = 0.0
    let mut ss0 = 0.0
    let mut s1 = 0.0
    let mut ss1 = 0.0
    for _ in 0..<n {
      let i = rng.choose(pi)
      let jj = rng.choose(q)
      // 勝てば 1、負ければ 0 の報酬を、勝率 A_ij で引く
      let r = if rng.next_double() < a[i][jj] { 1.0 } else { 0.0 }
      let ind = if i == 0 { 1.0 } else { 0.0 }
      let g0 = r * (ind - pi[0])
      let g1 = (r - 0.5) * (ind - pi[0])
      s0 = s0 + g0
      ss0 = ss0 + g0 * g0
      s1 = s1 + g1
      ss1 = ss1 + g1 * g1
    }
    let nd = n.to_double()
    let m0 = s0 / nd
    let m1 = s1 / nd
    println(
      "\{pad(n.to_string(), 10)}  \{pad(fmt(m0, 4), 9)}  \{pad(fmt(ss0 / nd - m0 * m0, 4), 9)}  \{pad(fmt(m1, 4), 11)}  \{pad(fmt(ss1 / nd - m1 * m1, 4), 11)}",
    )
  }
  println("")
  println("== 両者が REINFORCE で学ぶ (学習率 0.1、シード 2026) ==")
  println("    対戦数  じしん  居座る  最終反復の搾取可能性  平均戦略の搾取可能性")
  let th = [0.0, 0.0]
  let ph = [0.0, 0.0]
  let mut b_me = 0.5
  let mut b_op = 0.5
  let avg_p = [0.0, 0.0]
  let avg_q = [0.0, 0.0]
  let mut near_pure = 0
  let total = 200000
  for t in 1..<(total + 1) {
    let p = softmax(th)
    let qq = softmax(ph)
    for k in 0..<2 {
      avg_p[k] = avg_p[k] + p[k]
      avg_q[k] = avg_q[k] + qq[k]
    }
    if p[0] < 0.05 || p[0] > 0.95 {
      near_pure = near_pure + 1
    }
    let i = rng.choose(p)
    let jj = rng.choose(qq)
    let r = if rng.next_double() < a[i][jj] { 1.0 } else { 0.0 }
    // 自分の報酬は r、相手の報酬は 1 - r。ベースラインは報酬の移動平均
    reinforce_step(th, p, i, r, b_me, 0.1)
    reinforce_step(ph, qq, jj, 1.0 - r, b_op, 0.1)
    b_me = b_me + 0.01 * (r - b_me)
    b_op = b_op + 0.01 * (1.0 - r - b_op)
    if t % 20000 == 0 {
      let tp = t.to_double()
      let mp = avg_p.map(fn(v) { v / tp })
      let mq = avg_q.map(fn(v) { v / tp })
      let p2 = softmax(th)
      let q2 = softmax(ph)
      println(
        "\{pad(t.to_string(), 10)}  \{fmt(p2[0], 4)}  \{fmt(q2[0], 4)}  \{pad(fmt(expl(a, p2, q2), 4), 20)}  \{pad(fmt(expl(a, mp, mq), 4), 20)}",
      )
    }
  }
  println(
    "じしんの確率が 0.05 未満か 0.95 より大きかった対戦の割合: \{fmt(near_pure.to_double() / total.to_double(), 3)}",
  )
}
