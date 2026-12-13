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
/// 利得行列 a の均衡をシンプレックス法で求める(plans/lib/game_lib.mbt と同じもの)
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
/// 戦略の組 (p, q) の搾取可能性: max_i (Aq)_i - min_j (pᵀA)_j
fn exploitability(
  a : Array[Array[Double]],
  p : Array[Double],
  q : Array[Double],
) -> Double {
  let m = a.length()
  let n = a[0].length()
  let mut best_row = -1.0e300
  for i in 0..<m {
    let mut s = 0.0
    for j in 0..<n {
      s = s + a[i][j] * q[j]
    }
    if s > best_row {
      best_row = s
    }
  }
  let mut best_col = 1.0e300
  for j in 0..<n {
    let mut s = 0.0
    for i in 0..<m {
      s = s + p[i] * a[i][j]
    }
    if s < best_col {
      best_col = s
    }
  }
  best_row - best_col
}

///|
/// ゲーム木の節点。kind は 0: 終端, 1: 自然, 2: 自分, 3: 相手
struct Node {
  kind : Int
  info : Int
  depth : Int
  children : Array[Int]
  probs : Array[Double]
  win : Double
}

///|
/// 情報集合ごとの累積後悔と、平均戦略を作るための戦略の重み付きの和
struct InfoSet {
  name : String
  owner : Int
  actions : Array[String]
  regret : Array[Double]
  strat_sum : Array[Double]
  cur : Array[Double]
}

///|
fn InfoSet::new(name : String, owner : Int, actions : Array[String]) -> InfoSet {
  let k = actions.length()
  {
    name,
    owner,
    actions,
    regret: Array::make(k, 0.0),
    strat_sum: Array::make(k, 0.0),
    cur: Array::make(k, 1.0 / k.to_double()),
  }
}

///|
/// 後悔マッチング(15章の1つ目の実験と同じ規則)を現在の戦略に反映する
fn InfoSet::update_strategy(self : InfoSet) -> Unit {
  let k = self.actions.length()
  let mut total = 0.0
  for a in 0..<k {
    if self.regret[a] > 0.0 {
      total = total + self.regret[a]
    }
  }
  for a in 0..<k {
    self.cur[a] = if total > 0.0 {
      (if self.regret[a] > 0.0 { self.regret[a] } else { 0.0 }) / total
    } else {
      1.0 / k.to_double()
    }
  }
}

///|
/// 平均戦略: 自分の到達確率で重みを付けた戦略の和を正規化したもの
fn InfoSet::average(self : InfoSet) -> Array[Double] {
  let total = self.strat_sum.fold(init=0.0, fn(s, v) { s + v })
  if total > 0.0 {
    self.strat_sum.map(fn(v) { v / total })
  } else {
    self.strat_sum.map(fn(_) { 1.0 / self.strat_sum.length().to_double() })
  }
}

///|
struct Game {
  nodes : Array[Node]
  infos : Array[InfoSet]
}

///|
fn Game::add(self : Game, node : Node) -> Int {
  self.nodes.push(node)
  self.nodes.length() - 1
}

///|
/// 型が見えない2段のゲームを作る(勝率と事前確率は例示のための値)
fn build_game() -> Game {
  let game : Game = {
    nodes: [],
    infos: [
      InfoSet::new("相手(型A)", 2, ["カイリュー", "サーフゴー"]),
      InfoSet::new("相手(型B)", 2, ["カイリュー", "サーフゴー"]),
      InfoSet::new("自分(カイリューを見た)", 1, ["げきりん", "交代"]),
      InfoSet::new("自分(サーフゴーを見た)", 1, ["じしん", "交代"]),
    ],
  }
  // 終端の勝率 win[型][相手の行動][自分の行動]
  let win = [
    [[0.30, 0.55], [0.60, 0.50]],
    [[0.80, 0.35], [0.60, 0.50]],
  ]
  let root = game.add({
    kind: 1,
    info: -1,
    depth: 0,
    children: [],
    probs: [0.4, 0.6],
    win: 0.0,
  })
  for th in 0..<2 {
    let opp = game.add({
      kind: 3,
      info: th,
      depth: 1,
      children: [],
      probs: [],
      win: 0.0,
    })
    game.nodes[root].children.push(opp)
    for b in 0..<2 {
      let me = game.add({
        kind: 2,
        info: 2 + b,
        depth: 2,
        children: [],
        probs: [],
        win: 0.0,
      })
      game.nodes[opp].children.push(me)
      for a in 0..<2 {
        let leaf = game.add({
          kind: 0,
          info: -1,
          depth: 3,
          children: [],
          probs: [],
          win: win[th][b][a],
        })
        game.nodes[me].children.push(leaf)
      }
    }
  }
  game
}

