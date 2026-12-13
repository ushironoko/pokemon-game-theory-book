///|
fn main {
  // let で作った変数は値を変えられない。let mut なら変えられる
  let hp : Int = 175
  let damage = 162
  let mut remaining = hp
  remaining = remaining - damage
  println("残りHP: \{remaining}")
  // Int どうしの割り算は小数点以下を切り捨てる。小数は Double で計算する
  let total = 2814
  println("Int の割り算: \{total / 16}")
  println("Double の割り算: \{total.to_double() / 16.0}")
  // UInt64 は0以上の64ビット整数。数の末尾に UL を付けて書く
  let seed : UInt64 = 27UL
  println("シード: \{seed}")
}
