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
/// 列 j の直線: じしんを確率 p1、げきりんを確率 1 - p1 で選んだときの期待勝率
fn line(a : Array[Array[Double]], j : Int, p1 : Double) -> Double {
  p1 * a[0][j] + (1.0 - p1) * a[1][j]
}

///|
/// 下側包絡線: 各列の直線の最小値と、最小になる列の番号を返す
fn envelope(a : Array[Array[Double]], p1 : Double) -> (Double, Int) {
  let mut best = line(a, 0, p1)
  let mut arg = 0
  for j in 1..<a[0].length() {
    let v = line(a, j, p1)
    if v < best {
      best = v
      arg = j
    }
  }
  (best, arg)
}

///|
fn main {
  // 行: じしん, げきりん / 列: 居座る, カイリューに交代, ドドゲザンに交代
  let a : Array[Array[Double]] = [[0.80, 0.30, 0.75], [0.40, 0.75, 0.25]]
  let n = a[0].length()
  println("== 利得行列(セルは自分の勝率、例示のための値) ==")
  println("列1: 居座る(サーフゴー) / 列2: カイリューに交代 / 列3: ドドゲザンに交代")
  println("じしん:   " + a[0].map(fn(v) { fmt(v, 2) }).join("  "))
  println("げきりん: " + a[1].map(fn(v) { fmt(v, 2) }).join("  "))
  println("")
  println("== じしんの確率 p1 ごとの各列の期待勝率と下側包絡線 ==")
  println("p1    列1     列2     列3     最小値  最小の列")
  for k in 0..=10 {
    let p1 = k.to_double() / 10.0
    let vals = Array::makei(n, fn(j) { fmt(line(a, j, p1), 4) })
    let (low, arg) = envelope(a, p1)
    println(
      "\{fmt(p1, 2)}  \{vals.join("  ")}  \{fmt(low, 4)}  列\{arg + 1}",
    )
  }
  println("")
  println("== 下側包絡線の折れ点の候補(端点と2直線の交点) ==")
  let cand_p : Array[Double] = [0.0, 1.0]
  let cand_name : Array[String] = ["端点", "端点"]
  for j in 0..<n {
    for k in (j + 1)..<n {
      // 2直線の傾きの差が0でなければ交点を求める
      let dj = a[0][j] - a[1][j]
      let dk = a[0][k] - a[1][k]
      if dj != dk {
        let p1 = (a[1][k] - a[1][j]) / (dj - dk)
        if p1 >= 0.0 && p1 <= 1.0 {
          cand_p.push(p1)
          cand_name.push("列\{j + 1}と列\{k + 1}の交点")
        } else {
          println("列\{j + 1}と列\{k + 1}の交点 p1 = \{fmt(p1, 4)} は範囲の外")
        }
      }
    }
  }
  let mut best_p = 0.0
  let mut best_v = -1.0
  for c in 0..<cand_p.length() {
    let (low, _) = envelope(a, cand_p[c])
    println("p1 = \{fmt(cand_p[c], 4)} (\{cand_name[c]}): 最小値 \{fmt(low, 4)}")
    if low > best_v {
      best_v = low
      best_p = cand_p[c]
    }
  }
  println("")
  println("== 下側包絡線の最大値 ==")
  println("p1 = \{fmt(best_p, 4)} で最大値 \{fmt(best_v, 4)}")
  println(
    "自分の最適戦略: じしん \{fmt(best_p, 4)}、げきりん \{fmt(1.0 - best_p, 4)}",
  )
  let col_vals = Array::makei(n, fn(j) { "列\{j + 1} " + fmt(line(a, j, best_p), 4) })
  println("相手の各行動に対する期待勝率: " + col_vals.join("、"))
  println("")
  // 最大値の点で最小になっている2列(交点をつくる2列)を探す
  let active : Array[Int] = []
  for j in 0..<n {
    if (line(a, j, best_p) - best_v).abs() < 1.0e-9 {
      active.push(j)
    }
  }
  let ja = active[0]
  let jb = active[1]
  println(
    "== 相手の戦略: 列\{ja + 1}と列\{jb + 1}だけを使い、自分の2つの行動を無差別にする ==",
  )
  let qa = (a[1][jb] - a[0][jb]) /
    (a[0][ja] - a[1][ja] - (a[0][jb] - a[1][jb]))
  let q = Array::make(n, 0.0)
  q[ja] = qa
  q[jb] = 1.0 - qa
  println("q = (" + q.map(fn(v) { fmt(v, 4) }).join(", ") + ")")
  let row_vals = Array::makei(2, fn(i) {
    let mut s = 0.0
    for j in 0..<n {
      s = s + a[i][j] * q[j]
    }
    s
  })
  println(
    "自分の各行動の期待勝率: じしん \{fmt(row_vals[0], 4)}、げきりん \{fmt(row_vals[1], 4)}",
  )
  let top = if row_vals[0] > row_vals[1] { row_vals[0] } else { row_vals[1] }
  println("相手が抑え込める自分の勝率 max_i (Aq)_i = \{fmt(top, 4)}")
}
