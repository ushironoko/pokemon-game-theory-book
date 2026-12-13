///|
/// n 個から k 個を選ぶ組を、添字の小さい順(辞書順)にすべて列挙する
fn combinations(n : Int, k : Int) -> Array[Array[Int]] {
  let result : Array[Array[Int]] = []
  if k <= 0 || k > n {
    return result
  }
  let idx = Array::makei(k, fn(i) { i })
  while true {
    result.push(idx.copy())
    let mut i = k - 1
    while i >= 0 && idx[i] == n - k + i {
      i = i - 1
    }
    if i < 0 {
      break
    }
    idx[i] = idx[i] + 1
    for j in (i + 1)..<k {
      idx[j] = idx[j - 1] + 1
    }
  }
  result
}

///|
/// 先発1体を区別し、残り k-1 体の控えは順序を区別せずに列挙する
fn combinations_with_lead(n : Int, k : Int) -> Array[Array[Int]] {
  let result : Array[Array[Int]] = []
  for lead in 0..<n {
    // 先発以外の n-1 体の添字
    let rest : Array[Int] = []
    for i in 0..<n {
      if i != lead {
        rest.push(i)
      }
    }
    for sub in combinations(n - 1, k - 1) {
      let sel = [lead]
      for j in sub {
        sel.push(rest[j])
      }
      result.push(sel)
    }
  }
  result
}

///|
/// ダブルの選出: 先発2体(左右を区別しない)と控え2体
fn double_brings(n : Int) -> Array[Array[Int]] {
  let result : Array[Array[Int]] = []
  for i in 0..<n {
    for j in (i + 1)..<n {
      for a in 0..<n {
        if a == i || a == j {
          continue
        }
        for b in (a + 1)..<n {
          if b == i || b == j {
            continue
          }
          result.push([i, j, a, b])
        }
      }
    }
  }
  result
}

///|
/// 二項係数 C(n, k) を掛け算と割り算で計算する
fn binom(n : Int, k : Int) -> Int {
  let mut c = 1
  for i in 0..<k {
    c = c * (n - i) / (i + 1)
  }
  c
}

///|
fn main {
  println("== シングル: 6体から3体を選ぶ数え方 ==")
  println("メンバーの組だけを区別する      C(6,3) = \{binom(6, 3)}")
  println("先発を区別し、控えは区別しない  6 × C(5,2) = \{6 * binom(5, 2)}")
  println("3体の並び順をすべて区別する      6 × 5 × 4 = \{6 * 5 * 4}")
  let single = combinations_with_lead(6, 3)
  println("combinations_with_lead(6, 3) で列挙した数: \{single.length()}")
  println("")
  println("== 列挙の先頭(添字は0から。先発, 控え, 控え) ==")
  for i in 0..<12 {
    let s = single[i]
    println("\{i}: [\{s[0]}, \{s[1]}, \{s[2]}]")
  }
  println("...")
  println("")
  println("== 先発ごとの開始位置 ==")
  for lead in 0..<6 {
    let start = lead * binom(5, 2)
    println("先発 \{lead}: 添字 \{start} から(その組の先発 = \{single[start][0]})")
  }
  println("")
  println("== ダブル: 6体から先発2体 + 控え2体 ==")
  println("C(6,2) × C(4,2) = \{binom(6, 2) * binom(4, 2)}")
  println("double_brings(6) で列挙した数: \{double_brings(6).length()}")
  println("先発の左右も区別すると 6 × 5 × C(4,2) = \{6 * 5 * binom(4, 2)}")
  println("")
  println("== 本章の例: 4体から先発1体 + 控え1体 ==")
  let names = ["ガブリアス", "サーフゴー", "カイリュー", "ドドゲザン"]
  let small = combinations_with_lead(4, 2)
  println("4 × C(3,1) = \{4 * binom(3, 1)}、列挙した数: \{small.length()}")
  for i in 0..<small.length() {
    let s = small[i]
    println("\{i}: 先発 \{names[s[0]]} / 控え \{names[s[1]]}")
  }
}
