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
/// ロジスティック関数 ℓ(x) = 1 / (1 + e^(-x))
fn logistic(x : Double) -> Double {
  1.0 / (1.0 + @math.exp(-x))
}

///|
/// 勝率表 w の対戦を matches 回シミュレートし、イロレーティングの更新式でレートを求める。
/// 後半の更新のレートを平均して返す
fn fit_elo(w : Array[Array[Double]], matches : Int, k : Double, rng : Rng) -> Array[Double] {
  let n = w.length()
  let r = Array::make(n, 0.0)
  let avg = Array::make(n, 0.0)
  for t in 0..<matches {
    let i = (rng.next_double() * n.to_double()).to_int()
    let j = (i + 1 + (rng.next_double() * (n - 1).to_double()).to_int()) % n
    // 実際の結果: i が勝てば 1
    let s = if rng.next_double() < w[i][j] { 1.0 } else { 0.0 }
    // 予測: ℓ(r_i - r_j)
    let e = logistic(r[i] - r[j])
    r[i] = r[i] + k * (s - e)
    r[j] = r[j] - k * (s - e)
    if t >= matches / 2 {
      for x in 0..<n {
        avg[x] = avg[x] + r[x] / (matches - matches / 2).to_double()
      }
    }
  }
  // レートの平均を0にそろえる(差だけが予測に使われる)
  let mean = avg.fold(init=0.0, fn(acc, x) { acc + x }) / n.to_double()
  avg.map(fn(x) { x - mean })
}

///|
fn report(names : Array[String], w : Array[Array[Double]], r : Array[Double]) -> Unit {
  let n = w.length()
  println(
    "レート: " +
    Array::makei(n, fn(i) { "\{names[i]} \{fmt(r[i], 3)}" }).join(", "),
  )
  println("組      | 実際の勝率 | 予測の勝率 | 差")
  let mut err = 0.0
  let mut pairs = 0
  for i in 0..<n {
    for j in (i + 1)..<n {
      let pred = logistic(r[i] - r[j])
      println(
        "\{names[i]} 対 \{names[j]} | \{fmt(w[i][j], 3)}      | \{fmt(pred, 3)}      | \{fmt(pred - w[i][j], 3)}",
      )
      err = err + (pred - w[i][j]).abs()
      pairs += 1
    }
  }
  println("予測の誤差の絶対値の平均: \{fmt(err / pairs.to_double(), 3)}")
  println("構築ごとの平均勝率(他の構築との対戦の平均)")
  for i in 0..<n {
    let mut actual = 0.0
    let mut pred = 0.0
    for j in 0..<n {
      if j != i {
        actual = actual + w[i][j] / (n - 1).to_double()
        pred = pred + logistic(r[i] - r[j]) / (n - 1).to_double()
      }
    }
    println("  \{names[i]}: 実際 \{fmt(actual, 3)}, 予測 \{fmt(pred, 3)}")
  }
}

///|
fn main {
  let names = ["A", "B", "C", "D"]
  // 構築どうしの勝率(行の構築の勝率。例示のための値)
  let rps = [[0.50, 0.70, 0.30], [0.30, 0.50, 0.70], [0.70, 0.30, 0.50]]
  let meta = [
    [0.50, 0.70, 0.30, 0.37],
    [0.30, 0.50, 0.70, 0.44],
    [0.70, 0.30, 0.50, 0.54],
    [0.63, 0.56, 0.46, 0.50],
  ]
  let rng = Rng::new(1978)
  println("== 3すくみの対戦結果にイロレーティングを当てはめる(200000 試合、K = 0.01) ==")
  report(names, rps, fit_elo(rps, 200000, 0.01, rng))
  println("")
  println("== 構築 D を加えたメタに当てはめる ==")
  report(names, meta, fit_elo(meta, 200000, 0.01, rng))
}
