///|
fn main {
  // 交代読みの利得行列(例示のための値)と、相手の混合戦略
  let a : Array[Array[Double]] = [[0.80, 0.30], [0.40, 0.75]]
  let q = [0.5, 0.5]
  // Array::make(n, x) は x を n 個並べた配列を作る
  let aq = Array::make(2, 0.0)
  for i in 0..<2 {
    for j in 0..<2 {
      aq[i] = aq[i] + a[i][j] * q[j]
    }
  }
  println("(Aq)_1 = \{aq[0]}、(Aq)_2 = \{aq[1]}")
  // Array::makei(n, f) は f(0), f(1), ..., f(n-1) を並べた配列を作る
  let squares = Array::makei(4, fn(i) { i * i })
  // map は各要素を変換し、join は文字列の配列を区切り文字でつなぐ
  println(squares.map(fn(x) { x.to_string() }).join(" "))
  // fold は先頭から順に値を1つに集約する
  let sum = squares.fold(init=0, fn(s, x) { s + x })
  println("合計: \{sum}")
  // while は条件が成り立つ間、本体をくり返す
  let mut n = 1
  while n < 100 {
    n = n * 2
  }
  println("100 以上になる最初の2のべき: \{n}")
}
