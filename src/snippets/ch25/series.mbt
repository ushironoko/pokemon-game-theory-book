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
/// 1試合の勝率 w で、自分 a 勝・相手 b 勝のスコアから k 勝先取のシリーズを勝ち取る確率
fn series_prob(w : Double, k : Int, a : Int, b : Int) -> Double {
  if a == k {
    1.0
  } else if b == k {
    0.0
  } else {
    w * series_prob(w, k, a + 1, b) + (1.0 - w) * series_prob(w, k, a, b + 1)
  }
}

///|
fn main {
  println("== 1試合の勝率 w と、シリーズを勝ち取る確率 ==")
  println("  w(1本勝負)  2本先取(式)  2本先取(再帰)  3本先取(再帰)")
  // 交代読みの値 48/85(例示のための勝率の行列から計算した値)
  let v_stage = 48.0 / 85.0
  for w in [0.40, 0.45, 0.50, 0.55, v_stage, 0.60, 0.70, 0.80] {
    let f = w * w * (3.0 - 2.0 * w)
    println(
      "  \{fmt(w, 4)}      \{fmt(f, 4)}       \{fmt(series_prob(w, 2, 0, 0), 4)}         \{fmt(series_prob(w, 3, 0, 0), 4)}",
    )
  }
}
