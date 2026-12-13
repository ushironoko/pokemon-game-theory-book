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
/// 利得行列 a の行の最小値・列の最大値・鞍点を表示する。
/// セルの値は自分(行プレイヤー)の勝率
fn analyze(
  title : String,
  rows : Array[String],
  cols : Array[String],
  a : Array[Array[Double]],
) -> Unit {
  let m = a.length()
  let n = a[0].length()
  println("== \{title} ==")
  // 各行の最小値: その行動を選んだときに保証される勝率
  let row_min = Array::makei(m, fn(i) {
    a[i].fold(init=a[i][0], fn(s, v) { if v < s { v } else { s } })
  })
  // 各列の最大値: 相手がその行動を選んだときに自分が取れる最大の勝率
  let col_max = Array::makei(n, fn(j) {
    let mut best = a[0][j]
    for i in 1..<m {
      if a[i][j] > best {
        best = a[i][j]
      }
    }
    best
  })
  let row_text = Array::makei(m, fn(i) { rows[i] + " " + fmt(row_min[i], 2) })
  let col_text = Array::makei(n, fn(j) { cols[j] + " " + fmt(col_max[j], 2) })
  println("  行の最小値: \{row_text.join(" / ")}")
  println("  列の最大値: \{col_text.join(" / ")}")
  let mut maxmin = row_min[0]
  let mut best_row = 0
  for i in 1..<m {
    if row_min[i] > maxmin {
      maxmin = row_min[i]
      best_row = i
    }
  }
  let mut minmax = col_max[0]
  let mut best_col = 0
  for j in 1..<n {
    if col_max[j] < minmax {
      minmax = col_max[j]
      best_col = j
    }
  }
  println(
    "  マックスミニ \{fmt(maxmin, 2)} (\{rows[best_row]})、ミニマックス \{fmt(minmax, 2)} (\{cols[best_col]})",
  )
  // 鞍点: 行の最小値であり、かつ列の最大値でもあるセル
  let saddles : Array[String] = []
  for i in 0..<m {
    for j in 0..<n {
      if a[i][j] == row_min[i] && a[i][j] == col_max[j] {
        saddles.push("(" + rows[i] + ", " + cols[j] + ") 値 " + fmt(a[i][j], 2))
      }
    }
  }
  if saddles.length() == 0 {
    println("  鞍点: なし (ミニマックス - マックスミニ = \{fmt(minmax - maxmin, 2)})")
  } else {
    println("  鞍点: \{saddles.join(" / ")}")
  }
}

///|
fn main {
  analyze(
    "交代読み (例示のための値)",
    ["じしん", "げきりん"],
    ["居座る", "交代"],
    [[0.80, 0.30], [0.40, 0.75]],
  )
  analyze(
    "最後の1体どうし: ガブリアスが速い",
    ["げきりん", "つるぎのまい"],
    ["げきりん", "りゅうのまい"],
    [[1.0, 1.0], [0.0, 0.0]],
  )
  analyze(
    "最後の1体どうし: ボーマンダが速い",
    ["げきりん", "つるぎのまい"],
    ["げきりん", "りゅうのまい"],
    [[0.0, 1.0], [0.0, 0.0]],
  )
}