///|
/// CFR の1回の走査。現在の戦略で節点の値(自分の勝率)を返し、
/// 手番が update のプレイヤーなら反実仮想後悔と平均戦略の和を更新する。
/// r1, r2, rc は自分・相手・自然の到達確率、weight は平均戦略の重み
fn Game::cfr(
  self : Game,
  v : Int,
  r1 : Double,
  r2 : Double,
  rc : Double,
  update : Int,
  weight : Double,
) -> Double {
  let node = self.nodes[v]
  if node.kind == 0 {
    return node.win
  }
  if node.kind == 1 {
    let mut s = 0.0
    for k in 0..<node.children.length() {
      s = s +
        node.probs[k] *
        self.cfr(node.children[k], r1, r2, rc * node.probs[k], update, weight)
    }
    return s
  }
  let info = self.infos[node.info]
  let k = node.children.length()
  let vals = Array::make(k, 0.0)
  let mut value = 0.0
  for a in 0..<k {
    let pa = info.cur[a]
    vals[a] = if info.owner == 1 {
      self.cfr(node.children[a], r1 * pa, r2, rc, update, weight)
    } else {
      self.cfr(node.children[a], r1, r2 * pa, rc, update, weight)
    }
    value = value + pa * vals[a]
  }
  if info.owner == update || update == 0 {
    // 反実仮想の到達確率: 自分以外(相手と自然)だけの積
    let cf = if info.owner == 1 { r2 * rc } else { r1 * rc }
    let own = if info.owner == 1 { r1 } else { r2 }
    let sign = if info.owner == 1 { 1.0 } else { -1.0 }
    for a in 0..<k {
      info.regret[a] = info.regret[a] + cf * sign * (vals[a] - value)
      info.strat_sum[a] = info.strat_sum[a] + weight * own * info.cur[a]
    }
  }
  value
}

///|
/// 平均戦略で節点の値を計算する。br_player の手番では br の行動を選ぶ
fn Game::eval_avg(
  self : Game,
  v : Int,
  br_player : Int,
  br : Array[Int],
) -> Double {
  let node = self.nodes[v]
  if node.kind == 0 {
    return node.win
  }
  if node.kind == 1 {
    let mut s = 0.0
    for k in 0..<node.children.length() {
      s = s + node.probs[k] * self.eval_avg(node.children[k], br_player, br)
    }
    return s
  }
  let info = self.infos[node.info]
  if info.owner == br_player && br[node.info] >= 0 {
    return self.eval_avg(node.children[br[node.info]], br_player, br)
  }
  let avg = info.average()
  let mut s = 0.0
  for a in 0..<node.children.length() {
    s = s + avg[a] * self.eval_avg(node.children[a], br_player, br)
  }
  s
}

///|
/// 相手(br_player 以外)と自然だけの到達確率を、節点ごとに求める
fn Game::reach_others(self : Game, br_player : Int) -> Array[Double] {
  let reach = Array::make(self.nodes.length(), 0.0)
  reach[0] = 1.0
  for v in 0..<self.nodes.length() {
    let node = self.nodes[v]
    if node.kind == 1 {
      for k in 0..<node.children.length() {
        reach[node.children[k]] = reach[v] * node.probs[k]
      }
    } else if node.kind >= 2 {
      let info = self.infos[node.info]
      let avg = info.average()
      for a in 0..<node.children.length() {
        reach[node.children[a]] = if info.owner == br_player {
          reach[v]
        } else {
          reach[v] * avg[a]
        }
      }
    }
  }
  reach
}

///|
/// 木の上で br_player の最良応答を求め、そのときの自分の勝率を返す。
/// 深い情報集合から順に、情報集合に属する節点の値を到達確率で重み付けして比べる
fn Game::best_response_value(self : Game, br_player : Int) -> Double {
  let reach = self.reach_others(br_player)
  let br = Array::make(self.infos.length(), -1)
  let max_b = self.nodes.fold(init=0, fn(m, nd) { if nd.depth > m { nd.depth } else { m } })
  for d = max_b; d >= 0; d = d - 1 {
    for i in 0..<self.infos.length() {
      if self.infos[i].owner != br_player {
        continue
      }
      let k = self.infos[i].actions.length()
      let cfv = Array::make(k, 0.0)
      let mut found = false
      for v in 0..<self.nodes.length() {
        let node = self.nodes[v]
        if node.kind >= 2 && node.info == i && node.depth == d {
          found = true
          for a in 0..<k {
            cfv[a] = cfv[a] +
              reach[v] * self.eval_avg(node.children[a], br_player, br)
          }
        }
      }
      if found {
        // 自分は勝率を最大に、相手は最小にする行動を選ぶ
        let mut best = 0
        for a in 1..<k {
          if (br_player == 1 && cfv[a] > cfv[best]) ||
            (br_player == 2 && cfv[a] < cfv[best]) {
            best = a
          }
        }
        br[i] = best
      }
    }
  }
  self.eval_avg(0, br_player, br)
}

