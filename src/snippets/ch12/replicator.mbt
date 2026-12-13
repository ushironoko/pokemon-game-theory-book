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
/// 強さ s と3すくみの強さ kappa から勝率の行列を作る。
/// ±1 の尺度で u_ij = (s_i - s_j) + kappa * c_ij(c は A→B→C→A の向きに +1)、勝率は (1 + u) / 2
fn make_matrix(s : Array[Double], kappa : Double) -> Array[Array[Double]] {
  let c = [[0.0, 1.0, -1.0], [-1.0, 0.0, 1.0], [1.0, -1.0, 0.0]]
  Array::makei(3, fn(i) {
    Array::makei(3, fn(j) { (1.0 + (s[i] - s[j]) + kappa * c[i][j]) / 2.0 })
  })
}

///|
/// レプリケーター動学の右辺: dσ_i/dt = σ_i ((Aσ)_i - σᵀAσ)
fn velocity(a : Array[Array[Double]], x : Array[Double]) -> Array[Double] {
  let ax = Array::makei(3, fn(i) {
    a[i][0] * x[0] + a[i][1] * x[1] + a[i][2] * x[2]
  })
  let avg = x[0] * ax[0] + x[1] * ax[1] + x[2] * ax[2]
  Array::makei(3, fn(i) { x[i] * (ax[i] - avg) })
}

///|
fn axpy(x : Array[Double], k : Array[Double], h : Double) -> Array[Double] {
  Array::makei(3, fn(i) { x[i] + h * k[i] })
}

///|
/// 4次のルンゲ・クッタ法で dt だけ進める
fn rk4_step(a : Array[Array[Double]], x : Array[Double], dt : Double) -> Array[Double] {
  let k1 = velocity(a, x)
  let k2 = velocity(a, axpy(x, k1, dt / 2.0))
  let k3 = velocity(a, axpy(x, k2, dt / 2.0))
  let k4 = velocity(a, axpy(x, k3, dt))
  Array::makei(3, fn(i) {
    x[i] + dt / 6.0 * (k1[i] + 2.0 * k2[i] + 2.0 * k3[i] + k4[i])
  })
}

///|
/// オイラー法で dt だけ進める(刻みが粗いときの比較用)
fn euler_step(a : Array[Array[Double]], x : Array[Double], dt : Double) -> Array[Double] {
  axpy(x, velocity(a, x), dt)
}

///|
/// KL情報量 D(p || q) = Σ p_i ln(p_i / q_i)。p_i = 0 の項は0
fn kl(p : Array[Double], q : Array[Double]) -> Double {
  let mut total = 0.0
  for i in 0..<3 {
    if p[i] > 0.0 {
      total = total + p[i] * @math.ln(p[i] / q[i])
    }
  }
  total
}

///|
fn show(x : Array[Double]) -> String {
  "(\{fmt(x[0], 3)}, \{fmt(x[1], 3)}, \{fmt(x[2], 3)})"
}

///|
fn run(title : String, a : Array[Array[Double]], eq : Array[Double]) -> Unit {
  println("== \{title} ==")
  println("勝率の行列: A→B \{fmt(a[0][1], 3)}, B→C \{fmt(a[1][2], 3)}, C→A \{fmt(a[2][0], 3)}")
  println("均衡 σ* = \{show(eq)}")
  let dt = 0.05
  let steps = 20000
  let mut x = [0.6, 0.3, 0.1]
  let avg = [0.0, 0.0, 0.0]
  for n in 0..=steps {
    if (n <= 2000 && n % 500 == 0) || n == steps {
      let t = n.to_double() * dt
      println(
        "t = \{fmt(t, 0)}: σ = \{show(x)}, KL(σ* || σ) = \{fmt(kl(eq, x), 6)}",
      )
    }
    if n < steps {
      for i in 0..<3 {
        avg[i] = avg[i] + x[i] / steps.to_double()
      }
      x = rk4_step(a, x, dt)
    }
  }
  println("t = 0〜1000 の時間平均: \{show(avg)}")
  println("")
}

///|
fn main {
  // 勝率は例示のための値
  let pure_cycle = make_matrix([0.0, 0.0, 0.0], 0.3)
  let weak_trend = make_matrix([0.05, 0.0, -0.05], 0.3)
  let strong_trend = make_matrix([0.2, 0.0, -0.2], 0.3)
  run("3すくみだけ", pure_cycle, [1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0])
  // 3すくみが残るとき、均衡は (u_BC, u_CA, u_AB) に比例する
  run("3すくみ + 小さな強さの差", weak_trend, [0.35 / 0.9, 0.2 / 0.9, 0.35 / 0.9])
  run("3すくみ + 大きな強さの差", strong_trend, [1.0, 0.0, 0.0])
  // 刻みの粗いオイラー法では、3すくみだけの行列でも KL が増えていく
  println("== 3すくみだけ: オイラー法(dt = 0.5)で同じ時間だけ進めた場合 ==")
  let eq = [1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0]
  let mut x = [0.6, 0.3, 0.1]
  for n in 0..=2000 {
    if n % 500 == 0 {
      println("t = \{fmt(n.to_double() * 0.5, 0)}: KL(σ* || σ) = \{fmt(kl(eq, x), 6)}")
    }
    if n < 2000 {
      x = euler_step(pure_cycle, x, 0.5)
    }
  }
}
