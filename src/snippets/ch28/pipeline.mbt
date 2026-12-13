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
/// 符号の位置をそろえて表示する
fn sfmt(x : Double, digits : Int) -> String {
  let s = fmt(x, digits)
  if s.has_prefix("-") {
    s
  } else {
    " " + s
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
/// 行と列がそれぞれ1つか2つの行列ゲームを解き、値と両者の戦略を返す。
/// 鞍点があれば純粋戦略(3章)、なければ 2×2 の公式(4章)
fn solve_small(m : Array[Array[Double]]) -> (Double, Array[Double], Array[Double]) {
  let rows = m.length()
  let cols = m[0].length()
  if rows == 1 {
    let mut j = 0
    for c in 1..<cols {
      if m[0][c] < m[0][j] {
        j = c
      }
    }
    return (m[0][j], [1.0], Array::makei(cols, fn(c) { if c == j { 1.0 } else { 0.0 } }))
  }
  if cols == 1 {
    let mut i = 0
    for r in 1..<rows {
      if m[r][0] > m[i][0] {
        i = r
      }
    }
    return (m[i][0], Array::makei(rows, fn(r) { if r == i { 1.0 } else { 0.0 } }), [1.0])
  }
  let a = m[0][0]
  let b = m[0][1]
  let c = m[1][0]
  let d = m[1][1]
  let lower = @cmp.maximum(@cmp.minimum(a, b), @cmp.minimum(c, d))
  let upper = @cmp.minimum(@cmp.maximum(a, c), @cmp.maximum(b, d))
  if upper - lower <= 1.0e-12 {
    let p1 = if @cmp.minimum(a, b) >= @cmp.minimum(c, d) { 1.0 } else { 0.0 }
    let q1 = if @cmp.maximum(a, c) <= @cmp.maximum(b, d) { 1.0 } else { 0.0 }
    return ((lower + upper) / 2.0, [p1, 1.0 - p1], [q1, 1.0 - q1])
  }
  let den = a - b - c + d
  let p1 = (d - c) / den
  let q1 = (d - b) / den
  ((a * d - b * c) / den, [p1, 1.0 - p1], [q1, 1.0 - q1])
}

///|
/// 両者の3体の HP・素早さと、技1つの平均ダメージ
struct Model {
  my_hp : Array[Int]
  my_spe : Array[Int]
  op_hp : Array[Int]
  op_spe : Array[Int]
  // dmg_mo[x][y]: 自分の x が相手の y に与える平均ダメージ
  dmg_mo : Array[Array[Int]]
  // dmg_om[y][x]: 相手の y が自分の x に与える平均ダメージ
  dmg_om : Array[Array[Int]]
}

///|
/// 1つのセル(自分の選出と相手の選出の組)の対戦を解く動的計画法(10章)
struct Cell {
  model : Model
  me : (Int, Int)
  op : (Int, Int)
  t_max : Int
  memo : Map[Int64, (Double, Double)]
}

///|
fn pick(s : (Int, Int), k : Int) -> Int {
  if k == 0 {
    s.0
  } else {
    s.1
  }
}

///|
fn sub_hp(h : Int, d : Int) -> Int {
  if h - d < 0 {
    0
  } else {
    h - d
  }
}

///|
/// 状態の評価値と、均衡の戦略どうしで打ち切りまで決着しない確率を返す。
/// hm と ho は選出した2体(先発、控え)の残り HP、am と ao は場に出ている側
fn Cell::value(
  self : Cell,
  am : Int,
  hm : Array[Int],
  ao : Int,
  ho : Array[Int],
  t : Int,
) -> (Double, Double) {
  if hm[0] == 0 && hm[1] == 0 {
    return (-1.0, 0.0)
  }
  if ho[0] == 0 && ho[1] == 0 {
    return (1.0, 0.0)
  }
  if t >= self.t_max {
    // 打ち切りの評価: 残り HP の割合の平均の差の半分(pkdx の terminal_value と同じ形)
    let mut rm = 0.0
    let mut ro = 0.0
    for k in 0..<2 {
      rm = rm + hm[k].to_double() / self.model.my_hp[pick(self.me, k)].to_double()
      ro = ro + ho[k].to_double() / self.model.op_hp[pick(self.op, k)].to_double()
    }
    return ((rm / 2.0 - ro / 2.0) / 2.0, 1.0)
  }
  let key = (((((am.to_int64() * 184L + hm[0].to_int64()) * 184L +
    hm[1].to_int64()) *
    2L +
    ao.to_int64()) *
    184L +
    ho[0].to_int64()) *
    184L +
    ho[1].to_int64()) *
    16L +
    t.to_int64()
  match self.memo.get(key) {
    Some(v) => return v
    None => ()
  }
  // 行動 0 は攻撃、1 は控えへの交代(控えが残っているときだけ)
  let na = if hm[1 - am] > 0 { 2 } else { 1 }
  let nb = if ho[1 - ao] > 0 { 2 } else { 1 }
  let m = Array::makei(na, fn(_) { Array::make(nb, 0.0) })
  let r = Array::makei(na, fn(_) { Array::make(nb, 0.0) })
  for i in 0..<na {
    for j in 0..<nb {
      let (v, reach) = self.step(am, hm, ao, ho, t, i, j)
      m[i][j] = v
      r[i][j] = reach
    }
  }
  let (v, p, q) = solve_small(m)
  let mut reach = 0.0
  for i in 0..<na {
    for j in 0..<nb {
      reach = reach + p[i] * q[j] * r[i][j]
    }
  }
  self.memo.set(key, (v, reach))
  (v, reach)
}

///|
/// 自分が i、相手が j を選んだ1ターンを解決し、次の状態の値を返す。
/// 交代が先、攻撃は素早さの順。ひんしになったらターンの終わりに控えが出る
fn Cell::step(
  self : Cell,
  am : Int,
  hm : Array[Int],
  ao : Int,
  ho : Array[Int],
  t : Int,
  i : Int,
  j : Int,
) -> (Double, Double) {
  let a = if i == 0 { am } else { 1 - am }
  let b = if j == 0 { ao } else { 1 - ao }
  let x = pick(self.me, a)
  let y = pick(self.op, b)
  let h1 = hm.copy()
  let h2 = ho.copy()
  // この6体には素早さが同じ組がない
  if self.model.my_spe[x] > self.model.op_spe[y] {
    if i == 0 {
      h2[b] = sub_hp(h2[b], self.model.dmg_mo[x][y])
    }
    if j == 0 && h2[b] > 0 {
      h1[a] = sub_hp(h1[a], self.model.dmg_om[y][x])
    }
  } else {
    if j == 0 {
      h1[a] = sub_hp(h1[a], self.model.dmg_om[y][x])
    }
    if i == 0 && h1[a] > 0 {
      h2[b] = sub_hp(h2[b], self.model.dmg_mo[x][y])
    }
  }
  let a2 = if h1[a] == 0 && h1[1 - a] > 0 { 1 - a } else { a }
  let b2 = if h2[b] == 0 && h2[1 - b] > 0 { 1 - b } else { b }
  self.value(a2, h1, b2, h2, t + 1)
}

///|
/// 3体から先発1体と控え1体を選ぶ組(先発の順、控えは添字の順)
fn selections() -> Array[(Int, Int)] {
  let out : Array[(Int, Int)] = []
  for lead in 0..<3 {
    for back in 0..<3 {
      if back != lead {
        out.push((lead, back))
      }
    }
  }
  out
}

///|
/// 保証区間 [min_j (pᵀA)_j, max_i (Aq)_i](8章)
fn interval(
  a : Array[Array[Double]],
  p : Array[Double],
  q : Array[Double],
) -> (Double, Double) {
  let mut lower = 1.0e300
  for j in 0..<a[0].length() {
    let mut s = 0.0
    for i in 0..<a.length() {
      s = s + p[i] * a[i][j]
    }
    lower = @cmp.minimum(lower, s)
  }
  let mut upper = -1.0e300
  for i in 0..<a.length() {
    let mut s = 0.0
    for j in 0..<a[0].length() {
      s = s + a[i][j] * q[j]
    }
    upper = @cmp.maximum(upper, s)
  }
  (lower, upper)
}

///|
/// 仮想プレイ(7章)。最初の回は両者とも添字0を選び、経験分布を返す
fn fictitious_play(a : Array[Array[Double]], iters : Int) -> (Array[Double], Array[Double]) {
  let m = a.length()
  let n = a[0].length()
  let cnt_r = Array::make(m, 0.0)
  let cnt_c = Array::make(n, 0.0)
  let sum_r = Array::make(m, 0.0)
  let sum_c = Array::make(n, 0.0)
  let mut i = 0
  let mut j = 0
  for _ in 0..<iters {
    cnt_r[i] = cnt_r[i] + 1.0
    cnt_c[j] = cnt_c[j] + 1.0
    for k in 0..<m {
      sum_r[k] = sum_r[k] + a[k][j]
    }
    for k in 0..<n {
      sum_c[k] = sum_c[k] + a[i][k]
    }
    i = 0
    for k in 1..<m {
      if sum_r[k] > sum_r[i] {
        i = k
      }
    }
    j = 0
    for k in 1..<n {
      if sum_c[k] < sum_c[j] {
        j = k
      }
    }
  }
  let total = iters.to_double()
  (cnt_r.map(fn(c) { c / total }), cnt_c.map(fn(c) { c / total }))
}

///|
fn expected(a : Array[Array[Double]], p : Array[Double], q : Array[Double]) -> Double {
  let mut s = 0.0
  for i in 0..<a.length() {
    for j in 0..<a[0].length() {
      s = s + p[i] * a[i][j] * q[j]
    }
  }
  s
}

///|
fn label(names : Array[String], s : (Int, Int)) -> String {
  "先発 \{names[s.0]} / 控え \{names[s.1]}"
}

///|
fn print_check(
  name : String,
  a : Array[Array[Double]],
  value : Double,
  p : Array[Double],
  q : Array[Double],
) -> Unit {
  let (lo, up) = interval(a, p, q)
  let width = up - lo
  let inside = value >= lo - 1.0e-9 && value <= up + 1.0e-9
  let strict = if inside && width <= 1.0e-9 { "合格" } else { "不合格" }
  let loose = if inside && width < 0.05 { "合格" } else { "不合格" }
  println(
    "\{name}: 値 \{sfmt(value, 4)} 区間 [\{sfmt(lo, 4)}, \{sfmt(up, 4)}] 幅 \{fmt(width, 6)} 判定(1e-9) \{strict} 判定(0.05) \{loose}",
  )
}

///|
fn main {
  let my_names = ["ガブリアス", "ドドゲザン", "ギャラドス"]
  let op_names = ["バンギラス", "ブリジュラス", "カバルドン"]
  // HP と素早さは pkdx stat-calc、平均ダメージは pkdx damage の16個の値の平均(切り捨て)
  let model : Model = {
    my_hp: [183, 175, 170],
    my_spe: [122, 70, 101],
    op_hp: [175, 165, 183],
    op_spe: [81, 105, 67],
    dmg_mo: [[189, 164, 89], [34, 60, 64], [147, 31, 139]],
    dmg_om: [[87, 36, 101], [195, 48, 85], [96, 159, 0]],
  }
  let t_max = 10
  println("== 入力: 1回の攻撃の平均ダメージ(防御側の HP に対する割合) ==")
  for x in 0..<3 {
    let cells = Array::makei(3, fn(y) {
      "\{op_names[y]} \{fmt(100.0 * model.dmg_mo[x][y].to_double() / model.op_hp[y].to_double(), 1)}%"
    })
    println("\{my_names[x]}(素早さ \{model.my_spe[x]}) → \{cells.join(" / ")}")
  }
  for y in 0..<3 {
    let cells = Array::makei(3, fn(x) {
      "\{my_names[x]} \{fmt(100.0 * model.dmg_om[y][x].to_double() / model.my_hp[x].to_double(), 1)}%"
    })
    println("\{op_names[y]}(素早さ \{model.op_spe[y]}) → \{cells.join(" / ")}")
  }
  println("")
  println("== 1. 選出の列挙(3体から先発1体と控え1体) ==")
  let sel = selections()
  for k in 0..<sel.length() {
    println("\{k}: 自分 \{label(my_names, sel[k])}  相手 \{label(op_names, sel[k])}")
  }
  println("")
  println("== 2. セルの動的計画法(打ち切り \{t_max} ターン、値は ±1 の評価値) ==")
  let n = sel.length()
  let a = Array::makei(n, fn(_) { Array::make(n, 0.0) })
  let reach = Array::makei(n, fn(_) { Array::make(n, 0.0) })
  let mut states = 0
  for i in 0..<n {
    for j in 0..<n {
      let cell : Cell = {
        model,
        me: sel[i],
        op: sel[j],
        t_max,
        memo: Map([]),
      }
      let hm = [model.my_hp[sel[i].0], model.my_hp[sel[i].1]]
      let ho = [model.op_hp[sel[j].0], model.op_hp[sel[j].1]]
      let (v, r) = cell.value(0, hm, 0, ho, 0)
      a[i][j] = v
      reach[i][j] = r
      states = states + cell.memo.length()
    }
  }
  println("行: 自分の選出、列: 相手の選出")
  println("         0        1        2        3        4        5")
  for i in 0..<n {
    println("\{i}: \{a[i].map(fn(v) { sfmt(v, 4) }).join("  ")}")
  }
  println("解いた状態の数(36セルの合計): \{states}")
  println("")
  println("== 3. 均衡(シンプレックス法) ==")
  let sol = solve_zero_sum(a)
  println("ゲームの値(評価値): \{fmt(sol.value, 4)}")
  for k in 0..<n {
    if sol.row[k] > 1.0e-9 {
      println("自分 \{k}: \{label(my_names, sel[k])}  \{fmt(sol.row[k], 4)}")
    }
  }
  for k in 0..<n {
    if sol.col[k] > 1.0e-9 {
      println("相手 \{k}: \{label(op_names, sel[k])}  \{fmt(sol.col[k], 4)}")
    }
  }
  println("均衡どうしで打ち切りまで決着しない確率: \{fmt(expected(reach, sol.row, sol.col), 4)}")
  println("")
  println("== 4. 検算(保証区間 [min_j (pᵀA)_j, max_i (Aq)_i]) ==")
  print_check("シンプレックス法", a, sol.value, sol.row, sol.col)
  let (fp_p, fp_q) = fictitious_play(a, 10000)
  print_check("仮想プレイ1万回", a, expected(a, fp_p, fp_q), fp_p, fp_q)
  let uniform = Array::make(n, 1.0 / n.to_double())
  print_check("両者とも等確率", a, expected(a, uniform, uniform), uniform, uniform)
  println("")
  println("== 5. 相手の選出の使用率に対する後悔 ==")
  // 相手の構築の使い手が各選出を選ぶ割合(例示のための値)
  let usage = [0.25, 0.25, 0.15, 0.15, 0.10, 0.10]
  println("使用率: \{usage.map(fn(u) { fmt(u, 2) }).join(" ")}")
  let a_sigma = Array::makei(n, fn(i) {
    let mut s = 0.0
    for j in 0..<n {
      s = s + a[i][j] * usage[j]
    }
    s
  })
  let base = expected(a, sol.row, usage)
  println("均衡の戦略の、使用率に対する期待評価値: \{fmt(base, 4)}")
  let mut br = 0
  for i in 0..<n {
    if a_sigma[i] > a_sigma[br] {
      br = i
    }
    println("自分 \{i}: 期待評価値 \{sfmt(a_sigma[i], 4)}  後悔 \{sfmt(a_sigma[i] - base, 4)}")
  }
  let mut worst = a[br][0]
  for j in 1..<n {
    worst = @cmp.minimum(worst, a[br][j])
  }
  println("最良応答: 自分 \{br}(\{label(my_names, sel[br])})")
  println("最良応答の最悪の評価値: \{sfmt(worst, 4)}  均衡の保証: \{sfmt(sol.value, 4)}")
}
