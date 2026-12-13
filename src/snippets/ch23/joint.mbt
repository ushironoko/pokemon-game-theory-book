///|
/// 技の名前と、pkdx の DB にある範囲の番号
struct MoveSpec {
  name : String
  target : Int
}

///|
/// 1体の1ターンの行動。bench は交代先の控えの番号(交代でなければ -1)
struct SlotAction {
  label : String
  bench : Int
  mega : Bool
}

///|
/// 1体が選べる行動を並べる。
/// 範囲 0 は生きている相手ごと、1 は自分と味方、2 は味方に1つずつ、それ以外は1つ
fn slot_actions(
  moves : Array[MoveSpec],
  foes : Int,
  ally_alive : Bool,
  bench : Int,
  can_mega : Bool,
) -> Array[SlotAction] {
  let out : Array[SlotAction] = []
  let ally_targets = if ally_alive { 1 } else { 0 }
  for mv in moves {
    let labels : Array[String] = []
    if mv.target == 0 {
      let sides = ["相手左", "相手右"]
      for k in 0..<foes {
        labels.push(mv.name + "→" + sides[k])
      }
    } else if mv.target == 1 {
      labels.push(mv.name + "→自分")
      for _ in 0..<ally_targets {
        labels.push(mv.name + "→味方")
      }
    } else if mv.target == 2 {
      for _ in 0..<ally_targets {
        labels.push(mv.name + "→味方")
      }
    } else {
      labels.push(mv.name)
    }
    for l in labels {
      out.push({ label: l, bench: -1, mega: false })
      if can_mega {
        out.push({ label: "メガ+" + l, bench: -1, mega: true })
      }
    }
  }
  for b in 0..<bench {
    out.push({ label: "交代→控え\{b + 1}", bench: b, mega: false })
  }
  out
}

///|
/// 2体の行動の組を数える。同じ控えへの交代と、2体同時のメガシンカは除く
fn count_joint(left : Array[SlotAction], right : Array[SlotAction]) -> Int {
  let mut n = 0
  for l in left {
    for r in right {
      let same_bench = l.bench >= 0 && l.bench == r.bench
      let both_mega = l.mega && r.mega
      if !same_bench && !both_mega {
        n = n + 1
      }
    }
  }
  n
}

///|
fn show_slot(title : String, acts : Array[SlotAction]) -> Unit {
  println("\{title}: \{acts.length()}通り")
  println("  " + acts.map(fn(a) { a.label }).join(" / "))
}

///|
fn main {
  let gab = [
    { name: "じしん", target: 4 },
    { name: "どくづき", target: 0 },
    { name: "じだんだ", target: 0 },
    { name: "まもる", target: 7 },
  ]
  let gao = [
    { name: "ねこだまし", target: 0 },
    { name: "フレアドライブ", target: 0 },
    { name: "てだすけ", target: 2 },
    { name: "まもる", target: 7 },
  ]
  let sur = [
    { name: "ゴールドラッシュ", target: 5 },
    { name: "シャドーボール", target: 0 },
    { name: "マジカルシャイン", target: 5 },
    { name: "まもる", target: 7 },
  ]
  let pix = [
    { name: "このゆびとまれ", target: 7 },
    { name: "ムーンフォース", target: 0 },
    { name: "てだすけ", target: 2 },
    { name: "まもる", target: 7 },
  ]
  println("== 1体ごとの行動(相手2体・味方・控え2体が生きている場合) ==")
  let my_l = slot_actions(gab, 2, true, 2, false)
  let my_r = slot_actions(gao, 2, true, 2, false)
  let op_l = slot_actions(sur, 2, true, 2, false)
  let op_r = slot_actions(pix, 2, true, 2, false)
  show_slot("自分の左 ガブリアス", my_l)
  show_slot("自分の右 ガオガエン", my_r)
  show_slot("相手の左 サーフゴー", op_l)
  show_slot("相手の右 ピクシー", op_r)
  println("")
  println("== 結合行動の数 ==")
  let my_j = count_joint(my_l, my_r)
  let op_j = count_joint(op_l, op_r)
  println(
    "自分: \{my_l.length()} × \{my_r.length()} = \{my_l.length() * my_r.length()} から除いて \{my_j}",
  )
  println(
    "相手: \{op_l.length()} × \{op_r.length()} = \{op_l.length() * op_r.length()} から除いて \{op_j}",
  )
  println("1ターンの行列: \{my_j} × \{op_j} = \{my_j * op_j} セル")
  println("シングル(技4つ + 交代2つ): 6 × 6 = 36 セル")
  println("")
  println("== ガブリアスがメガシンカを宣言できる場合 ==")
  let my_l_mega = slot_actions(gab, 2, true, 2, true)
  let my_j_mega = count_joint(my_l_mega, my_r)
  println(
    "ガブリアス: \{my_l_mega.length()}通り、自分の結合行動: \{my_j_mega}",
  )
  let my_r_mega = slot_actions(gao, 2, true, 2, true)
  println(
    "仮に2体ともメガシンカできるなら: \{my_l_mega.length()} × \{my_r_mega.length()} = \{my_l_mega.length() * my_r_mega.length()} から除いて \{count_joint(my_l_mega, my_r_mega)}",
  )
  println("")
  println("== 対象を選ぶ技の数 k ごとの数(両陣営が同じ構成) ==")
  println("k | 1体 | 結合行動 | 1ターンの行列")
  for k in 0..<5 {
    let moves : Array[MoveSpec] = []
    for t in 0..<4 {
      moves.push({ name: "技\{t + 1}", target: if t < k { 0 } else { 7 } })
    }
    let s = slot_actions(moves, 2, true, 2, false)
    let j = count_joint(s, s)
    println("\{k} | \{s.length()} | \{j} | \{j * j}")
  }
  println("")
  println("== 選出と深さを含めた数(枝分かれを数えない上限) ==")
  let brings = 15 * 6
  println(
    "選出の組: C(6,2) × C(4,2) = \{brings}、選出の行列: \{brings * brings} セル",
  )
  let per_turn = 98.0 * 98.0
  let single_turn = 36.0
  let mut d_pow = 1.0
  let mut s_pow = 1.0
  for d in 1..=3 {
    d_pow = d_pow * per_turn
    s_pow = s_pow * single_turn
    println(
      "深さ \{d}: ダブル \{fmt(d_pow, 0)} 通り、シングル \{fmt(s_pow, 0)} 通り",
    )
  }
}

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
