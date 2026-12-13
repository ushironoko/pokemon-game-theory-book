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
/// 残っている行動の添字の一覧
fn alive_list(alive : Array[Bool]) -> Array[Int] {
  let result : Array[Int] = []
  for k in 0..<alive.length() {
    if alive[k] {
      result.push(k)
    }
  }
  result
}

///|
/// 自分の行動 i が行動 k を強支配するか(残っているすべての列で勝率が高いか)
fn row_dominates(
  a : Array[Array[Double]],
  cols : Array[Int],
  i : Int,
  k : Int,
) -> Bool {
  cols.iter().all(fn(j) { a[i][j] > a[k][j] })
}

///|
/// 相手の行動 j が行動 l を強支配するか(残っているすべての行で自分の勝率が低いか)
fn col_dominates(
  a : Array[Array[Double]],
  rows : Array[Int],
  j : Int,
  l : Int,
) -> Bool {
  rows.iter().all(fn(i) { a[i][j] < a[i][l] })
}

///|
/// 強支配される行動を1つずつ消していき、消した理由と残った行動を表示する
fn eliminate(
  a : Array[Array[Double]],
  row_names : Array[String],
  col_names : Array[String],
) -> Unit {
  let row_alive = Array::make(row_names.length(), true)
  let col_alive = Array::make(col_names.length(), true)
  let mut step = 1
  while true {
    let rows = alive_list(row_alive)
    let cols = alive_list(col_alive)
    let mut done = false
    // 自分の行動から探す
    for k in rows {
      for i in rows {
        if !done && i != k && row_dominates(a, cols, i, k) {
          let detail = cols
            .map(fn(j) { "\{fmt(a[k][j], 2)} < \{fmt(a[i][j], 2)}" })
            .join(", ")
          println(
            "\{step}. 自分の \{row_names[k]} を消す(\{row_names[i]} に強支配される: \{detail})",
          )
          row_alive[k] = false
          done = true
        }
      }
    }
    // 次に相手の行動を探す
    if !done {
      for l in cols {
        for j in cols {
          if !done && j != l && col_dominates(a, rows, j, l) {
            let detail = rows
              .map(fn(i) { "\{fmt(a[i][l], 2)} > \{fmt(a[i][j], 2)}" })
              .join(", ")
            println(
              "\{step}. 相手の \{col_names[l]} を消す(\{col_names[j]} に強支配される: \{detail})",
            )
            col_alive[l] = false
            done = true
          }
        }
      }
    }
    if !done {
      break
    }
    step = step + 1
  }
  let rest_rows = alive_list(row_alive).map(fn(k) { row_names[k] }).join(", ")
  let rest_cols = alive_list(col_alive).map(fn(j) { col_names[j] }).join(", ")
  println("残った行動: 自分 {\{rest_rows}}、相手 {\{rest_cols}}")
}

///|
fn main {
  println("== 交代読みに つるぎのまい と ストーンエッジ を加えた 4×2 ==")
  // セルは自分の勝率(例示のための値)
  eliminate(
    [[0.80, 0.30], [0.40, 0.75], [0.55, 0.50], [0.35, 0.70]],
    ["じしん", "げきりん", "つるぎのまい", "ストーンエッジ"],
    ["居座る", "交代"],
  )
  println("")
  println("== 先発の選び合い 3×3 ==")
  // 行は自分の先発候補、列は相手の先発候補。セルは自分の勝率(例示のための値)
  eliminate(
    [[0.60, 0.55, 0.65], [0.45, 0.50, 0.75], [0.50, 0.50, 0.30]],
    ["A", "B", "C"],
    ["X", "Y", "Z"],
  )
}
