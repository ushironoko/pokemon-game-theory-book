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
/// 相手の経験分布(各行動を選んだ回数 counts)に対する最良応答。
/// pay[x][y] はこちらが x、相手が y を選んだときのこちらの利得。同点なら添字の小さい行動
fn best_response(pay : Array[Array[Double]], counts : Array[Double]) -> Int {
  let mut best = 0
  let mut best_v = -1.0e300
  for x in 0..<pay.length() {
    let mut s = 0.0
    for y in 0..<counts.length() {
      s = s + pay[x][y] * counts[y]
    }
    if s > best_v + 1.0e-12 {
      best = x
      best_v = s
    }
  }
  best
}

///|
/// 行列 a の転置
fn transpose(a : Array[Array[Double]]) -> Array[Array[Double]] {
  Array::makei(a[0].length(), fn(j) { Array::makei(a.length(), fn(i) { a[i][j] }) })
}

///|
/// 双行列ゲーム (a, b) で仮想プレイ(7章)を T 回まで行い、指定した回数のときの経験分布と、
/// 均衡 (p_star, q_star) との L1 距離を表示する
fn fictitious(
  a : Array[Array[Double]],
  b : Array[Array[Double]],
  p_star : Array[Double],
  q_star : Array[Double],
  names : Array[String],
) -> Unit {
  let m = a.length()
  let n = a[0].length()
  let bt = transpose(b)
  let c1 = Array::make(m, 0.0)
  let c2 = Array::make(n, 0.0)
  // 1回目は両者とも最初の行動を選ぶ
  c1[0] = 1.0
  c2[0] = 1.0
  for t in 2..<200001 {
    let x = best_response(a, c2)
    let y = best_response(bt, c1)
    c1[x] = c1[x] + 1.0
    c2[y] = c2[y] + 1.0
    if t == 10 || t == 100 || t == 1000 || t == 10000 || t == 50000 ||
      t == 100000 || t == 150000 || t == 200000 {
      let td = t.to_double()
      let mut d = 0.0
      for i in 0..<m {
        d = d + (c1[i] / td - p_star[i]).abs()
      }
      for j in 0..<n {
        d = d + (c2[j] / td - q_star[j]).abs()
      }
      let ps = Array::makei(m, fn(i) { "\{names[i]} \{fmt(c1[i] / td, 3)}" }).join(" ")
      let qs = Array::makei(n, fn(j) { "\{names[m + j]} \{fmt(c2[j] / td, 3)}" }).join(" ")
      println("  T = \{t}: 自分(\{ps}) 相手(\{qs}) L1距離 \{fmt(d, 4)}")
    }
  }
}

///|
fn main {
  // 交代読み(例示のための値)。相手の利得は 1 - 自分の勝率
  let za : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75]]
  let zb = za.map(fn(row) { row.map(fn(w) { 1.0 - w }) })
  println("== 仮想プレイ: 交代読み(定和) ==")
  fictitious(
    za,
    zb,
    [7.0 / 17.0, 10.0 / 17.0],
    [9.0 / 17.0, 8.0 / 17.0],
    ["じしん", "げきりん", "居座る", "交代"],
  )
  // 練習の読み合い(例示のための値)。自分はミラー、相手は自分の構築に有利な構築を選べば1
  let ga : Array[Array[Double]] = [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]
  let gb : Array[Array[Double]] = [[0.0, 1.0, 0.0], [0.0, 0.0, 1.0], [1.0, 0.0, 0.0]]
  let third = 1.0 / 3.0
  println("== 仮想プレイ: 練習の読み合い(一般和) ==")
  fictitious(ga, gb, [third, third, third], [third, third, third], [
    "A", "B", "C", "A", "B", "C",
  ])
}
