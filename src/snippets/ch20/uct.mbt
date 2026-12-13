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
/// UCB: 平均報酬 + C √(ln 総回数 / その行動の回数) が最大の行動を選ぶ。未訪問の行動を優先する
fn ucb_pick(n : Array[Int], s : Array[Double], total : Int, c : Double) -> Int {
  for k in 0..<n.length() {
    if n[k] == 0 {
      return k
    }
  }
  let mut best = 0
  let mut best_v = -1.0e300
  let lt = @math.ln(total.to_double())
  for k in 0..<n.length() {
    let nk = n[k].to_double()
    let v = s[k] / nk + c * (lt / nk).sqrt()
    if v > best_v {
      best_v = v
      best = k
    }
  }
  best
}

///|
fn argmax_int(n : Array[Int]) -> Int {
  let mut best = 0
  for k in 0..<n.length() {
    if n[k] > n[best] {
      best = k
    }
  }
  best
}

///|
/// 自分の混合戦略 p の損失: v - min_j (pᵀA)_j (相手が最良応答したときに値を下回る量)
fn row_loss(a : Array[Array[Double]], p : Array[Double], v : Double) -> Double {
  let mut mn = 1.0e300
  for j in 0..<a[0].length() {
    let mut s = 0.0
    for i in 0..<a.length() {
      s = s + p[i] * a[i][j]
    }
    if s < mn {
      mn = s
    }
  }
  v - mn
}

///|
/// 交互手番に直した木(自分が先、相手は見てから選ぶ)での UCT。
/// 木が小さいので、根と相手の節点を最初から用意しておく。戻り値は根の訪問回数と勝ち数
fn sequential_uct(
  a : Array[Array[Double]],
  iters : Int,
  rng : Rng,
  c : Double,
) -> (Array[Int], Array[Double]) {
  let m = a.length()
  let nc = a[0].length()
  let rn = Array::make(m, 0)
  let rs = Array::make(m, 0.0)
  let cn : Array[Array[Int]] = Array::makei(m, fn(_) { Array::make(nc, 0) })
  let cs : Array[Array[Double]] = Array::makei(m, fn(_) { Array::make(nc, 0.0) })
  for t in 1..<(iters + 1) {
    // 選択: 根で自分、子で相手が UCB で選ぶ
    let i = ucb_pick(rn, rs, t, c)
    let total_i = if rn[i] > 0 { rn[i] } else { 1 }
    let j = ucb_pick(cn[i], cs[i], total_i, c)
    // ロールアウト: 勝率 A_ij で勝敗を引く
    let r = if rng.next_double() < a[i][j] { 1.0 } else { 0.0 }
    // 逆伝播: 自分の節点には r、相手の節点には 1 - r を足す
    rn[i] = rn[i] + 1
    rs[i] = rs[i] + r
    cn[i][j] = cn[i][j] + 1
    cs[i][j] = cs[i][j] + (1.0 - r)
  }
  (rn, rs)
}

///|
/// 同時手番の節点で、両者がそれぞれ自分の行動の統計だけを見て UCB で選ぶ UCT
fn decoupled_uct(
  a : Array[Array[Double]],
  iters : Int,
  rng : Rng,
  c : Double,
) -> (Array[Int], Array[Int]) {
  let m = a.length()
  let nc = a[0].length()
  let rn = Array::make(m, 0)
  let rs = Array::make(m, 0.0)
  let cn = Array::make(nc, 0)
  let cs = Array::make(nc, 0.0)
  for t in 1..<(iters + 1) {
    let i = ucb_pick(rn, rs, t, c)
    let j = ucb_pick(cn, cs, t, c)
    let r = if rng.next_double() < a[i][j] { 1.0 } else { 0.0 }
    rn[i] = rn[i] + 1
    rs[i] = rs[i] + r
    cn[j] = cn[j] + 1
    cs[j] = cs[j] + (1.0 - r)
  }
  (rn, cn)
}

