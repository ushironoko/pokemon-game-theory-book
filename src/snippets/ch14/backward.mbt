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
/// 零和ゲームの解(行プレイヤーが最大化、列プレイヤーが最小化)
struct GameSolution {
  value : Double
  row : Array[Double]
  col : Array[Double]
}

///|
/// 利得行列 a の均衡をシンプレックス法で求める(6章の方法)
fn solve_zero_sum(a : Array[Array[Double]]) -> GameSolution {
  let m = a.length()
  let n = a[0].length()
  let mut min_e = a[0][0]
  for i in 0..<m {
    for j in 0..<n {
      if a[i][j] < min_e {
        min_e = a[i][j]
      }
    }
  }
  let shift = 1.0 - min_e
  let w = n + m + 1
  let t : Array[Array[Double]] = Array::makei(m + 1, fn(_) { Array::make(w, 0.0) })
  for i in 0..<m {
    for j in 0..<n {
      t[i][j] = a[i][j] + shift
    }
    t[i][n + i] = 1.0
    t[i][w - 1] = 1.0
  }
  for j in 0..<n {
    t[m][j] = -1.0
  }
  let basis = Array::makei(m, fn(i) { n + i })
  let eps = 1.0e-12
  while true {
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
    let mut leave = -1
    let mut best = 0.0
    for r in 0..<m {
      if t[r][enter] > eps {
        let ratio = t[r][w - 1] / t[r][enter]
        if leave < 0 ||
          ratio < best - 1.0e-12 ||
          (ratio < best + 1.0e-12 && basis[r] < basis[leave]) {
          leave = r
          best = ratio
        }
      }
    }
    let pv = t[leave][enter]
    for c in 0..<w {
      t[leave][c] = t[leave][c] / pv
    }
    for r in 0..<(m + 1) {
      if r != leave {
        let f = t[r][enter]
        if f != 0.0 {
          for c in 0..<w {
            t[r][c] = t[r][c] - f * t[leave][c]
          }
        }
      }
    }
    basis[leave] = enter
  }
  let x = Array::make(n, 0.0)
  for r in 0..<m {
    if basis[r] < n {
      x[basis[r]] = t[r][w - 1]
    }
  }
  let y = Array::makei(m, fn(i) { t[m][n + i] })
  let sx = x.fold(init=0.0, fn(s, v) { s + v })
  let sy = y.fold(init=0.0, fn(s, v) { s + v })
  {
    value: 1.0 / sx - shift,
    row: y.map(fn(v) { v / sy }),
    col: x.map(fn(v) { v / sx }),
  }
}

///|
/// ゲーム木の節点
enum Node {
  /// 終端節点: 自分の勝率(例示のための値)
  Leaf(Double)
  /// 同時手番: 名前、自分の行動、相手の行動、行動の組ごとの子
  Simul(String, Array[String], Array[String], Array[Array[Node]])
  /// 相手だけが選び、自分はその結果を見てから次を選ぶ手番(完全情報)
  OppChoice(String, Array[String], Array[Node])
}

///|
/// 後ろ向き帰納法: 子の値を先に求め、それを利得として手番を解く
fn solve(node : Node) -> Double {
  match node {
    Leaf(v) => v
    Simul(name, rows, cols, children) => {
      let a = children.map(fn(row) { row.map(fn(c) { solve(c) }) })
      let sol = solve_zero_sum(a)
      let mine = Array::makei(rows.length(), fn(i) {
        "\{rows[i]} \{fmt(sol.row[i], 3)}"
      })
      let theirs = Array::makei(cols.length(), fn(j) {
        "\{cols[j]} \{fmt(sol.col[j], 3)}"
      })
      println(
        "[\{name}] 自分: \{mine.join(", ")} / 相手: \{theirs.join(", ")} / 値 \{fmt(sol.value, 4)}",
      )
      sol.value
    }
    OppChoice(name, labels, children) => {
      let values = children.map(fn(c) { solve(c) })
      let mut best = 0
      for k in 1..<values.length() {
        if values[k] < values[best] {
          best = k
        }
      }
      let shown = Array::makei(labels.length(), fn(k) {
        "\{labels[k]} \{fmt(values[k], 4)}"
      })
      println("[\{name}] \{shown.join(", ")} → 相手は\{labels[best]}を選ぶ")
      values[best]
    }
  }
}