///|
/// 平均戦略の搾取可能性: 自分の最良応答の勝率 - 相手の最良応答に対する勝率
fn Game::expl(self : Game) -> Double {
  self.best_response_value(1) - self.best_response_value(2)
}

///|
/// CFR を t_max 回まわす。plus が true なら CFR+(交互の更新、後悔の切り捨て、線形の重み)
fn run_cfr(plus : Bool, t_max : Int, checkpoints : Array[Int]) -> (Game, Array[Double]) {
  let game = build_game()
  let out : Array[Double] = []
  let mut next = 0
  for t in 1..=t_max {
    if plus {
      for p in [1, 2] {
        for info in game.infos {
          info.update_strategy()
        }
        let _ = game.cfr(0, 1.0, 1.0, 1.0, p, t.to_double())
        for info in game.infos {
          if info.owner == p {
            for a in 0..<info.regret.length() {
              if info.regret[a] < 0.0 {
                info.regret[a] = 0.0
              }
            }
          }
        }
      }
    } else {
      for info in game.infos {
        info.update_strategy()
      }
      let _ = game.cfr(0, 1.0, 1.0, 1.0, 0, 1.0)
    }
    if next < checkpoints.length() && t == checkpoints[next] {
      next = next + 1
      out.push(game.expl())
    }
  }
  (game, out)
}

///|
fn main {
  // 標準形: 自分の純粋戦略 (カイリューを見たとき, サーフゴーを見たとき) 4つ、
  // 相手の純粋戦略 (型Aの行動, 型Bの行動) 4つ
  let prior = [0.4, 0.6]
  let win = [[[0.30, 0.55], [0.60, 0.50]], [[0.80, 0.35], [0.60, 0.50]]]
  let a = Array::makei(4, fn(r) {
    Array::makei(4, fn(c) {
      let mine = [r / 2, r % 2]
      let theirs = [c / 2, c % 2]
      let mut s = 0.0
      for th in 0..<2 {
        let b = theirs[th]
        s = s + prior[th] * win[th][b][mine[b]]
      }
      s
    })
  })
  let sol = solve_zero_sum(a)
  let mut pure_guarantee = -1.0
  for r in 0..<4 {
    let row_min = a[r].fold(init=1.0, fn(m, x) { if x < m { x } else { m } })
    if row_min > pure_guarantee {
      pure_guarantee = row_min
    }
  }
  println("== 標準形(4×4)をシンプレックス法で解いた結果 ==")
  println("ゲームの値\t" + fmt(sol.value, 6))
  println("型Aがカイリューを出す確率\t" + fmt(sol.col[0] + sol.col[1], 4))
  println("型Bがカイリューを出す確率\t" + fmt(sol.col[0] + sol.col[2], 4))
  println("カイリューを見て げきりん\t" + fmt(sol.row[0] + sol.row[1], 4))
  println("サーフゴーを見て じしん\t" + fmt(sol.row[0] + sol.row[2], 4))
  println("純粋戦略だけで保証できる勝率\t" + fmt(pure_guarantee, 4))
  println("")
  let checkpoints = [1, 10, 100, 1000, 10000, 100000]
  let (cfr_game, cfr_expl) = run_cfr(false, 100000, checkpoints)
  let (_, plus_expl) = run_cfr(true, 100000, checkpoints)
  println("== 平均戦略の搾取可能性(木の上の最良応答で計算) ==")
  println("回数\tCFR\tCFR+")
  for k in 0..<checkpoints.length() {
    println("\{checkpoints[k]}\t" + fmt(cfr_expl[k], 6) + "\t" + fmt(plus_expl[k], 6))
  }
  println("")
  println("== CFR 100000回の平均戦略 ==")
  for info in cfr_game.infos {
    let avg = info.average()
    let parts = Array::makei(avg.length(), fn(k) {
      info.actions[k] + " " + fmt(avg[k], 4)
    })
    println(info.name + "\t" + parts.join(", "))
  }
  let x_a = cfr_game.infos[0].average()[0]
  let x_b = cfr_game.infos[1].average()[0]
  let post_a = prior[0] * x_a / (prior[0] * x_a + prior[1] * x_b)
  println("カイリューを見たときの型Aの事後確率\t" + fmt(post_a, 4))
  println("平均戦略の勝率\t" + fmt(cfr_game.eval_avg(0, 0, [-1, -1, -1, -1]), 6))
  // 検算: 行動戦略を純粋戦略の確率に直し、標準形で搾取可能性を計算する
  let me_k = cfr_game.infos[2].average()
  let me_s = cfr_game.infos[3].average()
  let op_f = cfr_game.infos[0].average()
  let op_d = cfr_game.infos[1].average()
  let p = Array::makei(4, fn(r) { me_k[r / 2] * me_s[r % 2] })
  let q = Array::makei(4, fn(c) { op_f[c / 2] * op_d[c % 2] })
  println("標準形で計算した搾取可能性\t" + fmt(exploitability(a, p, q), 6))
}
