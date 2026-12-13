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
/// 連立1次方程式 m x = rhs をガウスの消去法(部分ピボット選択)で解く。解が1つに決まらなければ None
fn solve_linear(m : Array[Array[Double]], rhs : Array[Double]) -> Array[Double]? {
  let n = rhs.length()
  let t = Array::makei(n, fn(i) {
    Array::makei(n + 1, fn(j) { if j < n { m[i][j] } else { rhs[i] } })
  })
  for c in 0..<n {
    let mut piv = c
    for r in (c + 1)..<n {
      if t[r][c].abs() > t[piv][c].abs() {
        piv = r
      }
    }
    if t[piv][c].abs() < 1.0e-12 {
      return None
    }
    let tmp = t[c]
    t[c] = t[piv]
    t[piv] = tmp
    for r in 0..<n {
      if r != c {
        let f = t[r][c] / t[c][c]
        for k in c..<(n + 1) {
          t[r][k] = t[r][k] - f * t[c][k]
        }
      }
    }
  }
  Some(Array::makei(n, fn(i) { t[i][n] / t[i][i] }))
}

///|
/// ビット列 mask で表した台を、添字の配列にする
fn members(mask : Int, n : Int) -> Array[Int] {
  let out : Array[Int] = []
  for i in 0..<n {
    if ((mask >> i) & 1) == 1 {
      out.push(i)
    }
  }
  out
}

///|
/// 台 own の上の確率を、相手の台 other の行動が無差別になるように決める。
/// pay[x][y] は、こちらが x、相手が y を選んだときの相手の利得。
/// 未知数は own の確率と相手の利得 w で、
/// 「other の各行動で相手の期待利得が w」と「確率の和が1」を連立させる
fn indifferent_mix(
  pay : Array[Array[Double]],
  own : Array[Int],
  other : Array[Int],
  size : Int,
) -> Array[Double]? {
  let k = own.length()
  let m : Array[Array[Double]] = []
  let rhs : Array[Double] = []
  for y in other {
    let row = Array::makei(k + 1, fn(c) { if c < k { pay[own[c]][y] } else { -1.0 } })
    m.push(row)
    rhs.push(0.0)
  }
  m.push(Array::makei(k + 1, fn(c) { if c < k { 1.0 } else { 0.0 } }))
  rhs.push(1.0)
  match solve_linear(m, rhs) {
    None => None
    Some(x) => {
      let full = Array::make(size, 0.0)
      for c in 0..<k {
        if x[c] < 1.0e-9 {
          return None
        }
        full[own[c]] = x[c]
      }
      Some(full)
    }
  }
}

///|
/// 行列 a の転置
fn transpose(a : Array[Array[Double]]) -> Array[Array[Double]] {
  Array::makei(a[0].length(), fn(j) { Array::makei(a.length(), fn(i) { a[i][j] }) })
}

///|
/// 混合戦略の組 (p, q) のときの、各プレイヤーの期待利得と、
/// 1人だけ戦略を変えて増やせる利得の最大値を返す
fn check(
  a : Array[Array[Double]],
  b : Array[Array[Double]],
  p : Array[Double],
  q : Array[Double],
) -> (Double, Double, Double, Double) {
  let m = a.length()
  let n = a[0].length()
  let mut u1 = 0.0
  let mut u2 = 0.0
  let mut best1 = -1.0e300
  let mut best2 = -1.0e300
  for i in 0..<m {
    let mut s = 0.0
    for j in 0..<n {
      s = s + a[i][j] * q[j]
      u1 = u1 + p[i] * a[i][j] * q[j]
      u2 = u2 + p[i] * b[i][j] * q[j]
    }
    if s > best1 {
      best1 = s
    }
  }
  for j in 0..<n {
    let mut s = 0.0
    for i in 0..<m {
      s = s + p[i] * b[i][j]
    }
    if s > best2 {
      best2 = s
    }
  }
  (u1, u2, best1 - u1, best2 - u2)
}

///|
/// 台の列挙: 大きさの等しい台の組 (I, J) ごとに無差別の条件を解き、
/// 確率が正で、台の外の行動で得をしないものを均衡として集める(非退化を仮定する)
fn support_enumeration(
  a : Array[Array[Double]],
  b : Array[Array[Double]],
) -> (Int, Array[(Array[Double], Array[Double])]) {
  let m = a.length()
  let n = a[0].length()
  let at = transpose(a)
  let found : Array[(Array[Double], Array[Double])] = []
  let mut pairs = 0
  for mi in 1..<(1 << m) {
    for mj in 1..<(1 << n) {
      let rows = members(mi, m)
      let cols = members(mj, n)
      if rows.length() == cols.length() {
        pairs = pairs + 1
        // p は相手(列)の利得 B を無差別にし、q は自分(行)の利得 A を無差別にする
        match (indifferent_mix(b, rows, cols, m), indifferent_mix(at, cols, rows, n)) {
          (Some(p), Some(q)) => {
            let (_, _, g1, g2) = check(a, b, p, q)
            if g1 < 1.0e-9 && g2 < 1.0e-9 {
              found.push((p, q))
            }
          }
          _ => ()
        }
      }
    }
  }
  (pairs, found)
}

