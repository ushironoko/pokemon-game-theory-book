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
/// 相手1体分のデータ。hp は pkdx damage が出した防御側の HP
struct Target {
  name : String
  hp : Int
  edge : Attack
  tomb : Attack
}

///|
/// 1回の攻撃のダメージ D の期待値 E[D]。外れたときは D = 0
fn mean_damage(a : Attack) -> Double {
  let mut s = 0.0
  for d in a.rolls {
    s = s + d.to_double()
  }
  a.acc * s / 16.0
}

///|
/// D の標準偏差。Var[D] = E[D^2] - E[D]^2
fn sd_damage(a : Attack) -> Double {
  let mut s2 = 0.0
  for d in a.rolls {
    s2 = s2 + d.to_double() * d.to_double()
  }
  let e = mean_damage(a)
  let e2 = a.acc * s2 / 16.0
  (e2 - e * e).sqrt()
}

///|
/// 命中したときに倒せる値の個数(16個のうち HP 以上のもの)
fn ko_rolls(a : Attack, hp : Int) -> Int {
  let mut k = 0
  for d in a.rolls {
    if d >= hp {
      k = k + 1
    }
  }
  k
}

///|
/// 命中したときのダメージの平均(16個の値の平均)
fn roll_mean(a : Attack) -> Double {
  let mut s = 0.0
  for d in a.rolls {
    s = s + d.to_double()
  }
  s / 16.0
}

///|
fn main {
  // ダメージは pkdx damage で計算した値(攻撃側: 攻撃の能力ポイント32・攻撃が上がる能力補正、
  // 防御側: 能力ポイント0・無補正、持ち物と特性なし)
  let targets : Array[Target] = [
    {
      name: "リザードン",
      hp: 153,
      edge: {
        name: "ストーンエッジ",
        acc: 0.80,
        rolls: [
          308, 312, 316, 320, 320, 324, 328, 332, 336, 340, 344, 348, 352, 356, 360,
          364,
        ],
      },
      tomb: {
        name: "がんせきふうじ",
        acc: 0.95,
        rolls: [
          184, 188, 188, 192, 192, 196, 200, 200, 204, 204, 208, 208, 212, 212, 216,
          220,
        ],
      },
    },
    {
      name: "バクフーン",
      hp: 153,
      edge: {
        name: "ストーンエッジ",
        acc: 0.80,
        rolls: [
          154, 156, 158, 160, 160, 162, 164, 166, 168, 170, 172, 174, 176, 178, 180,
          182,
        ],
      },
      tomb: {
        name: "がんせきふうじ",
        acc: 0.95,
        rolls: [
          92, 94, 94, 96, 96, 98, 100, 100, 102, 102, 104, 104, 106, 106, 108, 110,
        ],
      },
    },
    {
      name: "カイロス",
      hp: 140,
      edge: {
        name: "ストーンエッジ",
        acc: 0.80,
        rolls: [
          126, 128, 130, 132, 132, 134, 136, 138, 138, 140, 142, 144, 144, 146, 148,
          150,
        ],
      },
      tomb: {
        name: "がんせきふうじ",
        acc: 0.95,
        rolls: [78, 78, 80, 80, 80, 82, 82, 84, 84, 86, 86, 88, 88, 90, 90, 92],
      },
    },
  ]
  println("== 1回の攻撃のダメージ D(期待値と標準偏差) ==")
  for t in targets {
    for a in [t.edge, t.tomb] {
      println(
        "\{t.name} \{a.name}: E[D] = \{fmt(mean_damage(a), 1)}, 標準偏差 = \{fmt(sd_damage(a), 1)}",
      )
    }
  }
  println("")
  println("== 1回の攻撃で倒せる確率 ==")
  for t in targets {
    for a in [t.edge, t.tomb] {
      let k = ko_rolls(a, t.hp)
      let cond = k.to_double() / 16.0
      let mean_says = if roll_mean(a) >= t.hp.to_double() { 1.0 } else { 0.0 }
      println(
        "\{t.name}(HP \{t.hp}) \{a.name}: 命中 \{fmt(a.acc, 2)} × 倒せる値 \{k}/16 = \{fmt(a.acc * cond, 4)}" +
        "(平均 \{fmt(roll_mean(a), 1)} で判定すると \{fmt(a.acc * mean_says, 4)})",
      )
    }
  }
  println("")
  // 急所の確率 c は本書のモデルの記号。値は例示のためのもの
  // 急所のときの値は pkdx damage --critical の出力(カイロスへのストーンエッジは16個すべて HP 以上)
  let edge = targets[2].edge
  let normal_ko = ko_rolls(edge, 140).to_double() / 16.0
  let crit_ko = 16.0 / 16.0
  println("== 急所の確率 c を変えたときの倒せる確率(カイロスにストーンエッジ) ==")
  for c in [0.0, 0.05, 0.10, 0.20] {
    let p = edge.acc * ((1.0 - c) * normal_ko + c * crit_ko)
    println("c = \{fmt(c, 2)}: \{fmt(p, 4)}")
  }
}
