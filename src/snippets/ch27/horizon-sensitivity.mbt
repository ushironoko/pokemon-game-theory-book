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
/// 1対1の小さな確率ゲームの設定(数値は例示のための値)
struct Config {
  turn_limit : Int
  eval_kind : Int
  rank_cap : Int
  memo : Map[Int, Double]
}

///|
/// 自分の攻撃の、ランク0のダメージ(相手の最大HPを100とした値)
let base_damage : Int = 30

///|
/// 相手の攻撃のダメージ(自分の最大HPを100とした値)
let opp_damage : Int = 30

///|
/// 相手の回復技で戻るHP
let heal : Int = 50

///|
/// 自分の攻撃の命中率
let accuracy : Double = 0.8

///|
/// ランク r の攻撃のダメージ。倍率は pkdx の apply_rank と同じ (2 + r) / 2
fn damage(r : Int) -> Int {
  base_damage * (2 + r) / 2
}

///|
/// 打ち切ったときの評価。0: HP割合の差の半分、1: 引き分け扱い、2: ランクを加点
fn evaluate(cfg : Config, my_hp : Int, opp_hp : Int, rank : Int) -> Double {
  let hp_term = (my_hp - opp_hp).to_double() / 200.0
  match cfg.eval_kind {
    0 => hp_term
    1 => 0.0
    _ => hp_term + 0.05 * rank.to_double()
  }
}

///|
/// 2×2 の零和ゲームを解く。戻り値は (値, 積む の確率, 同点か)。行0が攻撃、行1が積む
fn solve2(m : Array[Array[Double]]) -> (Double, Double, Bool) {
  let a = m[0][0]
  let b = m[0][1]
  let c = m[1][0]
  let d = m[1][1]
  let row0 = if a < b { a } else { b }
  let row1 = if c < d { c } else { d }
  let maxmin = if row0 > row1 { row0 } else { row1 }
  let col0 = if a > c { a } else { c }
  let col1 = if b > d { b } else { d }
  let minmax = if col0 < col1 { col0 } else { col1 }
  if (maxmin - minmax).abs() < 1.0e-12 {
    let tie = (row0 - row1).abs() < 1.0e-12
    (maxmin, if row1 > row0 { 1.0 } else { 0.0 }, tie)
  } else {
    let den = a - b - c + d
    ((a * d - b * c) / den, (a - b) / den, false)
  }
}

///|
/// 状態 (自分のHP, 相手のHP, 自分の攻撃ランク, ターン) の値
fn value(cfg : Config, my_hp : Int, opp_hp : Int, rank : Int, turn : Int) -> Double {
  if turn >= cfg.turn_limit {
    return evaluate(cfg, my_hp, opp_hp, rank)
  }
  let key = ((my_hp * 101 + opp_hp) * 7 + rank) * 64 + turn
  match cfg.memo.get(key) {
    Some(v) => v
    None => {
      let (v, _, _) = solve2(matrix(cfg, my_hp, opp_hp, rank, turn))
      cfg.memo[key] = v
      v
    }
  }
}

///|
/// 自分の行動 i (0: 攻撃, 1: 積む) と相手の行動 j (0: 攻撃, 1: 回復) の組の値。
/// 自分が先に動く。命中と外れの2通りを確率で平均する
fn cell(
  cfg : Config,
  my_hp : Int,
  opp_hp : Int,
  rank : Int,
  turn : Int,
  i : Int,
  j : Int,
) -> Double {
  let mut total = 0.0
  for hit in [true, false] {
    let prob = if i == 0 {
      if hit { accuracy } else { 1.0 - accuracy }
    } else if hit {
      1.0
    } else {
      0.0
    }
    if prob == 0.0 {
      continue
    }
    let mut opp = opp_hp
    let mut r = rank
    if i == 0 {
      if hit {
        opp = opp - damage(rank)
      }
    } else {
      r = if rank + 2 > cfg.rank_cap { cfg.rank_cap } else { rank + 2 }
    }
    let v = if opp <= 0 {
      1.0
    } else if j == 0 {
      let me = my_hp - opp_damage
      if me <= 0 {
        -1.0
      } else {
        value(cfg, me, opp, r, turn + 1)
      }
    } else {
      let healed = if opp + heal > 100 { 100 } else { opp + heal }
      value(cfg, my_hp, healed, r, turn + 1)
    }
    total = total + prob * v
  }
  total
}

///|
fn matrix(
  cfg : Config,
  my_hp : Int,
  opp_hp : Int,
  rank : Int,
  turn : Int,
) -> Array[Array[Double]] {
  Array::makei(2, fn(i) {
    Array::makei(2, fn(j) { cell(cfg, my_hp, opp_hp, rank, turn, i, j) })
  })
}

///|
/// 初期状態のゲームを解く。戻り値は (値, 積む の確率, 同点か)
fn root_solve(turn_limit : Int, eval_kind : Int, rank_cap : Int) -> (Double, Double, Bool) {
  let cfg = { turn_limit, eval_kind, rank_cap, memo: Map([]) }
  solve2(matrix(cfg, 100, 100, 0, 0))
}

///|
/// 初期状態の値と、そこで勧める行動を文字列にする
fn root_summary(turn_limit : Int, eval_kind : Int, rank_cap : Int) -> String {
  let (v, p, tie) = root_solve(turn_limit, eval_kind, rank_cap)
  let action = if tie {
    "同点"
  } else if p > 0.999 {
    "積む"
  } else if p < 0.001 {
    "攻撃"
  } else {
    "積む \{fmt(p, 2)}"
  }
  let sign = if v >= 0.0 { "+" } else { "" }
  "\{sign}\{fmt(v, 3)} \{action}"
}

///|
fn main {
  let names = ["HP割合の差の半分", "引き分け扱い", "ランクを加点"]
  for cap in [2, 6] {
    println("== 能力ランクの範囲 ±\{cap}: 読むターン数ごとの評価値と勧める行動 ==")
    println("ターン数  " + names.join("  "))
    for t in [1, 2, 3, 4, 5, 6, 8, 12, 40] {
      let cols = [0, 1, 2].map(fn(k) { root_summary(t, k, cap) })
      let label = if t < 10 { " \{t}" } else { "\{t}" }
      println("\{label}        " + cols.join("       "))
    }
    println("")
  }
  println("== 葉での評価関数の差の上限と、初期状態の評価値の差 ==")
  for cap in [2, 6] {
    let bound = 0.05 * cap.to_double()
    let diffs = [2, 3, 4, 5].map(fn(t) {
      let (v_hp, _, _) = root_solve(t, 0, cap)
      let (v_rank, _, _) = root_solve(t, 2, cap)
      "\{t}ターン \{fmt((v_rank - v_hp).abs(), 3)}"
    })
    println("範囲 ±\{cap} (上限 \{fmt(bound, 3)}): " + diffs.join("、"))
  }
}
