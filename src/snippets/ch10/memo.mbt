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
/// horizon と同じゲーム。行動 0 は攻撃、1 は積み技。自分が先に動く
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
/// 探索の設定と数えた回数
struct Search {
  t_max : Int
  use_memo : Bool
  memo : Map[Int, Double]
  mut evaluated : Int
  mut saddle : Int
  mut formula : Int
}

///|
fn Search::value(self : Search, hm : Int, ho : Int, bm : Int, bo : Int, t : Int) -> Double {
  if t >= self.t_max {
    return (hm.to_double() - ho.to_double()) / HP_MAX.to_double() / 2.0
  }
  let key = (((hm * 32 + ho) * 2 + bm) * 2 + bo) * 64 + t
  if self.use_memo {
    match self.memo.get(key) {
      Some(v) => return v
      None => ()
    }
  }
  // ここに来た回数が、利得行列を作って解いた状態の数になる
  self.evaluated = self.evaluated + 1
  let m = Array::makei(2, fn(_) { Array::make(2, 0.0) })
  for i in 0..<2 {
    for j in 0..<2 {
      for o in outcomes(hm, ho, bm, bo, i, j) {
        let v = if o.end_ != 0 {
          o.end_.to_double()
        } else {
          self.value(o.hm, o.ho, o.bm, o.bo, t + 1)
        }
        m[i][j] = m[i][j] + o.prob * v
      }
    }
  }
  let a = m[0][0]
  let b = m[0][1]
  let c = m[1][0]
  let d = m[1][1]
  let lower = @cmp.maximum(@cmp.minimum(a, b), @cmp.minimum(c, d))
  let upper = @cmp.minimum(@cmp.maximum(a, c), @cmp.maximum(b, d))
  let v = if upper - lower <= 1.0e-10 {
    self.saddle = self.saddle + 1
    (upper + lower) / 2.0
  } else {
    self.formula = self.formula + 1
    (a * d - b * c) / (a - b - c + d)
  }
  if self.use_memo {
    self.memo.set(key, v)
  }
  v
}

///|
fn run(t_max : Int, use_memo : Bool) -> Search {
  let s : Search = {
    t_max,
    use_memo,
    memo: Map([]),
    evaluated: 0,
    saddle: 0,
    formula: 0,
  }
  ignore(s.value(HP_MAX, HP_MAX, 0, 0, 0))
  s
}

///|
/// 右寄せのために左を空白で埋める
fn pad(s : String, width : Int) -> String {
  let mut out = s
  while out.length() < width {
    out = " " + out
  }
  out
}

///|
fn main {
  println("== 利得行列を作って解いた状態の数 ==")
  println(" T  メモ化なし  メモ化あり    鞍点  2×2の公式")
  for t_max in 1..=10 {
    let with_memo = run(t_max, true)
    let without = if t_max <= 6 {
      run(t_max, false).evaluated.to_string()
    } else {
      "(省略)"
    }
    let cols = [
      pad(t_max.to_string(), 2),
      pad(without, 10),
      pad(with_memo.evaluated.to_string(), 10),
      pad(with_memo.saddle.to_string(), 6),
      pad(with_memo.formula.to_string(), 9),
    ]
    println(cols.join("  "))
  }
}