///|
fn main {
  // 交代読みの利得行列(自分の勝率、例示のための値)
  let a2 = [[0.80, 0.30], [0.40, 0.75]]
  let a3 = [[0.80, 0.30], [0.40, 0.75], [0.55, 0.50]]
  let names = ["じしん", "げきりん", "つるぎのまい"]
  // 値は 2×2 の公式で求める(3×2 も同じ値になることは sequentialize で確かめた)
  let den = a2[0][0] - a2[0][1] - a2[1][0] + a2[1][1]
  let v = (a2[0][0] * a2[1][1] - a2[0][1] * a2[1][0]) / den
  let c = 2.0.sqrt()
  let games = [("2×2", a2), ("3×2", a3)]
  println("== 交互手番に直した木での UCT (自分が先、C = √2、シード 1) ==")
  for g in games {
    let (label, a) = g
    let m = a.length()
    println("[\{label}] 反復回数ごとの根の訪問回数と平均勝率")
    for iters in [100, 1000, 10000, 100000] {
      let (rn, rs) = sequential_uct(a, iters, Rng::new(1), c)
      let parts = Array::makei(m, fn(i) {
        let mean = if rn[i] > 0 { rs[i] / rn[i].to_double() } else { 0.0 }
        "\{names[i]} \{rn[i]}回 \{fmt(mean, 3)}"
      })
      println(
        "\{pad(iters.to_string(), 7)}: " + parts.join(" / ") + " → \{names[argmax_int(rn)]}",
      )
    }
    let counts = Array::make(m, 0)
    for seed in 1..<21 {
      let (rn, _) = sequential_uct(a, 10000, Rng::new(seed.to_uint64()), c)
      let k = argmax_int(rn)
      counts[k] = counts[k] + 1
    }
    let cs = Array::makei(m, fn(i) { "\{names[i]} \{counts[i]}回" })
    println("  シード 1〜20、10000 回での最終選択: " + cs.join(", "))
  }
  println("")
  println("== 同時手番の節点で両者が別々に UCB で選ぶ UCT (C = √2、シード 1) ==")
  for g in games {
    let (label, a) = g
    let m = a.length()
    println("[\{label}] 値 \{fmt(v, 4)}")
    println(
      "   反復  自分の訪問割合        相手の訪問割合  最終選択  最終選択の損失  訪問割合の損失",
    )
    for iters in [1000, 10000, 100000] {
      let (rn, cn) = decoupled_uct(a, iters, Rng::new(1), c)
      let it = iters.to_double()
      let f = rn.map(fn(k) { k.to_double() / it })
      let g2 = cn.map(fn(k) { k.to_double() / it })
      let best = argmax_int(rn)
      let pure = Array::makei(m, fn(i) { if i == best { 1.0 } else { 0.0 } })
      let fs = f.map(fn(x) { fmt(x, 3) }).join(" ")
      let gs = g2.map(fn(x) { fmt(x, 3) }).join(" ")
      println(
        "\{pad(iters.to_string(), 7)}  \{pad(fs, 17)}  \{pad(gs, 12)}  \{pad(names[best], 8)}  \{pad(fmt(row_loss(a, pure, v), 4), 14)}  \{pad(fmt(row_loss(a, f, v), 4), 14)}",
      )
    }
    let mut lo = 1.0e300
    let mut hi = -1.0e300
    let counts = Array::make(m, 0)
    for seed in 1..<21 {
      let (rn, _) = decoupled_uct(a, 10000, Rng::new(seed.to_uint64()), c)
      let f = rn.map(fn(k) { k.to_double() / 10000.0 })
      let loss = row_loss(a, f, v)
      if loss < lo {
        lo = loss
      }
      if loss > hi {
        hi = loss
      }
      let k = argmax_int(rn)
      counts[k] = counts[k] + 1
    }
    let cs = Array::makei(m, fn(i) { "\{names[i]} \{counts[i]}回" })
    println("  シード 1〜20、10000 回での最終選択: " + cs.join(", "))
    println(
      "  同じ20回の訪問割合の損失: 最小 \{fmt(lo, 4)}、最大 \{fmt(hi, 4)}",
    )
  }
}
