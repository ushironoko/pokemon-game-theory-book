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
/// 技1つ分のデータ。rolls は pkdx damage が出した16個のダメージ
struct Attack {
  name : String
  acc : Double
  rolls : Array[Int]
}

///|
struct Target {
  name : String
  hp : Int
  moves : Array[Attack]
}

///|
/// 残り t 回攻撃できて、相手の残り HP が h のときに技 m を選んだ場合の勝率。
/// 次の状態の値 v[t-1][*] から、命中・外れと16個の値について平均をとる(偶然手番)
fn q_value(v : Array[Array[Double]], t : Int, h : Int, m : Attack) -> Double {
  let mut hit = 0.0
  for d in m.rolls {
    hit = hit + (if d >= h { 1.0 } else { v[t - 1][h - d] })
  }
  (1.0 - m.acc) * v[t - 1][h] + m.acc * hit / 16.0
}

///|
/// 状態の値の表 v[t][h] を作る。allowed に含まれる技だけを選べる
fn solve(target : Target, k : Int, allowed : Array[Int]) -> Array[Array[Double]] {
  let v : Array[Array[Double]] = Array::makei(k + 1, fn(_) {
    Array::make(target.hp + 1, 0.0)
  })
  for t in 1..=k {
    for h in 1..=target.hp {
      let mut best = -1.0
      for mi in allowed {
        let q = q_value(v, t, h, target.moves[mi])
        if q > best {
          best = q
        }
      }
      v[t][h] = best
    }
  }
  v
}

///|
fn main {
  // ダメージは pkdx damage で計算した値(攻撃側: 攻撃の能力ポイント32・攻撃が上がる能力補正、
  // 防御側: 能力ポイント0・無補正、持ち物と特性なし)。0 番がストーンエッジ、1 番ががんせきふうじ
  let edge_rolls : Array[Array[Int]] = [
    [308, 312, 316, 320, 320, 324, 328, 332, 336, 340, 344, 348, 352, 356, 360, 364],
    [154, 156, 158, 160, 160, 162, 164, 166, 168, 170, 172, 174, 176, 178, 180, 182],
    [126, 128, 130, 132, 132, 134, 136, 138, 138, 140, 142, 144, 144, 146, 148, 150],
    [136, 136, 138, 140, 142, 144, 144, 146, 148, 150, 152, 152, 154, 156, 158, 160],
  ]
  let tomb_rolls : Array[Array[Int]] = [
    [184, 188, 188, 192, 192, 196, 200, 200, 204, 204, 208, 208, 212, 212, 216, 220],
    [92, 94, 94, 96, 96, 98, 100, 100, 102, 102, 104, 104, 106, 106, 108, 110],
    [78, 78, 80, 80, 80, 82, 82, 84, 84, 86, 86, 88, 88, 90, 90, 92],
    [82, 84, 84, 86, 86, 88, 88, 90, 90, 92, 92, 94, 94, 96, 96, 98],
  ]
  let names = ["リザードン", "バクフーン", "カイロス", "セグレイブ"]
  let hps = [153, 153, 140, 190]
  let targets = Array::makei(4, fn(i) {
    {
      name: names[i],
      hp: hps[i],
      moves: [
        { name: "ストーンエッジ", acc: 0.80, rolls: edge_rolls[i] },
        { name: "がんせきふうじ", acc: 0.95, rolls: tomb_rolls[i] },
      ],
    }
  })
  println("== 撃ち合いの勝率(ガブリアスが先に動き、相手の k 回目の攻撃で倒れる) ==")
  println("相手 k | 常にエッジ | 常にふうじ | 最適 | 最適な1手目")
  for t in targets {
    for k in 1..=3 {
      let ve = solve(t, k, [0])
      let vt = solve(t, k, [1])
      let vo = solve(t, k, [0, 1])
      let qe = q_value(vo, k, t.hp, t.moves[0])
      let qt = q_value(vo, k, t.hp, t.moves[1])
      let first = if (qe - qt).abs() < 1.0e-12 {
        "どちらも同じ"
      } else if qe > qt {
        t.moves[0].name
      } else {
        t.moves[1].name
      }
      println(
        "\{t.name} \{k} | \{fmt(ve[k][t.hp], 4)} | \{fmt(vt[k][t.hp], 4)} | \{fmt(vo[k][t.hp], 4)} | \{first}",
      )
    }
  }
  println("")
  // バクフーンに k = 3 のとき、2手目以降の最適な技を残り HP ごとに調べる
  let b = targets[1]
  let vb = solve(b, 3, [0, 1])
  println("== バクフーン(k = 3)の2手目: 残り HP ごとの勝率 ==")
  for h in [153, 61, 43] {
    let qe = q_value(vb, 2, h, b.moves[0])
    let qt = q_value(vb, 2, h, b.moves[1])
    println("残り HP \{h}: エッジ \{fmt(qe, 4)}, ふうじ \{fmt(qt, 4)}")
  }
}
