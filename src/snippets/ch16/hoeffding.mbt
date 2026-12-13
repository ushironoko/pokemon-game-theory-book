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
/// ヘフディングの不等式による半幅: 値域の幅 width、試行回数 t、有意水準 alpha
fn half_width(width : Double, t : Int, alpha : Double) -> Double {
  width * (@math.ln(2.0 / alpha) / (2.0 * t.to_double())).sqrt()
}

///|
/// 例示のための撃ち合い: 相手が先に動き、相手は3回、自分は2回当てれば倒せる。
/// 命中は相手 0.9、自分 0.8 と置く(例示のための値)
let opp_need = 3

///|
let my_need = 2

///|
let opp_acc = 0.9

///|
let my_acc = 0.8

///|
let turn_limit = 5

///|
/// 打ち切りの評価: HP 割合の差の半分(pkdx の terminal_value と同じ形)
fn truncated(my_hits_taken : Int, opp_hits_taken : Int) -> Double {
  let my_ratio = 1.0 - my_hits_taken.to_double() / opp_need.to_double()
  let opp_ratio = 1.0 - opp_hits_taken.to_double() / my_need.to_double()
  (my_ratio - opp_ratio) / 2.0
}

///|
/// 厳密な値: 状態 (自分が受けた回数, 相手が受けた回数, ターン) から再帰で期待値を計算する
fn exact(mine : Int, theirs : Int, turn : Int) -> Double {
  if turn >= turn_limit {
    return truncated(mine, theirs)
  }
  // 相手の攻撃が当たったとき
  let hit = if mine + 1 >= opp_need {
    -1.0
  } else {
    my_acc * (if theirs + 1 >= my_need {
      1.0
    } else {
      exact(mine + 1, theirs + 1, turn + 1)
    }) +
    (1.0 - my_acc) * exact(mine + 1, theirs, turn + 1)
  }
  // 相手の攻撃が外れたとき
  let miss = my_acc * (if theirs + 1 >= my_need {
      1.0
    } else {
      exact(mine, theirs + 1, turn + 1)
    }) +
    (1.0 - my_acc) * exact(mine, theirs, turn + 1)
  opp_acc * hit + (1.0 - opp_acc) * miss
}

///|
/// ロールアウト1回: 両者とも毎ターン攻撃する方策で、決着か打ち切りまで乱数で進める
fn rollout(rng : Rng) -> Double {
  let mut mine = 0
  let mut theirs = 0
  for _ in 0..<turn_limit {
    if rng.next_double() < opp_acc {
      mine = mine + 1
      if mine >= opp_need {
        return -1.0
      }
    }
    if rng.next_double() < my_acc {
      theirs = theirs + 1
      if theirs >= my_need {
        return 1.0
      }
    }
  }
  truncated(mine, theirs)
}

///|
fn main {
  let alpha = 0.05
  println("== 半幅 ε(T)(α = 0.05、値域 [-1, 1]) ==")
  println("T\t簡約した式 √(2ln(2/α)/T)\t一般形 (b-a)√(ln(2/α)/(2T))")
  for t in [32, 128, 1000] {
    let simple = (2.0 * @math.ln(2.0 / alpha) / t.to_double()).sqrt()
    println("\{t}\t" + fmt(simple, 4) + "\t" + fmt(half_width(2.0, t, alpha), 4))
  }
  let need = (2.0 * @math.ln(2.0 / alpha) / (0.05 * 0.05)).ceil().to_int()
  println("半幅を0.05以下にする回数\t\{need}")
  println("")
  let mu = exact(0, 0, 0)
  println("== 撃ち合いのロールアウト(厳密な値 " + fmt(mu, 6) + ") ==")
  println("T\t半幅\t推定の平均\t推定の標準偏差\t半幅より外れた回数(1000回中)")
  let rng = Rng::new(16UL)
  for t in [32, 128, 1000] {
    let eps = half_width(2.0, t, alpha)
    let mut miss = 0
    let mut sum = 0.0
    let mut sum_sq = 0.0
    for _ in 0..<1000 {
      let mut s = 0.0
      for _ in 0..<t {
        s = s + rollout(rng)
      }
      let est = s / t.to_double()
      if (est - mu).abs() > eps {
        miss = miss + 1
      }
      sum = sum + est
      sum_sq = sum_sq + est * est
    }
    println(
      "\{t}\t" +
      fmt(eps, 4) +
      "\t" +
      fmt(sum / 1000.0, 4) +
      "\t" +
      fmt((sum_sq / 1000.0 - sum / 1000.0 * (sum / 1000.0)).sqrt(), 4) +
      "\t\{miss}",
    )
  }
  println("")
  println("== 3600セルの区間が同時に成り立つようにする場合(α/3600 を使う) ==")
  println("T\t1セルの半幅\t同時に成り立たせる半幅")
  for t in [32, 128, 1000] {
    println(
      "\{t}\t" +
      fmt(half_width(2.0, t, alpha), 4) +
      "\t" +
      fmt(half_width(2.0, t, alpha / 3600.0), 4),
    )
  }
}
