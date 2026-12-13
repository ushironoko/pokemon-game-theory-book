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
/// 相手の型(持ち物と能力ポイントの配分の組)
struct HiddenType {
  item : Int
  spread : Int
  speed : Int
  prior : Double
}

///|
/// 型の素早さが s のとき、相手が先に動く確率(本書のモデルの仮定。同速は 1/2)
fn likelihood_first(speed : Int, s : Int) -> Double {
  if speed > s {
    1.0
  } else if speed < s {
    0.0
  } else {
    0.5
  }
}

///|
/// ベイズの定理: 事前確率と尤度から、観察の確率と事後確率を返す
fn bayes(prior : Array[Double], like : Array[Double]) -> (Double, Array[Double]) {
  let n = prior.length()
  let mut evidence = 0.0
  for t in 0..<n {
    evidence = evidence + prior[t] * like[t]
  }
  let post = Array::makei(n, fn(t) {
    if evidence > 0.0 {
      prior[t] * like[t] / evidence
    } else {
      0.0
    }
  })
  (evidence, post)
}

///|
fn main {
  let items = ["こだわりスカーフ", "きあいのタスキ", "その他"]
  let spreads = ["最速", "準速", "耐久"]
  // pkdx stat-calc で求めたサーフゴーの素早さの実数値(持ち物の効果なし)
  let raw_speed = [149, 136, 104]
  // 例示のための事前確率: 持ち物の採用率と、持ち物ごとの配分の割合
  let prior_item = [0.2, 0.3, 0.5]
  let prior_spread = [[0.3, 0.5, 0.2], [0.6, 0.3, 0.1], [0.2, 0.3, 0.5]]
  let types : Array[HiddenType] = []
  for k in 0..<3 {
    for d in 0..<3 {
      // 本書のモデルの仮定: スカーフは素早さを 1.5 倍(小数点以下切り捨て)
      let sp = if k == 0 { raw_speed[d] * 3 / 2 } else { raw_speed[d] }
      types.push({
        item: k,
        spread: d,
        speed: sp,
        prior: prior_item[k] * prior_spread[k][d],
      })
    }
  }
  println("== 型ごとの素早さと事前確率 ==")
  for t in types {
    println(
      "\{items[t.item]} / \{spreads[t.spread]}: 素早さ \{t.speed}, 事前確率 \{fmt(t.prior, 3)}",
    )
  }
  let prior = types.map(fn(t) { t.prior })
  let observers = [
    ("ガブリアス(ようき S32)", 169),
    ("ガブリアス(いじっぱり S32)", 154),
    ("サーフゴー(ひかえめ C32 S32)", 136),
    ("ガブリアス(いじっぱり H32 A32)", 122),
  ]
  for first in [true, false] {
    let label = if first { "先に" } else { "後に" }
    println("")
    println("== 観察: 相手のサーフゴーが自分のポケモンより\{label}動いた ==")
    for obs in observers {
      let (name, s) = obs
      let like = types.map(fn(t) {
        let p = likelihood_first(t.speed, s)
        if first {
          p
        } else {
          1.0 - p
        }
      })
      let (evidence, post) = bayes(prior, like)
      let post_item = Array::make(3, 0.0)
      for i in 0..<types.length() {
        post_item[types[i].item] = post_item[types[i].item] + post[i]
      }
      println(
        "\{name} 素早さ \{s}: 観察の確率 \{fmt(evidence, 3)} / 事後確率 スカーフ \{fmt(post_item[0], 3)}, タスキ \{fmt(post_item[1], 3)}, その他 \{fmt(post_item[2], 3)}",
      )
    }
  }
  // 観察A: ようきのガブリアス(169)より後に動いた
  let like_a = types.map(fn(t) { 1.0 - likelihood_first(t.speed, 169) })
  // 観察B: げきりんで削れた割合が 33% 未満(HP に能力ポイント32を振った型だけが当てはまる)
  let like_b = types.map(fn(t) { if t.spread == 2 { 1.0 } else { 0.0 } })
  println("")
  println("== 2つの観察を順に使う ==")
  let orders = [("A → B", like_a, like_b), ("B → A", like_b, like_a)]
  for order in orders {
    let (label, first_like, second_like) = order
    let (_, post1) = bayes(prior, first_like)
    let (_, post2) = bayes(post1, second_like)
    for step in [(1, post1), (2, post2)] {
      let (k, post) = step
      let post_item = Array::make(3, 0.0)
      for i in 0..<types.length() {
        post_item[types[i].item] = post_item[types[i].item] + post[i]
      }
      println(
        "\{label} の\{k}つ目の後: スカーフ \{fmt(post_item[0], 3)}, タスキ \{fmt(post_item[1], 3)}, その他 \{fmt(post_item[2], 3)}",
      )
    }
  }
}
