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
/// ソフトマックス関数: スコア z を確率に変える
fn softmax(z : Array[Double]) -> Array[Double] {
  let mut mx = z[0]
  for v in z {
    if v > mx {
      mx = v
    }
  }
  let e = z.map(fn(v) { @math.exp(v - mx) })
  let s = e.fold(init=0.0, fn(acc, v) { acc + v })
  e.map(fn(v) { v / s })
}

///|
/// ソフトマックス回帰の予測。特徴は (1, 局面の番号) の2つ
fn predict(w : Array[Array[Double]], ctx : Int) -> Array[Double] {
  let x = [1.0, ctx.to_double()]
  softmax(w.map(fn(wa) { wa[0] * x[0] + wa[1] * x[1] }))
}

///|
/// 記録全体の平均の交差エントロピー
fn loss(w : Array[Array[Double]], ctxs : Array[Int], acts : Array[Int]) -> Double {
  let mut s = 0.0
  for n in 0..<ctxs.length() {
    s = s - @math.ln(predict(w, ctxs[n])[acts[n]])
  }
  s / ctxs.length().to_double()
}

///|
/// 交差エントロピーを勾配法で最小にする。表示する反復で途中経過を出す
fn train(
  ctxs : Array[Int],
  acts : Array[Int],
  iters : Int,
  lr : Double,
  report : Array[Int],
) -> Array[Array[Double]] {
  let w : Array[Array[Double]] = Array::makei(2, fn(_) { [0.0, 0.0] })
  let nd = ctxs.length().to_double()
  for it in 0..=iters {
    if report.contains(it) {
      println(
        "反復 \{it}: 交差エントロピー " +
        fmt(loss(w, ctxs, acts), 4) +
        "  局面Aのじしん " +
        fmt(predict(w, 0)[0], 4) +
        "  局面Bのじしん " +
        fmt(predict(w, 1)[0], 4),
      )
    }
    if it == iters {
      break
    }
    // 勾配: (予測 - 正解の one-hot) × 特徴 の平均
    let g : Array[Array[Double]] = Array::makei(2, fn(_) { [0.0, 0.0] })
    for n in 0..<ctxs.length() {
      let pr = predict(w, ctxs[n])
      let x = [1.0, ctxs[n].to_double()]
      for a in 0..<2 {
        let y = if acts[n] == a { 1.0 } else { 0.0 }
        for f in 0..<2 {
          g[a][f] = g[a][f] + (pr[a] - y) * x[f] / nd
        }
      }
    }
    for a in 0..<2 {
      for f in 0..<2 {
        w[a][f] = w[a][f] - lr * g[a][f]
      }
    }
  }
  w
}

///|
/// 局面 ctx の記録のうち、じしんを選んだ割合
fn freq_eq(ctxs : Array[Int], acts : Array[Int], ctx : Int) -> Double {
  let mut n = 0
  let mut k = 0
  for i in 0..<ctxs.length() {
    if ctxs[i] == ctx {
      n = n + 1
      if acts[i] == 0 {
        k = k + 1
      }
    }
  }
  k.to_double() / n.to_double()
}

///|
/// 局面Aの記録だけで測った平均の交差エントロピー(じしんの確率 p の予測)
fn loss_a(ctxs : Array[Int], acts : Array[Int], p : Double) -> Double {
  let mut s = 0.0
  let mut n = 0
  for i in 0..<ctxs.length() {
    if ctxs[i] == 0 {
      n = n + 1
      s = s - @math.ln(if acts[i] == 0 { p } else { 1.0 - p })
    }
  }
  s / n.to_double()
}

