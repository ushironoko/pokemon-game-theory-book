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
/// 行ベクトル x と行列 w の積 xᵀW
fn vec_mat(x : Array[Double], w : Array[Array[Double]]) -> Array[Double] {
  Array::makei(w[0].length(), fn(c) {
    let mut s = 0.0
    for r in 0..<x.length() {
      s = s + x[r] * w[r][c]
    }
    s
  })
}

///|
/// 内積
fn dot(a : Array[Double], b : Array[Double]) -> Double {
  let mut s = 0.0
  for i in 0..<a.length() {
    s = s + a[i] * b[i]
  }
  s
}

///|
/// ソフトマックス関数
fn softmax(z : Array[Double]) -> Array[Double] {
  let mut mx = z[0]
  for v in z {
    if v > mx {
      mx = v
    }
  }
  let e = z.map(fn(v) { @math.exp(v - mx) })
  let s = e.fold(init=0.0, fn(acc, v) { acc + v })
  e.map(fn(v) { v / s })
}

///|
fn vec_str(v : Array[Double]) -> String {
  "(" + v.map(fn(x) { fmt(x, 2) }).join(", ") + ")"
}

///|
/// 1つの注意機構: 現在のトークンのクエリで過去のトークンを重み付けし、バリューを平均する
fn attention(
  query_token : Array[Double],
  past : Array[Array[Double]],
  wq : Array[Array[Double]],
  wk : Array[Array[Double]],
  wv : Array[Array[Double]],
) -> (Array[Double], Array[Double], Array[Double]) {
  let q = vec_mat(query_token, wq)
  let dk = q.length().to_double()
  let scores = past.map(fn(x) { dot(q, vec_mat(x, wk)) / dk.sqrt() })
  let weights = softmax(scores)
  let out = Array::make(wv[0].length(), 0.0)
  for t in 0..<past.length() {
    let v = vec_mat(past[t], wv)
    for c in 0..<v.length() {
      out[c] = out[c] + weights[t] * v[c]
    }
  }
  (scores, weights, out)
}

///|
fn main {
  // 埋め込みの4成分: [交代読みの局面, それ以外の局面, 居座った, 交代した]
  let situation = ["交代読み", "それ以外"]
  let action = ["居座る", "交代  "]
  // 相手の過去7ターン (局面, 行動)。例示のための列
  let history = [(0, 1), (1, 0), (1, 0), (0, 1), (1, 0), (0, 0), (1, 0)]
  let past = history.map(fn(h) {
    let (s, a) = h
    let x = Array::make(4, 0.0)
    x[s] = 1.0
    x[2 + a] = 1.0
    x
  })
  // 現在のトークン: 交代読みの局面で、相手の行動はまだわからない
  let now = [1.0, 0.0, 0.0, 0.0]
  let wk = [[1.0, 0.0], [0.0, 1.0], [0.0, 0.0], [0.0, 0.0]]
  let wv = [[0.0, 0.0], [0.0, 0.0], [1.0, 0.0], [0.0, 1.0]]
  let wq = [[3.0, 0.0], [0.0, 3.0], [0.0, 0.0], [0.0, 0.0]]
  println("== 埋め込みとクエリ・キー・バリュー ==")
  println("現在のトークンの埋め込み " + vec_str(now) + "  クエリ " + vec_str(vec_mat(now, wq)))
  let (scores, weights, out) = attention(now, past, wq, wk, wv)
  println("番号  局面      行動    埋め込み                  キー          バリュー      スコア  重み")
  for t in 0..<past.length() {
    let (s, a) = history[t]
    println(
      " \{t + 1}    " +
      situation[s] +
      "  " +
      action[a] +
      "  " +
      vec_str(past[t]) +
      "  " +
      vec_str(vec_mat(past[t], wk)) +
      "  " +
      vec_str(vec_mat(past[t], wv)) +
      "  " +
      fmt(scores[t], 3) +
      "   " +
      fmt(weights[t], 3),
    )
  }
  println("")
  println("== 注意機構の出力(バリューの重み付き平均) ==")
  println("出力 (居座る, 交代) = (" + fmt(out[0], 3) + ", " + fmt(out[1], 3) + ")")
  let mut sw_all = 0.0
  let mut n_same = 0.0
  let mut sw_same = 0.0
  for h in history {
    let (s, a) = h
    sw_all = sw_all + a.to_double()
    if s == 0 {
      n_same = n_same + 1.0
      sw_same = sw_same + a.to_double()
    }
  }
  println("全ターンでの交代の頻度: " + fmt(sw_all / history.length().to_double(), 3))
  println("交代読みの局面での交代の頻度: " + fmt(sw_same / n_same, 3))
  println("")
  println("== クエリの大きさを変える ==")
  println("倍率  同じ局面1つの重み  違う局面1つの重み  出力の交代の成分")
  for c in [0.0, 1.0, 3.0, 6.0, 12.0] {
    let wq_c = [[c, 0.0], [0.0, c], [0.0, 0.0], [0.0, 0.0]]
    let (_, w_c, out_c) = attention(now, past, wq_c, wk, wv)
    println(
      fmt(c, 0).pad_start(4, ' ') +
      "  " +
      fmt(w_c[0], 3) +
      "              " +
      fmt(w_c[1], 3) +
      "              " +
      fmt(out_c[1], 3),
    )
  }
}
