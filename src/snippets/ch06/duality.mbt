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
/// 主問題 max Σx s.t. A'x ≤ 1, x ≥ 0 を1段階のシンプレックス法で解き、
/// (x, スラック列の目的行の値 y, ピボットの回数) を返す
fn simplex(ap : Array[Array[Double]]) -> (Array[Double], Array[Double], Int) {
  let m = ap.length()
  let n = ap[0].length()
  let width = n + m + 1
  let t : Array[Array[Double]] = Array::makei(m + 1, fn(_) {
    Array::make(width, 0.0)
  })
  for i in 0..<m {
    for j in 0..<n {
      t[i][j] = ap[i][j]
    }
    t[i][n + i] = 1.0
    t[i][width - 1] = 1.0
  }
  for j in 0..<n {
    t[m][j] = -1.0
  }
  let basis = Array::makei(m, fn(i) { n + i })
  let mut pivots = 0
  while true {
    let mut enter = -1
    for c in 0..<(n + m) {
      if t[m][c] < -1.0e-9 {
        enter = c
        break
      }
    }
    if enter < 0 {
      break
    }
    let mut leave = -1
    let mut best = 0.0
    for r in 0..<m {
      if t[r][enter] > 1.0e-12 {
        let ratio = t[r][width - 1] / t[r][enter]
        if leave < 0 ||
          ratio < best - 1.0e-12 ||
          (ratio < best + 1.0e-12 && basis[r] < basis[leave]) {
          leave = r
          best = ratio
        }
      }
    }
    let pv = t[leave][enter]
    for c in 0..<width {
      t[leave][c] = t[leave][c] / pv
    }
    for r in 0..=m {
      if r != leave {
        let f = t[r][enter]
        if f != 0.0 {
          for c in 0..<width {
            t[r][c] = t[r][c] - f * t[leave][c]
          }
        }
      }
    }
    basis[leave] = enter
    pivots = pivots + 1
  }
  let x = Array::make(n, 0.0)
  for r in 0..<m {
    if basis[r] < n {
      x[basis[r]] = t[r][width - 1]
    }
  }
  let y = Array::makei(m, fn(i) { t[m][n + i] })
  (x, y, pivots)
}

///|
fn sum(v : Array[Double]) -> Double {
  v.fold(init=0.0, fn(s, e) { s + e })
}

///|
/// (A'x)_i: 主問題の制約の左辺
fn row_sums(ap : Array[Array[Double]], x : Array[Double]) -> Array[Double] {
  ap.map(fn(row) {
    let mut s = 0.0
    for j in 0..<x.length() {
      s = s + row[j] * x[j]
    }
    s
  })
}

///|
/// (A'ᵀy)_j: 双対問題の制約の左辺
fn col_sums(ap : Array[Array[Double]], y : Array[Double]) -> Array[Double] {
  Array::makei(ap[0].length(), fn(j) {
    let mut s = 0.0
    for i in 0..<y.length() {
      s = s + y[i] * ap[i][j]
    }
    s
  })
}

///|
fn show(v : Array[Double]) -> String {
  "(" + v.map(fn(e) { fmt(e, 4) }).join(", ") + ")"
}

///|
fn max_of(v : Array[Double]) -> Double {
  v.fold(init=-1.0e300, fn(s, e) { if e > s { e } else { s } })
}

///|
fn min_of(v : Array[Double]) -> Double {
  v.fold(init=1.0e300, fn(s, e) { if e < s { e } else { s } })
}

///|
fn main {
  // 行: じしん, げきりん, つるぎのまい
  // 列: 居座る, カイリューに交代, ドドゲザンに交代
  let a : Array[Array[Double]] = [
    [0.80, 0.30, 0.75],
    [0.40, 0.75, 0.25],
    [0.55, 0.50, 0.60],
  ]
  let row_names = ["じしん", "げきりん", "つるぎのまい"]
  let col_names = ["居座る", "カイリューに交代", "ドドゲザンに交代"]
  let m = a.length()
  let n = a[0].length()
  let mut min_e = a[0][0]
  for i in 0..<m {
    for j in 0..<n {
      if a[i][j] < min_e {
        min_e = a[i][j]
      }
    }
  }
  let k = if min_e < 1.0 { 1.0 - min_e } else { 0.0 }
  let ap = a.map(fn(row) { row.map(fn(v) { v + k }) })
  println("== ずらした行列 A' = A + \{fmt(k, 2)} ==")
  for i in 0..<m {
    println(ap[i].map(fn(v) { fmt(v, 2) }).join("  "))
  }
  println("")
  let (x, y, pivots) = simplex(ap)
  println("== シンプレックス法の結果(ピボット \{pivots} 回) ==")
  println("主問題の解 x = \{show(x)}、目的関数の値 Σx = \{fmt(sum(x), 6)}")
  println("双対問題の解 y = \{show(y)}、目的関数の値 Σy = \{fmt(sum(y), 6)}")
  println("x の制約の左辺 (A'x)_i = \{show(row_sums(ap, x))} (すべて 1 以下)")
  println("y の制約の左辺 (A'ᵀy)_j = \{show(col_sums(ap, y))} (すべて 1 以上)")
  println("")
  // 弱双対性: ランダムな実行可能解を作り、目的関数の値を比べる
  let rng = Rng::new(20261212UL)
  let trials = 1000
  let mut best_primal = 0.0
  let mut best_dual = 1.0e300
  for _ in 0..<trials {
    // 非負のベクトルを、制約をちょうど満たす大きさに縮める
    let r = Array::makei(n, fn(_) { rng.next_double() })
    let xs = max_of(row_sums(ap, r))
    let primal = sum(r) / xs
    if primal > best_primal {
      best_primal = primal
    }
    let s = Array::makei(m, fn(_) { rng.next_double() })
    let ys = min_of(col_sums(ap, s))
    let dual = sum(s) / ys
    if dual < best_dual {
      best_dual = dual
    }
  }
  println("== 弱双対性: ランダムな実行可能解を \{trials} 個ずつ作って比べる ==")
  println("主問題の実行可能解の Σx の最大: \{fmt(best_primal, 6)}")
  println("最適値 Σx = Σy:                 \{fmt(sum(x), 6)}")
  println("双対問題の実行可能解の Σy の最小: \{fmt(best_dual, 6)}")
  println("")
  println("== ゲームの値と最適戦略 ==")
  let v = 1.0 / sum(x) - k
  println("v = 1 / Σx - \{fmt(k, 2)} = \{fmt(v, 4)}")
  let p = y.map(fn(e) { e / sum(y) })
  let q = x.map(fn(e) { e / sum(x) })
  println(
    "p: " +
    Array::makei(m, fn(i) { row_names[i] + " " + fmt(p[i], 4) }).join("、"),
  )
  println(
    "q: " +
    Array::makei(n, fn(j) { col_names[j] + " " + fmt(q[j], 4) }).join("、"),
  )
  let pa = col_sums(a, p)
  let aq = row_sums(a, q)
  println("p に対する相手の各行動の期待勝率 (pᵀA)_j = \{show(pa)}")
  println("q に対する自分の各行動の期待勝率 (Aq)_i = \{show(aq)}")
  println(
    "min_j (pᵀA)_j = \{fmt(min_of(pa), 4)}、max_i (Aq)_i = \{fmt(max_of(aq), 4)}",
  )
}
