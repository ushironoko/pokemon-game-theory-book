///|
/// 対戦の終わり方。Cutoff は打ち切りで、評価値を1つ持つ
enum Outcome {
  Win
  Lose
  Cutoff(Double)
} derive(Debug)

///|
fn score(o : Outcome) -> Double {
  match o {
    Win => 1.0
    Lose => -1.0
    Cutoff(v) => v
  }
}

///|
/// 終端なら Some(評価値)、続くなら None を返す(1対1、HPは最大100)
fn terminal(my_hp : Int, opp_hp : Int, turn : Int, limit : Int) -> Double? {
  if my_hp <= 0 {
    return Some(-1.0)
  }
  if opp_hp <= 0 {
    return Some(1.0)
  }
  if turn >= limit {
    return Some((my_hp - opp_hp).to_double() / 200.0)
  }
  None
}

///|
fn main {
  let outcomes = [Win, Lose, Cutoff(0.25)]
  println(outcomes.map(fn(o) { score(o).to_string() }).join(" "))
  debug(outcomes)
  for turn in [4, 5] {
    match terminal(100, 40, turn, 5) {
      Some(v) => println("\{turn}ターン目: 終端、評価値 \{v}")
      None => println("\{turn}ターン目: 続く")
    }
  }
}