///|
fn show(names : Array[String], x : Array[Double]) -> String {
  Array::makei(names.length(), fn(i) { "\{names[i]} \{fmt(x[i], 4)}" }).join(", ")
}

///|
fn report(
  title : String,
  rn : Array[String],
  cn : Array[String],
  a : Array[Array[Double]],
  b : Array[Array[Double]],
) -> Array[(Array[Double], Array[Double])] {
  let (pairs, eqs) = support_enumeration(a, b)
  println("== \{title} ==")
  println("  台の組 \{pairs} 通りを調べ、均衡は \{eqs.length()} 個")
  for k in 0..<eqs.length() {
    let (p, q) = eqs[k]
    let (u1, u2, g1, g2) = check(a, b, p, q)
    println("  均衡\{k + 1}: 自分(\{show(rn, p)}) 相手(\{show(cn, q)})")
    println(
      "         利得(自分 \{fmt(u1, 4)}, 相手 \{fmt(u2, 4)}) 逸脱で増やせる利得(自分 \{fmt(g1, 4)}, 相手 \{fmt(g2, 4)})",
    )
  }
  eqs
}

///|
/// 指数表記の文字列(大きな数の表示用)
fn sci(x : Double) -> String {
  let e = (@math.ln(x) / @math.ln(10.0) + 1.0e-12).floor()
  "\{fmt(x / @math.pow(10.0, e), 2)}e\{e.to_int()}"
}

///|
fn main {
  // 利得はすべて例示のための値。a が自分(行)の利得、b が相手(列)の利得
  let two = ["共有", "秘匿"]
  report(
    "囚人のジレンマ(構築の情報交換)",
    two,
    two,
    [[3.0, 0.0], [5.0, 1.0]],
    [[3.0, 5.0], [0.0, 1.0]],
  )
  |> ignore
  let xy = ["X", "Y"]
  let pa : Array[Array[Double]] = [[3.0, 0.0], [0.0, 2.0]]
  let pb : Array[Array[Double]] = [[2.0, 0.0], [0.0, 3.0]]
  let eqs = report("練習の調整(対面 X と対面 Y)", xy, xy, pa, pb)
  // 均衡1(X, X)の自分の戦略と、均衡2(Y, Y)の相手の戦略を組み合わせる
  let (p1, _) = eqs[0]
  let (_, q2) = eqs[1]
  let (u1, u2, g1, g2) = check(pa, pb, p1, q2)
  println("  均衡1の自分と均衡2の相手を組み合わせると:")
  println(
    "         利得(自分 \{fmt(u1, 4)}, 相手 \{fmt(u2, 4)}) 逸脱で増やせる利得(自分 \{fmt(g1, 4)}, 相手 \{fmt(g2, 4)})",
  )
  let t3 = ["テーマ1", "テーマ2", "テーマ3"]
  report(
    "3つのテーマの練習の調整",
    t3,
    t3,
    [[3.0, 0.0, 0.0], [0.0, 2.0, 0.0], [0.0, 0.0, 1.0]],
    [[1.0, 0.0, 0.0], [0.0, 2.0, 0.0], [0.0, 0.0, 3.0]],
  )
  |> ignore
  let abc = ["A", "B", "C"]
  report(
    "練習の読み合い(自分はミラー、相手は有利な対面を望む)",
    abc,
    abc,
    [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]],
    [[0.0, 1.0, 0.0], [0.0, 0.0, 1.0], [1.0, 0.0, 0.0]],
  )
  |> ignore
  // 交代読み(例示のための値)。相手の利得は 1 - 自分の勝率
  let za : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75]]
  let zb = za.map(fn(row) { row.map(fn(w) { 1.0 - w }) })
  report("交代読み(定和)", ["じしん", "げきりん"], ["居座る", "交代"], za, zb) |> ignore
  println("== n×n のゲームで調べる台の組の数 ==")
  for n in [2, 3, 5, 10, 20, 60] {
    // C(2n, n) - 1 を Double で計算する
    let mut c = 1.0
    for i in 1..<(n + 1) {
      c = c * (n + i).to_double() / i.to_double()
    }
    let shown = if c < 1.0e12 { fmt(c - 1.0, 0) } else { sci(c - 1.0) }
    println("  n = \{n}: \{shown}")
  }
}
