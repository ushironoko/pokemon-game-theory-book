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
/// 再現可能な擬似乱数(splitmix64)。同じシードからは常に同じ列が出る
struct Rng {
  mut state : UInt64
}

///|
fn Rng::new(seed : UInt64) -> Rng {
  { state: seed }
}

///|
fn Rng::next_u64(self : Rng) -> UInt64 {
  self.state = self.state + 0x9E3779B97F4A7C15UL
  let mut z = self.state
  z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9UL
  z = (z ^ (z >> 27)) * 0x94D049BB133111EBUL
  z ^ (z >> 31)
}

///|
/// [0, 1) の一様乱数
fn Rng::next_double(self : Rng) -> Double {
  (self.next_u64() >> 11).to_double() / 9007199254740992.0
}

///|
/// 確率 probs に従って添字を1つ選ぶ
fn Rng::choose(self : Rng, probs : Array[Double]) -> Int {
  let u = self.next_double()
  let mut acc = 0.0
  for i in 0..<probs.length() {
    acc = acc + probs[i]
    if u < acc {
      return i
    }
  }
  probs.length() - 1
}

///|
fn main {
  println("== 小数をそのまま表示する場合と fmt を使う場合 ==")
  let x = 0.1 + 0.2
  println("そのまま: \{x}")
  println("fmt(x, 4): \{fmt(x, 4)}")
  println("")
  println("== 同じシードからは同じ乱数の列が出る ==")
  let r1 = Rng::new(27UL)
  let r2 = Rng::new(27UL)
  let s1 = Array::makei(3, fn(_) { fmt(r1.next_double(), 4) })
  let s2 = Array::makei(3, fn(_) { fmt(r2.next_double(), 4) })
  println("1回目: " + s1.join(" "))
  println("2回目: " + s2.join(" "))
  println("")
  println("== 交代読みの均衡の確率で1000回選ぶ ==")
  let rng = Rng::new(42UL)
  let probs = [7.0 / 17.0, 10.0 / 17.0]
  let counts = [0, 0]
  for _ in 0..<1000 {
    let k = rng.choose(probs)
    counts[k] = counts[k] + 1
  }
  println("じしん \{counts[0]} 回、げきりん \{counts[1]} 回")
}
