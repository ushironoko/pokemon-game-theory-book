///|
/// 選出の候補と、その評価値
struct Candidate {
  name : String
  mut value : Double
} derive(Debug)

///|
/// 評価値に d を足す。mut を付けたフィールドは書き換えられる
fn Candidate::add(self : Candidate, d : Double) -> Unit {
  self.value = self.value + d
}

///|
fn Candidate::label(self : Candidate) -> String {
  "\{self.name}: \{self.value}"
}

///|
fn main {
  let c = { name: "ガブリアス先発", value: 0.5 }
  c.add(0.25)
  println(c.label())
  debug(c)
  debug([1, 2, 3])
}