///|
fn main {
  // 2ターン目の利得(例示のための値)。行: げきりん, じしん
  let vs_dragonite = [[0.90, 0.70], [0.40, 0.95]]
  let vs_kingambit = [[0.55, 0.90], [0.92, 0.50]]
  let leaves = fn(m : Array[Array[Double]]) {
    m.map(fn(row) { row.map(fn(v) { Leaf(v) }) })
  }
  let moves2 = ["げきりん", "じしん"]
  let turn2_k = Simul(
    "2ターン目 ガブリアス対カイリュー",
    moves2,
    ["居座る", "ドドゲザンに交代"],
    leaves(vs_dragonite),
  )
  let turn2_d = Simul(
    "2ターン目 ガブリアス対ドドゲザン",
    moves2,
    ["居座る", "カイリューに交代"],
    leaves(vs_kingambit),
  )
  // モデル1: 交代先を見てから2ターン目を選ぶ
  let replace_seen = OppChoice(
    "サーフゴーのひんし後の交代先",
    ["カイリュー", "ドドゲザン"],
    [turn2_k, turn2_d],
  )
  // モデル2: 交代先を見ずに2ターン目を選ぶ(交代先と2ターン目の行動の組が相手の行動になる)
  let blind = Array::makei(2, fn(i) {
    [
      Leaf(vs_dragonite[i][0]),
      Leaf(vs_dragonite[i][1]),
      Leaf(vs_kingambit[i][0]),
      Leaf(vs_kingambit[i][1]),
    ]
  })
  let replace_blind = Simul(
    "交代先を見ずに選ぶ2ターン目",
    moves2,
    ["カイリュー・居座る", "カイリュー・交代", "ドドゲザン・居座る", "ドドゲザン・交代"],
    blind,
  )
  let root = fn(after_ko : Node, name : String) {
    Simul(name, ["じしん", "げきりん"], ["居座る", "カイリューに交代"], [
      [after_ko, Leaf(0.30)],
      [Leaf(0.40), Leaf(0.75)],
    ])
  }
  println("== モデル1: 交代先を見てから2ターン目を選ぶ ==")
  let v1 = solve(root(replace_seen, "1ターン目"))
  println("")
  println("== モデル2: 交代先を見ずに2ターン目を選ぶ ==")
  let v2 = solve(root(replace_blind, "1ターン目"))
  println("")
  println("== 比較 ==")
  println("全体の値: モデル1 \{fmt(v1, 4)}, モデル2 \{fmt(v2, 4)}")
  // 部分ゲーム完全でない均衡: 到達しない部分ゲームでの げきりん の確率 p の許される範囲
  let target = solve_zero_sum(vs_kingambit).value
  let mut lo = 0.0
  let mut hi = 1.0
  for j in 0..<2 {
    let top = vs_dragonite[0][j]
    let bottom = vs_dragonite[1][j]
    // 列 j に対する自分の期待勝率 top * p + bottom * (1 - p) が target 以上になる p
    let edge = (target - bottom) / (top - bottom)
    if top > bottom {
      lo = if edge > lo { edge } else { lo }
    } else {
      hi = if edge < hi { edge } else { hi }
    }
  }
  println("")
  println("== 部分ゲーム完全でない均衡 ==")
  println(
    "カイリューが出た部分ゲームで げきりん の確率 p が \{fmt(lo, 3)} 以上 \{fmt(hi, 3)} 以下なら、相手の交代先は変わらない",
  )
}
