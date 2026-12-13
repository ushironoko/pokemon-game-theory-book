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
/// HP の目盛り(両者とも 20)
const HP_MAX : Int = 20

///|
/// 1回の行動の組から生じる結果。end_ は 1 で自分の勝ち、-1 で負け、0 で続行
struct Outcome {
  prob : Double
  end_ : Int
  hm : Int
  ho : Int
  bm : Int
  bo : Int
}

///|
/// 状態 (hm, ho, bm, bo) で、自分が i、相手が j を選んだときの結果の一覧。
/// 行動 0 は攻撃、1 は積み技。自分が先に動く。ダメージの2通りは等確率
fn outcomes(hm : Int, ho : Int, bm : Int, bo : Int, i : Int, j : Int) -> Array[Outcome] {
  let my_dmg = if bm == 1 { [4, 5] } else { [2, 3] }
  let opp_dmg = if bo == 1 { [4, 5] } else { [3, 4] }
  let out : Array[Outcome] = []
  for x in my_dmg {
    for y in opp_dmg {
      let mut nhm = hm
      let mut nho = ho
      let mut nbm = bm
      let mut nbo = bo
      if i == 0 {
        nho = nho - x
      } else {
        nbm = 1
      }
      if nho <= 0 {
        out.push({ prob: 0.25, end_: 1, hm: nhm, ho: nho, bm: nbm, bo: nbo })
        continue
      }
      if j == 0 {
        nhm = nhm - y
      } else {
        nbo = 1
      }
      let e = if nhm <= 0 { -1 } else { 0 }
      out.push({ prob: 0.25, end_: e, hm: nhm, ho: nho, bm: nbm, bo: nbo })
    }
  }
  out
}

///|
/// 2×2 の行列ゲームの値と、行(自分)と列(相手)が2つ目の行動を選ぶ確率
fn solve2(m : Array[Array[Double]]) -> (Double, Double, Double) {
  let a = m[0][0]
  let b = m[0][1]
  let c = m[1][0]
  let d = m[1][1]
  let lower = @cmp.maximum(@cmp.minimum(a, b), @cmp.minimum(c, d))
  let upper = @cmp.minimum(@cmp.maximum(a, c), @cmp.maximum(b, d))
  if upper - lower <= 1.0e-10 {
    // 鞍点: 同点のときは攻撃(添字0)を選ぶ
    let p = if @cmp.minimum(a, b) >= @cmp.minimum(c, d) { 0.0 } else { 1.0 }
    let q = if @cmp.maximum(a, c) <= @cmp.maximum(b, d) { 0.0 } else { 1.0 }
    return ((upper + lower) / 2.0, p, q)
  }
  // 鞍点がなければ 2×2 の公式(4章)
  let den = a - b - c + d
  ((a * d - b * c) / den, (a - b) / den, (a - c) / den)
}

///|
/// 状態の値と、均衡の戦略どうしで対戦したときの内訳
struct Stat {
  v : Double
  reach : Double
  win : Double
  trunc_e : Double
}

///|
/// 打ち切りのターン数 t_max のゲームと、状態の値のメモ
struct Game {
  t_max : Int
  memo : Map[Int, Stat]
}

///|
/// 状態の値と内訳を返す。reach は打ち切りまで決着しない確率、win は勝つ確率、
/// trunc_e は打ち切った経路の評価関数の値を確率で重み付けして足したもの
fn Game::value(self : Game, hm : Int, ho : Int, bm : Int, bo : Int, t : Int) -> Stat {
  if t >= self.t_max {
    // 評価関数: HP の割合の差の半分
    let h_me = hm.to_double() / HP_MAX.to_double()
    let h_opp = ho.to_double() / HP_MAX.to_double()
    let e = (h_me - h_opp) / 2.0
    return { v: e, reach: 1.0, win: 0.0, trunc_e: e }
  }
  let key = (((hm * 32 + ho) * 2 + bm) * 2 + bo) * 64 + t
  match self.memo.get(key) {
    Some(st) => return st
    None => ()
  }
  let cells = self.matrix(hm, ho, bm, bo, t)
  let m = cells.map(fn(row) { row.map(fn(c) { c.v }) })
  let (v, p, q) = solve2(m)
  let ps = [1.0 - p, p]
  let qs = [1.0 - q, q]
  let mut reach = 0.0
  let mut win = 0.0
  let mut trunc_e = 0.0
  for i in 0..<2 {
    for j in 0..<2 {
      let w = ps[i] * qs[j]
      reach = reach + w * cells[i][j].reach
      win = win + w * cells[i][j].win
      trunc_e = trunc_e + w * cells[i][j].trunc_e
    }
  }
  let st = { v, reach, win, trunc_e }
  self.memo.set(key, st)
  st
}

