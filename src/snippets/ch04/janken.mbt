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
/// 自分が p で選ぶときの、相手の各行動に対する自分の期待勝率 (pᵀA)_j
fn against_each(a : Array[Array[Double]], p : Array[Double]) -> Array[Double] {
  Array::makei(3, fn(j) {
    let mut s = 0.0
    for i in 0..<3 {
      s = s + p[i] * a[i][j]
    }
    s
  })
}

///|
/// 期待利得 pᵀAq
fn payoff(a : Array[Array[Double]], p : Array[Double], q : Array[Double]) -> Double {
  let mut s = 0.0
  for i in 0..<3 {
    for j in 0..<3 {
      s = s + p[i] * a[i][j] * q[j]
    }
  }
  s
}

///|
fn main {
  let names = ["グー", "チョキ", "パー"]
  // セルは自分の勝率。勝ち 1、あいこ 0.5、負け 0
  let a : Array[Array[Double]] = [
    [0.5, 1.0, 0.0],
    [0.0, 0.5, 1.0],
    [1.0, 0.0, 0.5],
  ]
  // 対称ゲームの条件: 立場を入れ替えたセルの勝率が 1 - A_ij になっている
  let mut symmetric = true
  for i in 0..<3 {
    for j in 0..<3 {
      if a[j][i] != 1.0 - a[i][j] {
        symmetric = false
      }
    }
  }
  println("== 対称ゲームか: A_ji = 1 - A_ij がすべてのセルで成り立つ ==")
  println("  \{symmetric}")
  let strategies = [
    [1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0],
    [0.5, 0.25, 0.25],
    [0.2, 0.3, 0.5],
  ]
  for p in strategies {
    let ps = p.map(fn(x) { fmt(x, 3) }).join(", ")
    println("== 自分の混合戦略 (\{ps}) ==")
    let r = against_each(a, p)
    let mut worst = r[0]
    for j in 0..<3 {
      println("  相手が\{names[j]}: \{fmt(r[j], 4)}")
      if r[j] < worst {
        worst = r[j]
      }
    }
    // 最小値との差が 1e-12 以下の行動はすべて相手の最良応答
    let best = []
    for j in 0..<3 {
      if r[j] - worst <= 1.0e-12 {
        best.push(names[j])
      }
    }
    println("  最小値 \{fmt(worst, 4)} (相手の最良応答: \{best.join("、")})")
    println("  相手が同じ混合戦略のときの期待勝率 pᵀAp = \{fmt(payoff(a, p, p), 4)}")
  }
}
