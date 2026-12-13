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
/// 相手の見積もり q に対する自分の各行動の期待勝率 (Aq)_i
fn row_values(a : Array[Array[Double]], q : Array[Double]) -> Array[Double] {
  Array::makei(a.length(), fn(i) {
    let mut s = 0.0
    for j in 0..<q.length() {
      s = s + a[i][j] * q[j]
    }
    s
  })
}

///|
/// 自分の見積もり p に対する相手の各行動での自分の期待勝率 Σ_i p_i A_ij
fn col_values(a : Array[Array[Double]], p : Array[Double]) -> Array[Double] {
  Array::makei(a[0].length(), fn(j) {
    let mut s = 0.0
    for i in 0..<p.length() {
      s = s + p[i] * a[i][j]
    }
    s
  })
}

///|
/// 値が最大(maximize = false なら最小)になる添字をすべて返す。差が 1e-9 以下は同点とみなす
fn best_set(values : Array[Double], maximize : Bool) -> Array[Int] {
  let mut best = values[0]
  for v in values {
    if (maximize && v > best) || (!maximize && v < best) {
      best = v
    }
  }
  let result : Array[Int] = []
  for k in 0..<values.length() {
    if (values[k] - best).abs() <= 1.0e-9 {
      result.push(k)
    }
  }
  result
}

///|
fn names_of(names : Array[String], idx : Array[Int]) -> String {
  idx.map(fn(k) { names[k] }).join("・")
}

///|
fn main {
  let rows = ["じしん", "げきりん", "つるぎのまい", "ストーンエッジ"]
  let cols = ["居座る", "交代"]
  // 4択に広げた交代読みの利得行列。セルは自分の勝率(例示のための値)
  let a : Array[Array[Double]] = [
    [0.80, 0.30],
    [0.40, 0.75],
    [0.55, 0.50],
    [0.35, 0.70],
  ]
  println("== 自分の最良応答: 相手が居座る確率の見積もり q1 ごと ==")
  println("q1      じしん  げきりん  つるぎのまい  ストーンエッジ  最良応答")
  let q1s : Array[Double] = Array::makei(11, fn(k) { k.to_double() / 10.0 })
  q1s.push(9.0 / 17.0)
  for q1 in q1s {
    let e = row_values(a, [q1, 1.0 - q1])
    let br = best_set(e, true)
    println(
      "\{fmt(q1, 4)}  \{fmt(e[0], 3)}   \{fmt(e[1], 3)}     \{fmt(e[2], 3)}         \{fmt(e[3], 3)}           \{names_of(rows, br)}",
    )
  }
  println("")
  println("== q1 を 0.001 刻みで動かしたときの最良応答の回数 ==")
  let counts = [0, 0, 0, 0]
  // つるぎのまい と、他の行動のうち最も高いものとの差の最大
  let mut gap = -1.0e300
  let mut gap_q1 = 0.0
  // ストーンエッジ から げきりん を引いた差の範囲
  let mut diff_min = 1.0e300
  let mut diff_max = -1.0e300
  for k in 0..=1000 {
    let q1 = k.to_double() / 1000.0
    let e = row_values(a, [q1, 1.0 - q1])
    for i in best_set(e, true) {
      counts[i] = counts[i] + 1
    }
    let mut other = e[0]
    for l in [1, 3] {
      if e[l] > other {
        other = e[l]
      }
    }
    if e[2] - other > gap {
      gap = e[2] - other
      gap_q1 = q1
    }
    let d = e[3] - e[1]
    if d < diff_min {
      diff_min = d
    }
    if d > diff_max {
      diff_max = d
    }
  }
  for i in 0..<4 {
    println("\{rows[i]}: 1001 通りのうち \{counts[i]} 通りで最良応答")
  }
  println(
    "つるぎのまい が最良の行動に最も近づくのは q1 = \{fmt(gap_q1, 3)} で、差は \{fmt(gap, 4)}",
  )
  println(
    "ストーンエッジ から げきりん を引いた差: 最小 \{fmt(diff_min, 4)}、最大 \{fmt(diff_max, 4)}",
  )
  println("")
  println("== じしん と げきりん の期待勝率が等しくなる見積もり ==")
  let t = (a[1][1] - a[0][1]) / (a[0][0] - a[0][1] + (a[1][1] - a[1][0]))
  let et = row_values(a, [t, 1.0 - t])
  println(
    "q1 = \{fmt(t, 4)} のとき じしん \{fmt(et[0], 4)}、げきりん \{fmt(et[1], 4)}",
  )
  println("")
  println("== 相手の最良応答: 自分がじしんを選ぶ確率の見積もり p1 ごと(じしん と げきりん の2択) ==")
  println("p1      居座る  交代    最良応答(自分の勝率が低い方)")
  let a2 = [a[0], a[1]]
  let p1s : Array[Double] = Array::makei(11, fn(k) { k.to_double() / 10.0 })
  p1s.push(7.0 / 17.0)
  for p1 in p1s {
    let e = col_values(a2, [p1, 1.0 - p1])
    let br = best_set(e, false)
    println(
      "\{fmt(p1, 4)}  \{fmt(e[0], 3)}   \{fmt(e[1], 3)}   \{names_of(cols, br)}",
    )
  }
}
