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
/// (マックスミニ, ミニマックス) を返す
fn maxmin_minmax(a : Array[Array[Double]]) -> (Double, Double) {
  let m = a.length()
  let n = a[0].length()
  let mut maxmin = -1.0e300
  for i in 0..<m {
    let mut row_min = a[i][0]
    for j in 1..<n {
      if a[i][j] < row_min {
        row_min = a[i][j]
      }
    }
    if row_min > maxmin {
      maxmin = row_min
    }
  }
  let mut minmax = 1.0e300
  for j in 0..<n {
    let mut col_max = a[0][j]
    for i in 1..<m {
      if a[i][j] > col_max {
        col_max = a[i][j]
      }
    }
    if col_max < minmax {
      minmax = col_max
    }
  }
  (maxmin, minmax)
}

///|
/// 自分の行動 i が相手の行動 j への最良応答で、
/// 相手の行動 j も自分の行動 i への最良応答になっている組があるか
fn has_mutual_best_response(a : Array[Array[Double]]) -> Bool {
  let m = a.length()
  let n = a[0].length()
  for i in 0..<m {
    for j in 0..<n {
      // 自分は列 j の中で勝率が最大の行を選ぶ
      let mut row_is_best = true
      for k in 0..<m {
        if a[k][j] > a[i][j] {
          row_is_best = false
        }
      }
      // 相手は行 i の中で自分の勝率が最小の列を選ぶ
      let mut col_is_best = true
      for l in 0..<n {
        if a[i][l] < a[i][j] {
          col_is_best = false
        }
      }
      if row_is_best && col_is_best {
        return true
      }
    }
  }
  false
}

///|
/// m!n!/(m+n-1)!: 要素が独立な連続一様乱数のときに鞍点がある確率
fn theory(m : Int, n : Int) -> Double {
  let mut p = 1.0
  // m!n!/(m+n-1)! = n! / ((m+1)(m+2)...(m+n-1)) と書き直して計算する
  for k in 1..=n {
    p = p * k.to_double()
  }
  for k in (m + 1)..<(m + n) {
    p = p / k.to_double()
  }
  p
}

///|
fn main {
  let rng = Rng::new(20261212UL)
  let trials = 10000
  let sizes = [2, 3, 4, 6, 10]
  println("== 要素が [0, 1) の一様乱数の行列 (各 \{trials} 個) ==")
  println("大きさ | 鞍点あり | 互いに最良応答 | 理論値 | マックスミニ > ミニマックス")
  for size in sizes {
    let mut saddle = 0
    let mut mutual = 0
    let mut violation = 0
    for _ in 0..<trials {
      let a = Array::makei(size, fn(_) {
        Array::makei(size, fn(_) { rng.next_double() })
      })
      let (lo, hi) = maxmin_minmax(a)
      if lo == hi {
        saddle += 1
      }
      if lo > hi {
        violation += 1
      }
      if has_mutual_best_response(a) {
        mutual += 1
      }
    }
    let rate = saddle.to_double() / trials.to_double()
    let mrate = mutual.to_double() / trials.to_double()
    println(
      "\{size}×\{size} | \{saddle} 個 (\{fmt(rate, 4)}) | \{mutual} 個 (\{fmt(mrate, 4)}) | \{fmt(theory(size, size), 4)} | \{violation} 個",
    )
  }
}
