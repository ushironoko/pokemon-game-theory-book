## ゲームの表現

- **添字**(index): 同じ種類の量のうちどれを指すかを表す、記号の右下に付ける番号。本書の数式では1から、コードでは0から数える。[付録 数式の読み方](/appendix/notation/)
- **列ベクトル**(column vector): 数を縦に並べたベクトル。本書の混合戦略 $p$、$q$ は列ベクトルとして扱う。[付録 数式の読み方](/appendix/notation/)
- **行ベクトル**(row vector): 数を横に並べたベクトル。列ベクトルを転置したもの。[付録 数式の読み方](/appendix/notation/)
- **転置**(transpose): 行列やベクトルの行と列を入れ替える操作。右肩に $\top$ を付けて表す。[付録 数式の読み方](/appendix/notation/)
- **行列の積**(matrix product): 左の行列の行と右の行列の列について、対応する成分の積を足した値を並べた行列。$(AB)_{il} = \sum_j A_{ij} B_{jl}$。[付録 数式の読み方](/appendix/notation/)

## 均衡と解

- **argmax**(arg max): 最大値をとる添字(引数)を表す記号。最大値をとる添字が複数あるときはその集合を表す。[付録 数式の読み方](/appendix/notation/)

## 計算の方法

- **O記法**(big O notation): 量が大きくなるときの別の量の増え方(減り方)を、定数倍を無視して表す記法。$f(n) = O(g(n))$ は、十分大きな $n$ である定数 $C$ について $f(n) \le C\,g(n)$ が成り立つことを表す。[付録 数式の読み方](/appendix/notation/)

## 数値計算と実装

- **絶対値**(absolute value): 数から符号を取った値。$|x - y|$ は2つの数の差の大きさを表す。[付録 数式の読み方](/appendix/notation/)
- **平方根**(square root): 2乗するとその数になる0以上の数。[付録 数式の読み方](/appendix/notation/)
- **指数関数**(exponential function): 定数 $e \approx 2.718$ の $x$ 乗 $e^x$ を返す関数。$\exp(x)$ と書く。[付録 数式の読み方](/appendix/notation/)
- **自然対数**(natural logarithm): 指数関数の逆の関数。$e^y = x$ となる $y$ を $\ln x$ と書く。[付録 数式の読み方](/appendix/notation/)
