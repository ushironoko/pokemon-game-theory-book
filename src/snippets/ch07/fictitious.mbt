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
/// 回数の配列を、合計で割った経験分布にする
fn normalize(counts : Array[Int]) -> Array[Double] {
  let total = counts.fold(init=0, fn(s, c) { s + c }).to_double()
  counts.map(fn(c) { c.to_double() / total })
}

///|
/// 相手の経験分布 q に対する自分の最良応答(同点は添字の小さい方)
fn best_row(a : Array[Array[Double]], q : Array[Double]) -> (Int, Double) {
  let mut best = 0
  let mut best_val = 0.0
  for i in 0..<a.length() {
    let mut s = 0.0
    for j in 0..<q.length() {
      s = s + a[i][j] * q[j]
    }
    if i == 0 || s > best_val {
      best = i
      best_val = s
    }
  }
  (best, best_val)
}

///|
/// 自分の経験分布 p に対する相手の最良応答(自分の勝率を最小にする列)
fn best_col(a : Array[Array[Double]], p : Array[Double]) -> (Int, Double) {
  let mut best = 0
  let mut best_val = 0.0
  for j in 0..<a[0].length() {
    let mut s = 0.0
    for i in 0..<p.length() {
      s = s + p[i] * a[i][j]
    }
    if j == 0 || s < best_val {
      best = j
      best_val = s
    }
  }
  (best, best_val)
}

///|
/// 文字列を右寄せで width 文字にそろえる
fn pad(s : String, width : Int) -> String {
  let mut out = s
  while out.length() < width {
    out = " " + out
  }
  out
}

///|
fn main {
  // 交代読みの利得行列(セルは自分の勝率。例示のための値)
  let a : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75]]
  // 全角2文字分の幅をそろえるための空白を含む
  let row_names = ["じしん  ", "げきりん"]
  let col_names = ["居座る", "交代  "]
  // 4章の公式で求めた均衡と値
  let p_star = [7.0 / 17.0, 10.0 / 17.0]
  let q_star = [9.0 / 17.0, 8.0 / 17.0]
  let v = 48.0 / 85.0
  // 1回目は両者とも添字0の行動を選ぶ
  let p_count = [1, 0]
  let q_count = [1, 0]
  let checkpoints = [10, 100, 1000, 10000, 100000]
  let mut next_cp = 0
  let mut last_row = 0
  let mut switches = 0
  let summary = []
  println("== 最初の12回の選択と経験分布 ==")
  println("回 | 自分     | 相手   | じしんの割合 | 居座るの割合")
  println(
    pad("1", 2) + " | " + row_names[0] + " | " + col_names[0] + " | " +
    pad(fmt(1.0, 4), 12) + " | " + pad(fmt(1.0, 4), 12),
  )
  for t in 2..=100000 {
    // 両者が同時に、相手のこれまでの経験分布への最良応答を選ぶ
    let (i, _) = best_row(a, normalize(q_count))
    let (j, _) = best_col(a, normalize(p_count))
    p_count[i] = p_count[i] + 1
    q_count[j] = q_count[j] + 1
    if i != last_row {
      switches = switches + 1
    }
    last_row = i
    let pn = normalize(p_count)
    let qn = normalize(q_count)
    if t <= 12 {
      println(
        pad(t.to_string(), 2) + " | " + row_names[i] + " | " + col_names[j] +
        " | " + pad(fmt(pn[0], 4), 12) + " | " + pad(fmt(qn[0], 4), 12),
      )
    }
    if next_cp < checkpoints.length() && t == checkpoints[next_cp] {
      let (_, upper) = best_row(a, qn)
      let (_, lower) = best_col(a, pn)
      let d = (pn[0] - p_star[0]).abs() + (pn[1] - p_star[1]).abs() +
        (qn[0] - q_star[0]).abs() + (qn[1] - q_star[1]).abs()
      summary.push(
        pad(t.to_string(), 6) + " | " + fmt(pn[0], 4) + " | " + fmt(qn[0], 4) +
        " | " + fmt(d, 4) + " | " + fmt(lower, 4) + " | " + fmt(upper, 4) +
        " | " + fmt(upper - lower, 4) + " | " + pad(switches.to_string(), 4),
      )
      next_cp = next_cp + 1
    }
  }
  println("")
  println("== 反復回数ごとの経験分布(値 v = " + fmt(v, 4) + ") ==")
  println("     T | じしん | 居座る | L1距離 |   下側 |   上側 | 上側-下側 | 自分の選択が変わった回数")
  for line in summary {
    println(line)
  }
}
