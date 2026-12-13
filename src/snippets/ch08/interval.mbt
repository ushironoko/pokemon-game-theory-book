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
/// 戦略の組 (p, q) の保証区間 [min_j (pᵀA)_j, max_i (Aq)_i]
fn interval(a : Array[Array[Double]], p : Array[Double], q : Array[Double]) -> (Double, Double) {
  let m = a.length()
  let n = a[0].length()
  let mut lower = 0.0
  for j in 0..<n {
    let mut s = 0.0
    for i in 0..<m {
      s = s + p[i] * a[i][j]
    }
    if j == 0 || s < lower {
      lower = s
    }
  }
  let mut upper = 0.0
  for i in 0..<m {
    let mut s = 0.0
    for j in 0..<n {
      s = s + a[i][j] * q[j]
    }
    if i == 0 || s > upper {
      upper = s
    }
  }
  (lower, upper)
}

///|
/// 文字列を右寄せで width 文字にそろえる
fn pad(s : String, width : Int) -> String {
  let mut out = s
  while out.length() < width {
    out = " " + out
  }
  out
}

///|
/// 検算する候補: 名前、自分の戦略、相手の戦略、ソルバーが報告した値
struct Candidate {
  name : String
  p : Array[Double]
  q : Array[Double]
  claimed : Double
}

///|
fn main {
  // 交代読みの利得行列(セルは自分の勝率。例示のための値)
  let a : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75]]
  let v = 48.0 / 85.0
  let p_star = [7.0 / 17.0, 10.0 / 17.0]
  let q_star = [9.0 / 17.0, 8.0 / 17.0]
  let half = [0.5, 0.5]
  // 仮想プレイを1000回行ったときの経験分布(7章の実験の値)
  let p_fp = [0.417, 0.583]
  let q_fp = [0.508, 0.492]
  let pay = fn(p : Array[Double], q : Array[Double]) {
    let mut s = 0.0
    for i in 0..<2 {
      for j in 0..<2 {
        s = s + p[i] * a[i][j] * q[j]
      }
    }
    s
  }
  let cands = [
    { name: "A 均衡      ", p: p_star, q: q_star, claimed: v },
    { name: "B 一様      ", p: half, q: half, claimed: pay(half, half) },
    { name: "C じしん固定", p: [1.0, 0.0], q: q_star, claimed: pay([1.0, 0.0], q_star) },
    { name: "D 値だけ誤り", p: [0.9, 0.1], q: q_star, claimed: 0.10 },
    { name: "E 仮想プレイ", p: p_fp, q: q_fp, claimed: pay(p_fp, q_fp) },
  ]
  // pkdx の検算の許容誤差: 1e-9 に、行列の値の絶対値の最大(1 を上限)を掛ける
  let mut scale = 0.0
  for row in a {
    for x in row {
      scale = if x.abs() > scale { x.abs() } else { scale }
    }
  }
  let verify_tol = 1.0e-9 * (if scale < 1.0 { scale } else { 1.0 })
  let fallback_tol = 0.05
  println("== 候補の保証区間(値 v = " + fmt(v, 6) + ") ==")
  println("候補         | 報告された値 |     下側 |     上側 | 搾取可能性 | v は区間内か")
  for c in cands {
    let (lower, upper) = interval(a, c.p, c.q)
    let v_in = if v >= lower - verify_tol && v <= upper + verify_tol { "はい" } else { "いいえ" }
    println(
      c.name + " | " + pad(fmt(c.claimed, 6), 12) + " | " + fmt(lower, 6) + " | " +
      fmt(upper, 6) + " | " + pad(fmt(upper - lower, 6), 10) + " | " + v_in,
    )
  }
  println("")
  println("== 判定(検算の許容誤差 = \{verify_tol}) ==")
  println("候補         | 値が区間内 | 幅 ≦ 許容 | 搾取可能性 < 0.05 | 搾取可能性(丸めない値)")
  for c in cands {
    let (lower, upper) = interval(a, c.p, c.q)
    let expl = upper - lower
    let inside = c.claimed >= lower - verify_tol && c.claimed <= upper + verify_tol
    let narrow = expl <= verify_tol
    let loose = expl < fallback_tol
    let yn = fn(b : Bool) { if b { "はい  " } else { "いいえ" } }
    println(
      c.name + " | " + yn(inside) + "     | " + yn(narrow) + "    | " + yn(loose) +
      "            | \{expl}",
    )
  }
}