///|
fn main {
  // 交代読みの2×2(例示のための値)。行: じしん, げきりん。列: 居座る, 交代
  let a = [[0.80, 0.30], [0.40, 0.75]]
  let v = 48.0 / 85.0
  let p_star = 7.0 / 17.0
  // ログを作る人の選び方(例示のための値)。局面A: 控えにカイリュー、局面B: 控えに受けがいない
  let human = [0.70, 0.95]
  // 局面Aのログの相手の選び方(例示のための値): 居座る 0.6、交代 0.4
  let opp_stay = 0.6
  let rng = Rng::new(36UL)
  let n = 4000
  let ctxs : Array[Int] = []
  let acts : Array[Int] = []
  let wins : Array[Bool] = []
  for _ in 0..<n {
    let c = if rng.next_double() < 0.5 { 0 } else { 1 }
    let act = if rng.next_double() < human[c] { 0 } else { 1 }
    let j = if rng.next_double() < opp_stay { 0 } else { 1 }
    let win = rng.next_double() < a[act][j]
    ctxs.push(c)
    acts.push(act)
    wins.push(win)
  }
  let n_a = ctxs.fold(init=0, fn(s, c) { if c == 0 { s + 1 } else { s } })
  println("== 合成した対戦ログ ==")
  println("記録 \{n} 件 (局面A \{n_a} 件、局面B \{n - n_a} 件)")
  println("")
  println("== 学習の進み方 ==")
  let w = train(ctxs, acts, 3000, 2.0, [0, 10, 100, 1000, 3000])
  println("")
  println("== 学習した予測と経験頻度(じしんの確率) ==")
  println("局面   データを作った確率  ログの経験頻度  学習した予測")
  let names = ["A", "B"]
  for c in 0..<2 {
    println(
      names[c] +
      "      " +
      fmt(human[c], 4) +
      "              " +
      fmt(freq_eq(ctxs, acts, c), 4) +
      "          " +
      fmt(predict(w, c)[0], 4),
    )
  }
  println("")
  println("== 局面Aの記録での交差エントロピー ==")
  let f_a = freq_eq(ctxs, acts, 0)
  println("経験頻度 " + fmt(f_a, 4) + " で予測: " + fmt(loss_a(ctxs, acts, f_a), 6))
  println("データを作った確率 0.7000 で予測: " + fmt(loss_a(ctxs, acts, 0.7), 6))
  println("均衡の戦略 " + fmt(p_star, 4) + " で予測: " + fmt(loss_a(ctxs, acts, p_star), 6))
  println("")
  // 局面Aで勝った記録だけを集めて、同じ方法で学習する
  let wc : Array[Int] = []
  let wa : Array[Int] = []
  for i in 0..<n {
    if ctxs[i] == 0 && wins[i] {
      wc.push(0)
      wa.push(acts[i])
    }
  }
  println("== 局面Aで勝った記録だけを模倣する(\{wc.length()} 件) ==")
  let w_win = train(wc, wa, 3000, 2.0, [])
  let f_w = freq_eq(wc, wa, 0)
  println("勝った記録の経験頻度: " + fmt(f_w, 4) + "  学習した予測: " + fmt(predict(w_win, 0)[0], 4))
  // ベイズの定理: じしんの勝率 (Aq)_1 と げきりんの勝率 (Aq)_2 で重み付けする
  let r0 = opp_stay * a[0][0] + (1.0 - opp_stay) * a[0][1]
  let r1 = opp_stay * a[1][0] + (1.0 - opp_stay) * a[1][1]
  let bayes = f_a * r0 / (f_a * r0 + (1.0 - f_a) * r1)
  println("ベイズの定理から求めた値: " + fmt(bayes, 4) + " (じしんの勝率 " + fmt(r0, 2) + "、げきりんの勝率 " + fmt(r1, 2) + ")")
  println("")
  println("== 交代読みの2×2での搾取可能性 ==")
  println("方策              じしん   居座る相手  交代する相手  ログの相手  最悪の勝率  搾取可能性")
  let policies = [
    ("均衡の戦略      ", p_star),
    ("模倣した方策    ", predict(w, 0)[0]),
    ("勝った記録の模倣", predict(w_win, 0)[0]),
  ]
  for pol in policies {
    let (label, p) = pol
    let stay = p * a[0][0] + (1.0 - p) * a[1][0]
    let sw = p * a[0][1] + (1.0 - p) * a[1][1]
    let worst = if stay < sw { stay } else { sw }
    println(
      label +
      "  " +
      fmt(p, 4) +
      "   " +
      fmt(stay, 4) +
      "      " +
      fmt(sw, 4) +
      "        " +
      fmt(opp_stay * stay + (1.0 - opp_stay) * sw, 4) +
      "      " +
      fmt(worst, 4) +
      "      " +
      fmt(v - worst, 4),
    )
  }
}