///|
/// 状態の利得行列 M(s) の各セルの値と、各セルから先の内訳
fn Game::matrix(
  self : Game,
  hm : Int,
  ho : Int,
  bm : Int,
  bo : Int,
  t : Int,
) -> Array[Array[Stat]] {
  Array::makei(2, fn(i) {
    Array::makei(2, fn(j) {
      let mut v = 0.0
      let mut reach = 0.0
      let mut win = 0.0
      let mut trunc_e = 0.0
      for o in outcomes(hm, ho, bm, bo, i, j) {
        if o.end_ != 0 {
          v = v + o.prob * o.end_.to_double()
          if o.end_ == 1 {
            win = win + o.prob
          }
        } else {
          let st = self.value(o.hm, o.ho, o.bm, o.bo, t + 1)
          v = v + o.prob * st.v
          reach = reach + o.prob * st.reach
          win = win + o.prob * st.win
          trunc_e = trunc_e + o.prob * st.trunc_e
        }
      }
      { v, reach, win, trunc_e }
    })
  })
}

///|
fn main {
  println("== 打ち切りのターン数 T ごとの値と初手の均衡 ==")
  println("T   値       自分の積み技  相手の積み技  決着しない確率")
  for t_max in 1..=10 {
    let g : Game = { t_max, memo: Map([]) }
    let m = g.matrix(HP_MAX, HP_MAX, 0, 0, 0).map(fn(row) { row.map(fn(c) { c.v }) })
    let (v, p, q) = solve2(m)
    let reach = g.value(HP_MAX, HP_MAX, 0, 0, 0).reach
    let pad = if t_max < 10 { " " } else { "" }
    let sign = if v >= 0.0 { " " } else { "" }
    println(
      "\{t_max}\{pad}  \{sign}\{fmt(v, 4)}  \{fmt(p, 3)}         \{fmt(q, 3)}         \{fmt(reach, 4)}",
    )
  }
  for t_max in [2, 6] {
    let g : Game = { t_max, memo: Map([]) }
    let m = g.matrix(HP_MAX, HP_MAX, 0, 0, 0).map(fn(row) { row.map(fn(c) { c.v }) })
    println("")
    println("== 初手の利得行列 M(s0)(T = \{t_max}) ==")
    println("                 相手: 攻撃  相手: 積み技")
    println("自分: 攻撃        \{fmt(m[0][0], 4)}     \{fmt(m[0][1], 4)}")
    println("自分: 積み技      \{fmt(m[1][0], 4)}     \{fmt(m[1][1], 4)}")
  }
  for t_max in [5, 6] {
    let g : Game = { t_max, memo: Map([]) }
    let st = g.value(HP_MAX, HP_MAX, 0, 0, 0)
    let lose = st.win + st.trunc_e - st.v
    println("")
    println("== 値の内訳(T = \{t_max}、均衡の戦略どうし) ==")
    println(
      "勝ち \{fmt(st.win, 4)}、負け \{fmt(lose, 4)}、打ち切り \{fmt(st.reach, 4)}、打ち切った経路の評価関数の寄与 \{fmt(st.trunc_e, 4)}",
    )
  }
  let g : Game = { t_max: 30, memo: Map([]) }
  let v = g.value(HP_MAX, HP_MAX, 0, 0, 0).v
  println("")
  println("== 深く打ち切った場合(T = 30) ==")
  println("値 \{fmt(v, 4)}、自分の勝率 (1 + 値) / 2 = \{fmt((1.0 + v) / 2.0, 4)}")
}
