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
/// 自分の行動 i が行動 k を弱支配するか(すべての列で以上、少なくとも1列で高い)
fn row_weakly_dominates(
  a : Array[Array[Double]],
  cols : Array[Int],
  i : Int,
  k : Int,
) -> Bool {
  cols.iter().all(fn(j) { a[i][j] >= a[k][j] }) &&
  cols.iter().any(fn(j) { a[i][j] > a[k][j] })
}

///|
/// 相手の行動 j が行動 l を弱支配するか(すべての行で自分の勝率が以下、少なくとも1行で低い)
fn col_weakly_dominates(
  a : Array[Array[Double]],
  rows : Array[Int],
  j : Int,
  l : Int,
) -> Bool {
  rows.iter().all(fn(i) { a[i][j] <= a[i][l] }) &&
  rows.iter().any(fn(i) { a[i][j] < a[i][l] })
}

///|
/// 添字の一覧から、残っているものだけを集める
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
/// いま弱支配されている行動の名前を、行(自分)と列(相手)の順に集める
fn dominated_now(
  a : Array[Array[Double]],
  names : Array[String],
  row_alive : Array[Bool],
  col_alive : Array[Bool],
) -> Array[String] {
  let m = row_alive.length()
  let rows = alive_list(row_alive)
  let cols = alive_list(col_alive)
  let result : Array[String] = []
  for k in rows {
    if rows.iter().any(fn(i) { i != k && row_weakly_dominates(a, cols, i, k) }) {
      result.push(names[k])
    }
  }
  for l in cols {
    if cols.iter().any(fn(j) { j != l && col_weakly_dominates(a, rows, j, l) }) {
      result.push(names[m + l])
    }
  }
  result
}

///|
/// 残っている行動を表示する
fn show_rest(
  a : Array[Array[Double]],
  names : Array[String],
  row_alive : Array[Bool],
  col_alive : Array[Bool],
) -> Unit {
  let m = row_alive.length()
  let rows = alive_list(row_alive)
  let cols = alive_list(col_alive)
  let r = rows.map(fn(k) { names[k] }).join(", ")
  let c = cols.map(fn(j) { names[m + j] }).join(", ")
  let cells = rows
    .map(fn(i) { cols.map(fn(j) { fmt(a[i][j], 2) }).join(", ") })
    .join(" / ")
  println("  残った行動: 自分 {\{r}}、相手 {\{c}}、残ったセルの勝率 \{cells}")
}

///|
/// 弱支配される行動を消す。priority が空でなければ、その順で1つずつ消す。
/// 空なら、その時点で弱支配される行動をすべて同時に消す
fn eliminate_weak(
  a : Array[Array[Double]],
  names : Array[String],
  priority : Array[String],
) -> Unit {
  let m = a.length()
  let row_alive = Array::make(m, true)
  let col_alive = Array::make(a[0].length(), true)
  let mut step = 1
  while true {
    let dom = dominated_now(a, names, row_alive, col_alive)
    if dom.length() == 0 {
      break
    }
    let targets : Array[String] = []
    if priority.length() == 0 {
      for d in dom {
        targets.push(d)
      }
    } else {
      let mut picked = false
      for name in priority {
        if !picked && dom.contains(name) {
          targets.push(name)
          picked = true
        }
      }
    }
    println(
      "  \{step}. 弱支配されている行動 {\{dom.join(", ")}} のうち {\{targets.join(", ")}} を消す",
    )
    for t in targets {
      for k in 0..<names.length() {
        if names[k] == t {
          if k < m {
            row_alive[k] = false
          } else {
            col_alive[k - m] = false
          }
        }
      }
    }
    step = step + 1
  }
  show_rest(a, names, row_alive, col_alive)
}

///|
fn main {
  // 行が自分の行動 a, b, c、列が相手の行動 x, y。セルは自分の勝率(例示のための値)
  let a : Array[Array[Double]] = [[0.6, 0.4], [0.6, 0.6], [0.4, 0.6]]
  let names = ["a", "b", "c", "x", "y"]
  println("== 順序1: a を先に消す ==")
  eliminate_weak(a, names, ["a", "y", "c", "x", "b"])
  println("")
  println("== 順序2: c を先に消す ==")
  eliminate_weak(a, names, ["c", "x", "a", "y", "b"])
  println("")
  println("== 順序3: 弱支配される行動をすべて同時に消す ==")
  eliminate_weak(a, names, [])
}
