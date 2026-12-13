///|
/// 1発あたりのダメージで倒すのに必要な回数を言葉にする
fn hits_label(hits : Int) -> String {
  match hits {
    1 => "1発で倒せる"
    2 => "2発で倒せる"
    _ => "3発以上かかる"
  }
}

///|
fn main {
  let hp = 175
  let damage = 180
  // if は値を返す式としても使える
  let result = if damage >= hp { "倒せる" } else { "倒せない" }
  println(result)
  // 切り上げの割り算で必要な回数を求める
  let hits = (hp + damage - 1) / damage
  println(hits_label(hits))
  println(hits_label((hp + 59) / 60))
  // 2つの値を組(タプル)にまとめ、let で分解して受け取る
  let (quotient, rest) = (2814 / 16, 2814 % 16)
  println("商 \{quotient}、余り \{rest}")
}
