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
/// 16段階のダメージのうち、残りHP以上のものの割合(各段階を等確率と仮定)
fn ko_probability(rolls : Array[Int], hp : Int) -> Double {
  let hits = rolls.fold(init=0, fn(c, d) { if d >= hp { c + 1 } else { c } })
  hits.to_double() / rolls.length().to_double()
}

///|
fn main {
  // pkdx damage ガブリアス ドドゲザン じしん の16段階のダメージ
  // (攻撃側: 攻撃の能力ポイント32・攻撃が上がる能力補正、防御側: 能力ポイント0・無補正)
  let rolls = [
    162, 164, 164, 168, 168, 170, 174, 174, 176, 180, 180, 182, 186, 186, 188, 192,
  ]
  let full_hp = 175
  println("== ガブリアス じしん → ドドゲザン の16段階のダメージ ==")
  println(rolls.map(fn(d) { d.to_string() }).join(" "))
  let sum = rolls.fold(init=0, fn(s, d) { s + d })
  let mean = sum.to_double() / 16.0
  let floor_mean = sum / 16
  println("合計 \{sum}、平均 \{fmt(mean, 3)}、切り捨てた平均 \{floor_mean} (HP は \{full_hp})")
  println("")
  println("== 残りHPごとの、1発で倒せる確率 ==")
  println("残りHP  16段階を分岐  平均で判定  差")
  let mut worst = 0.0
  for hp in [160, 165, 170, 174, 175, 176, 177, 180, 185, 190, 193] {
    let branch = ko_probability(rolls, hp)
    let by_mean = if floor_mean >= hp { 1.0 } else { 0.0 }
    let diff = (branch - by_mean).abs()
    if diff > worst {
      worst = diff
    }
    println("\{hp}     \{fmt(branch, 4)}        \{fmt(by_mean, 4)}      \{fmt(diff, 4)}")
  }
  println("差の最大 \{fmt(worst, 4)}")
  println("")
  // 倒せた場合と倒せなかった場合の、その後の勝率(例示のための値)
  let win_if_ko = 0.90
  let win_if_not = 0.30
  println("== 倒せたら勝率 \{fmt(win_if_ko, 2)}、倒せなければ \{fmt(win_if_not, 2)} としたときのセルの値 ==")
  for hp in [175, 176] {
    let pk = ko_probability(rolls, hp)
    let by_mean = if floor_mean >= hp { 1.0 } else { 0.0 }
    let cell_branch = pk * win_if_ko + (1.0 - pk) * win_if_not
    let cell_mean = by_mean * win_if_ko + (1.0 - by_mean) * win_if_not
    println(
      "残りHP \{hp}: 分岐 \{fmt(cell_branch, 4)}、平均 \{fmt(cell_mean, 4)}、差 \{fmt((cell_branch - cell_mean).abs(), 4)}",
    )
  }
}
