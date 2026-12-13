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
/// 常用対数 lg で表した個数を文字列にする(10^12 以上は 10 の累乗で書く)
fn show_count(lg : Double) -> String {
  if lg < 12.0 {
    fmt(@math.pow(10.0, lg), 0)
  } else {
    "10^" + fmt(lg, 1)
  }
}

///|
fn main {
  let ln10 = @math.ln(10.0)
  println("== 毎ターン両者が同時に k 択を選び、それを T ターン続けるゲーム(片方のプレイヤーから見た数) ==")
  for k in [2, 3] {
    let lk = @math.ln(k.to_double()) / ln10
    // reduced_lg は縮約した純粋戦略の数の常用対数。R(T) = k × R(T-1)^k
    let mut reduced_lg = 0.0
    let mut info_sets = 0
    let mut histories = 1
    for t in 1..<7 {
      // t ターン目の始まりの履歴の数だけ、自分の情報集合が増える
      info_sets = info_sets + histories
      histories = histories * k * k
      reduced_lg = lk + k.to_double() * reduced_lg
      let pure_lg = info_sets.to_double() * lk
      let sequences = 1 + k * info_sets
      if k == 3 && t > 4 {
        continue
      }
      println(
        "k=\{k} T=\{t}: 終端節点 \{histories}, 情報集合 \{info_sets}, 純粋戦略 \{show_count(pure_lg)}, 縮約した純粋戦略 \{show_count(reduced_lg)}, 系列 \{sequences}",
      )
    }
  }
}
