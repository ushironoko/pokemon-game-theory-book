///|
/// nash-mbt の SADDLE_TOL と同じ値
const SADDLE_TOL : Double = 1.0e-10

///|
/// nash-mbt の detect_pure_saddle と同じ手順で鞍点を探す。
/// 許容誤差 tol を引数にして、0 と SADDLE_TOL の結果を比べられるようにしている
fn detect_pure_saddle(a : Array[Array[Double]], tol : Double) -> (Int, Int, Double)? {
  let rows = a.length()
  let cols = a[0].length()
  // 行の最小値が最大になる行
  let mut best_row = 0
  let mut best_row_min = a[0][0]
  for c in 0..<cols {
    if a[0][c] < best_row_min {
      best_row_min = a[0][c]
    }
  }
  for r in 1..<rows {
    let mut row_min = a[r][0]
    for c in 1..<cols {
      if a[r][c] < row_min {
        row_min = a[r][c]
      }
    }
    if row_min > best_row_min {
      best_row_min = row_min
      best_row = r
    }
  }
  // 列の最大値が最小になる列
  let mut best_col = 0
  let mut best_col_max = a[0][0]
  for r in 0..<rows {
    if a[r][0] > best_col_max {
      best_col_max = a[r][0]
    }
  }
  for c in 1..<cols {
    let mut col_max = a[0][c]
    for r in 1..<rows {
      if a[r][c] > col_max {
        col_max = a[r][c]
      }
    }
    if col_max < best_col_max {
      best_col_max = col_max
      best_col = c
    }
  }
  let gap = best_col_max - best_row_min
  println("  マックスミニ = \{best_row_min}")
  println("  ミニマックス = \{best_col_max}")
  println("  差 gap = \{gap}")
  if gap <= tol {
    Some((best_row, best_col, (best_row_min + best_col_max) / 2.0))
  } else {
    None
  }
}

///|
fn report(a : Array[Array[Double]], tol : Double) -> Unit {
  println("== 許容誤差 \{tol} で判定する ==")
  match detect_pure_saddle(a, tol) {
    Some((i, j, v)) => println("  鞍点あり: 行 \{i}、列 \{j}、値 \{v}")
    None => println("  鞍点なし")
  }
}

///|
fn main {
  // 同じ勝率 0.3 を、直接書いたセルと、0.1 と 0.2 の場合の和として計算したセル
  let summed = 0.1 + 0.2
  println("== 2つのセルの値 ==")
  println("  直接書いた 0.3     : \{0.3}")
  println("  0.1 + 0.2 で計算   : \{summed}")
  let a : Array[Array[Double]] = [[0.3, 0.6], [summed, 0.25]]
  report(a, 0.0)
  report(a, SADDLE_TOL)
}
