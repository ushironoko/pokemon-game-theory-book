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
/// 戦略の組 (p, q) の搾取可能性: max_i (Aq)_i - min_j (pᵀA)_j
fn exploitability(
  a : Array[Array[Double]],
  p : Array[Double],
  q : Array[Double],
) -> Double {
  let m = a.length()
  let n = a[0].length()
  let mut best_row = -1.0e300
  for i in 0..<m {
    let mut s = 0.0
    for j in 0..<n {
      s = s + a[i][j] * q[j]
    }
    if s > best_row {
      best_row = s
    }
  }
  let mut best_col = 1.0e300
  for j in 0..<n {
    let mut s = 0.0
    for i in 0..<m {
      s = s + p[i] * a[i][j]
    }
    if s < best_col {
      best_col = s
    }
  }
  best_row - best_col
}

///|
/// 後悔マッチング: 累積後悔の正の部分に比例した確率。正の部分がなければ一様
fn regret_matching(regret : Array[Double]) -> Array[Double] {
  let pos = regret.map(fn(r) { if r > 0.0 { r } else { 0.0 } })
  let total = pos.fold(init=0.0, fn(s, r) { s + r })
  if total > 0.0 {
    pos.map(fn(r) { r / total })
  } else {
    regret.map(fn(_) { 1.0 / regret.length().to_double() })
  }
}

///|
/// 自己対戦で後悔マッチングを t_max 回繰り返し、checkpoints の回の状態を2つの表で表示する
fn run(a : Array[Array[Double]], t_max : Int, checkpoints : Array[Int]) -> Unit {
  let m = a.length()
  let n = a[0].length()
  let reg_p = Array::make(m, 0.0)
  let reg_q = Array::make(n, 0.0)
  let sum_p = Array::make(m, 0.0)
  let sum_q = Array::make(n, 0.0)
  let strat_lines : Array[String] = []
  let regret_lines : Array[String] = []
  let mut next = 0
  for t in 1..=t_max {
    let p = regret_matching(reg_p)
    let q = regret_matching(reg_q)
    // 各行動の期待勝率: 自分は (Aq)_i、相手は (pᵀA)_j
    let row_val = Array::makei(m, fn(i) {
      let mut s = 0.0
      for j in 0..<n {
        s = s + a[i][j] * q[j]
      }
      s
    })
    let col_val = Array::makei(n, fn(j) {
      let mut s = 0.0
      for i in 0..<m {
        s = s + p[i] * a[i][j]
      }
      s
    })
    // 実際の期待勝率 pᵀAq
    let mut cur = 0.0
    for i in 0..<m {
      cur = cur + p[i] * row_val[i]
    }
    // 後悔 = その行動に固定していた場合の利得 - 実際の期待利得
    // 相手は自分の勝率を下げたいので、符号を反転する
    for i in 0..<m {
      reg_p[i] = reg_p[i] + (row_val[i] - cur)
      sum_p[i] = sum_p[i] + p[i]
    }
    for j in 0..<n {
      reg_q[j] = reg_q[j] + (cur - col_val[j])
      sum_q[j] = sum_q[j] + q[j]
    }
    if next < checkpoints.length() && t == checkpoints[next] {
      next = next + 1
      let tt = t.to_double()
      let avg_p = sum_p.map(fn(x) { x / tt })
      let avg_q = sum_q.map(fn(x) { x / tt })
      // 外部後悔: 最もよい1つの行動に固定した場合との差を回数で割った値
      let rp = reg_p.fold(init=-1.0e300, fn(b, r) { if r > b { r } else { b } }) / tt
      let rq = reg_q.fold(init=-1.0e300, fn(b, r) { if r > b { r } else { b } }) / tt
      strat_lines.push(
        "\{t}\t" +
        fmt(avg_p[0], 4) +
        "\t" +
        fmt(avg_q[0], 4) +
        "\t" +
        fmt(p[0], 4) +
        "\t" +
        fmt(q[0], 4),
      )
      regret_lines.push(
        "\{t}\t" +
        fmt(rp, 6) +
        "\t" +
        fmt(rq, 6) +
        "\t" +
        fmt(rp + rq, 6) +
        "\t" +
        fmt(exploitability(a, avg_p, avg_q), 6),
      )
    }
  }
  println("== 平均戦略と最終反復 ==")
  println("回数\t平均じしん\t平均居座る\t最終じしん\t最終居座る")
  for line in strat_lines {
    println(line)
  }
  println("")
  println("== 平均後悔と搾取可能性 ==")
  println("回数\t自分の平均後悔\t相手の平均後悔\t後悔の和\t搾取可能性")
  for line in regret_lines {
    println(line)
  }
}

///|
fn main {
  // 交代読みの利得行列(例示のための値)。行: じしん, げきりん / 列: 居座る, 交代
  let a = [[0.80, 0.30], [0.40, 0.75]]
  println("均衡: じしん 7/17 = " + fmt(7.0 / 17.0, 4) + ", 居座る 9/17 = " + fmt(9.0 / 17.0, 4))
  println("")
  run(a, 100000, [1, 10, 100, 1000, 10000, 100000])
}
