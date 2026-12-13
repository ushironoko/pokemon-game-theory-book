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
/// 表示上の幅が w になるよう左に空白を足す(全角の文字は幅2と数える)
fn pad(s : String, w : Int) -> String {
  let mut width = 0
  for c in s {
    width = width + (if c.to_int() > 127 { 2 } else { 1 })
  }
  let mut r = s
  for _ in width..<w {
    r = " " + r
  }
  r
}

///|
/// 表を表示する。basis[r] は r 行目の基底変数の列番号
fn print_tableau(
  t : Array[Array[Double]],
  basis : Array[Int],
  labels : Array[String],
) -> Unit {
  let m = basis.length()
  let width = t[0].length()
  let mut header = pad("基底", 6)
  for c in 0..<(width - 1) {
    header = header + pad(labels[c], 9)
  }
  println(header + pad("右辺", 9))
  for r in 0..=m {
    let name = if r < m { labels[basis[r]] } else { "目的" }
    let mut line = pad(name, 6)
    for c in 0..<width {
      line = line + pad(fmt(t[r][c], 4), 9)
    }
    println(line)
  }
}

///|
fn main {
  // 行: じしん, げきりん, つるぎのまい / 列: 居座る, カイリューに交代
  let a : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75], [0.55, 0.50]]
  let row_names = ["じしん", "げきりん", "つるぎのまい"]
  let col_names = ["居座る", "カイリューに交代"]
  let m = a.length()
  let n = a[0].length()
  // すべての成分が1以上になるように k だけずらす
  let mut min_e = a[0][0]
  for i in 0..<m {
    for j in 0..<n {
      if a[i][j] < min_e {
        min_e = a[i][j]
      }
    }
  }
  let k = if min_e < 1.0 { 1.0 - min_e } else { 0.0 }
  println("== ずらした行列 A' = A + \{fmt(k, 2)} ==")
  for i in 0..<m {
    println(
      pad(row_names[i], 12) +
      ": " +
      Array::makei(n, fn(j) { fmt(a[i][j] + k, 2) }).join("  "),
    )
  }
  println("")
  // 表の列: 0..n が x、n..n+m がスラック変数 z、最後が右辺。最後の行が目的行
  let width = n + m + 1
  let t : Array[Array[Double]] = Array::makei(m + 1, fn(_) {
    Array::make(width, 0.0)
  })
  for i in 0..<m {
    for j in 0..<n {
      t[i][j] = a[i][j] + k
    }
    t[i][n + i] = 1.0
    t[i][width - 1] = 1.0
  }
  for j in 0..<n {
    t[m][j] = -1.0
  }
  let labels = Array::makei(n + m, fn(c) {
    if c < n {
      "x\{c + 1}"
    } else {
      "z\{c - n + 1}"
    }
  })
  // 原点 x = 0 が実行可能なので、スラック変数を最初の基底にできる
  let basis = Array::makei(m, fn(i) { n + i })
  println("== 初期の表(x = 0、z = 1) ==")
  print_tableau(t, basis, labels)
  let mut step = 0
  while true {
    // 入る列: 目的行が負の列のうち番号が最小のもの(ブランドの規則)
    let mut enter = -1
    for c in 0..<(n + m) {
      if t[m][c] < -1.0e-9 {
        enter = c
        break
      }
    }
    if enter < 0 {
      break
    }
    // 出る行: 右辺 / 係数 の比が最小の行。比が同じなら基底変数の番号が小さい行
    let mut leave = -1
    let mut best = 0.0
    let ratios : Array[String] = []
    for r in 0..<m {
      if t[r][enter] > 1.0e-12 {
        let ratio = t[r][width - 1] / t[r][enter]
        ratios.push(labels[basis[r]] + " " + fmt(ratio, 4))
        if leave < 0 ||
          ratio < best - 1.0e-12 ||
          (ratio < best + 1.0e-12 && basis[r] < basis[leave]) {
          leave = r
          best = ratio
        }
      }
    }
    if leave < 0 {
      println("目的関数の値はいくらでも大きくなる(非有界)")
      break
    }
    step = step + 1
    println("")
    println(
      "== ピボット\{step}: \{labels[enter]} が基底に入り、\{labels[basis[leave]]} が出る ==",
    )
    println("比(右辺 / \{labels[enter]} の係数): " + ratios.join("、"))
    // ピボット: 出る行を係数で割り、他の行から入る列の成分を消す
    let pv = t[leave][enter]
    for c in 0..<width {
      t[leave][c] = t[leave][c] / pv
    }
    for r in 0..=m {
      if r != leave {
        let f = t[r][enter]
        if f != 0.0 {
          for c in 0..<width {
            t[r][c] = t[r][c] - f * t[leave][c]
          }
        }
      }
    }
    basis[leave] = enter
    print_tableau(t, basis, labels)
  }
  println("")
  println("== 最適な表から解を読む ==")
  let x = Array::make(n, 0.0)
  for r in 0..<m {
    if basis[r] < n {
      x[basis[r]] = t[r][width - 1]
    }
  }
  // 双対変数 y_i は、スラック変数 z_i の列の目的行の値
  let y = Array::makei(m, fn(i) { t[m][n + i] })
  let sx = x.fold(init=0.0, fn(s, v) { s + v })
  let sy = y.fold(init=0.0, fn(s, v) { s + v })
  println(
    "主問題の解 x = (" +
    x.map(fn(v) { fmt(v, 4) }).join(", ") +
    ")、Σx = \{fmt(sx, 4)}",
  )
  println(
    "双対変数 y = (" +
    y.map(fn(v) { fmt(v, 4) }).join(", ") +
    ")、Σy = \{fmt(sy, 4)}",
  )
  println("目的行の右辺 = \{fmt(t[m][width - 1], 4)}")
  println(
    "ずらした行列の値 1 / Σx = \{fmt(1.0 / sx, 4)}、元の値 v = 1 / Σx - \{fmt(k, 2)} = \{fmt(1.0 / sx - k, 4)}",
  )
  println(
    "列プレイヤーの戦略 q = x / Σx: " +
    Array::makei(n, fn(j) { col_names[j] + " " + fmt(x[j] / sx, 4) }).join(
      "、",
    ),
  )
  println(
    "行プレイヤーの戦略 p = y / Σy: " +
    Array::makei(m, fn(i) { row_names[i] + " " + fmt(y[i] / sy, 4) }).join(
      "、",
    ),
  )
}
