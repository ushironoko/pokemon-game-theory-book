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
/// 符号付きで表示する(正の数に + を付ける)
fn signed(x : Double) -> String {
  if x > 0.0 {
    "+" + fmt(x, 2)
  } else {
    fmt(x, 2)
  }
}

///|
fn main {
  let rows = ["じしん", "げきりん"]
  let cols = ["居座る", "交代"]
  // 交代読みの利得行列。セルは自分の勝率 w(例示のための値)
  let a : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75]]
  println("== 勝率の尺度: 自分の勝率 w と相手の勝率 1 - w ==")
  for i in 0..<2 {
    for j in 0..<2 {
      let w = a[i][j]
      let opp = 1.0 - w
      println(
        "\{rows[i]} × \{cols[j]}: 自分 \{fmt(w, 2)}  相手 \{fmt(opp, 2)}  和 \{fmt(w + opp, 2)}",
      )
    }
  }
  println("")
  println("== ±1 の尺度: 自分の u = 2w - 1 と相手の u = 2(1 - w) - 1 ==")
  for i in 0..<2 {
    for j in 0..<2 {
      let w = a[i][j]
      let u_me = 2.0 * w - 1.0
      let u_opp = 2.0 * (1.0 - w) - 1.0
      println(
        "\{rows[i]} × \{cols[j]}: 自分 \{signed(u_me)}  相手 \{signed(u_opp)}  和 \{signed(u_me + u_opp)}",
      )
    }
  }
  println("")
  println("== 尺度を変えても技の比べ方は変わらない ==")
  for j in 0..<2 {
    let w0 = a[0][j]
    let w1 = a[1][j]
    let by_w = if w0 > w1 { rows[0] } else { rows[1] }
    let by_u = if 2.0 * w0 - 1.0 > 2.0 * w1 - 1.0 { rows[0] } else { rows[1] }
    println("相手が\{cols[j]}: 勝率で比べると \{by_w}、u で比べると \{by_u}")
  }
}
