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
/// じしんを確率 x で選ぶときの (居座るに対する勝率, 交代に対する勝率)
fn win_rates(x : Double) -> (Double, Double) {
  let a : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75]]
  (x * a[0][0] + (1.0 - x) * a[1][0], x * a[0][1] + (1.0 - x) * a[1][1])
}

///|
fn main {
  println("== じしんの確率ごとの勝率 (交代読み、例示のための値) ==")
  println("じしんの確率 | 居座るに | 交代に | 最小値 | 相手の最良応答")
  let mut best_x = 0.0
  let mut best_worst = -1.0
  for k in 0..=20 {
    let x = k.to_double() * 0.05
    let (stay, switch) = win_rates(x)
    let worst = if stay < switch { stay } else { switch }
    let br = if stay < switch { "居座る" } else { "交代" }
    println(
      "\{fmt(x, 2)} | \{fmt(stay, 4)} | \{fmt(switch, 4)} | \{fmt(worst, 4)} | \{br}",
    )
    if worst > best_worst {
      best_worst = worst
      best_x = x
    }
  }
  println("最小値が最大の格子点: じしんの確率 \{fmt(best_x, 2)}、最小値 \{fmt(best_worst, 4)}")
  println("== 道具で作れる確率と、保証される勝率 ==")
  let names = [
    "コイン1枚で表", "さいころで1か2", "時計の秒の1の位が0〜3", "2桁の乱数が00〜40",
    "均衡 7/17",
  ]
  let probs = [0.5, 1.0 / 3.0, 0.4, 0.41, 7.0 / 17.0]
  let v = 48.0 / 85.0
  for i in 0..<names.length() {
    let (stay, switch) = win_rates(probs[i])
    let worst = if stay < switch { stay } else { switch }
    println(
      "  \{names[i]}: じしん \{fmt(probs[i], 4)}、最小値 \{fmt(worst, 4)}、均衡との差 \{fmt(v - worst, 4)}",
    )
  }
}
