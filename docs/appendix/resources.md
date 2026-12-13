---
title: 参考文献とさらに学ぶには
description: 本文で引用した文献の書誌を分野ごとにまとめ、引用している章を示す。本書の次に読む教科書の案内。
sidebar:
  label: 参考文献
---

本文で引用した文献を、分野ごとに並べます。各文献には、書誌(著者、年、題名、掲載先、DOI か URL)、内容の説明、引用している章へのリンクを示します。書誌は、出版社のページ、DOI の登録データ、arXiv、学会の論文集のページなどで照合したものです(2026年12月12日)。7名以上の共著は、筆頭の3名と et al. で示します。同じ分野の中は、最初に引用した章の順に並べています。

最後の「さらに学ぶには」では、本書を読み終えた後に進む教科書を、何を学ぶのに向いているかとともに挙げます。

## ゲーム理論の基礎

均衡の概念と、その存在を示した古典です。

- von Neumann, J., & Morgenstern, O. (1944). *Theory of Games and Economic Behavior*. Princeton University Press. 60周年記念版(2007): <https://doi.org/10.1515/9781400829460>
  戦略のゲームの数学理論を、経済と社会組織の分析に用いた書籍です。[1章](/model/01-game/)、[25章](/advanced/25-series/)で引用しています。
- Nash, J. F. (1950). Equilibrium points in n-person games. *Proceedings of the National Academy of Sciences*, 36(1), 48-49. <https://doi.org/10.1073/pnas.36.1.48>
  各プレイヤーの純粋戦略が有限個の n 人ゲームには、混合戦略の範囲で必ず均衡点(ナッシュ均衡)が存在することを、不動点定理で示した短い論文です。[3章](/model/03-saddle-point/)、[4章](/model/04-mixed-strategy/)、[5章](/solve/05-minimax/)、[26章](/advanced/26-general-sum/)で引用しています。
- von Neumann, J. (1928). Zur Theorie der Gesellschaftsspiele. *Mathematische Annalen*, 100(1), 295-320. <https://doi.org/10.1007/BF01448847>
  2人零和ゲームで混合戦略を許すと、マックスミニとミニマックスが一致すること(ミニマックス定理)を証明した論文です。[5章](/solve/05-minimax/)で引用しています。
- Shapley, L. S. (1953). Stochastic games. *Proceedings of the National Academy of Sciences*, 39(10), 1095-1100. <https://doi.org/10.1073/pnas.39.10.1095>
  両者の行動に応じて状態が確率的に移る2人零和の確率ゲームを導入し、各段階で正の確率で終わる場合にゲームの値と定常な最適戦略が存在することを示した論文です。[10章](/battle/10-turns/)、[17章](/learning/17-reinforcement-learning/)で引用しています。
- McKelvey, R. D., & Palfrey, T. R. (1995). Quantal response equilibria for normal form games. *Games and Economic Behavior*, 10(1), 6-38. <https://doi.org/10.1006/game.1995.1023>
  期待利得の高い戦略ほど高い確率で選ぶ確率的な選び方を均衡の概念に組み込んだ量的応答均衡を定義し、選び方の誤りが0に近づくとナッシュ均衡に近づくことなどを示した論文です。[19章](/learning/19-gradient/)で引用しています。
- Aumann, R. J. (1974). Subjectivity and correlation in randomized strategies. *Journal of Mathematical Economics*, 1(1), 67-96. <https://doi.org/10.1016/0304-4068(74)90037-8>
  共通の乱数の信号で戦略の選択を相関させる相関均衡を導入し、ナッシュ均衡では得られない利得の組を達成しうることを示した論文です。[26章](/advanced/26-general-sum/)で引用しています。
- Lemke, C. E., & Howson, J. T., Jr. (1964). Equilibrium points of bimatrix games. *Journal of the Society for Industrial and Applied Mathematics*, 12(2), 413-423. <https://doi.org/10.1137/0112033>
  双行列ゲームの均衡点の存在を構成的に示して均衡点を計算する手続き(レムケ・ハウソン法)を与え、非退化なら均衡点の数が有限で奇数であることを示した論文です。[26章](/advanced/26-general-sum/)で引用しています。
- Nash, J. (1951). Non-cooperative games. *Annals of Mathematics*, 54(2), 286-295. <https://doi.org/10.2307/1969529>
  非協力ゲームと均衡点の概念を定式化し、均衡点の存在をブラウワーの不動点定理で証明した論文です。[26章](/advanced/26-general-sum/)で引用しています。

## 不完備情報・展開形ゲーム・繰り返しゲーム

見えない型、手順と知識、試合をまたぐ情報を扱う文献です。

- Harsanyi, J. C. (1967). Games with incomplete information played by "Bayesian" players, I-III. Part I. The basic model. *Management Science*, 14(3), 159-182. <https://doi.org/10.1287/mnsc.14.3.159>
  利得などのゲームの構造が一部のプレイヤーにわからない不完備情報のゲームを、プレイヤーの型と、型についての確率を導入して扱う基本モデルを示した論文です(3部作の第1部)。[13章](/imperfect/13-hidden-types/)で引用しています。
- Harsanyi, J. C. (1968a). Games with incomplete information played by "Bayesian" players. Part II. Bayesian equilibrium points. *Management Science*, 14(5), 320-334. <https://doi.org/10.1287/mnsc.14.5.320>
  整合的な不完備情報のゲームが完備情報のベイジアンゲームと同値になり、そのナッシュ均衡がもとのゲームの均衡(ベイジアン均衡点)を与えることを示した第2部です。[13章](/imperfect/13-hidden-types/)で引用しています。
- Harsanyi, J. C. (1968b). Games with incomplete information played by 'Bayesian' players. Part III. The basic probability distribution of the game. *Management Science*, 14(7), 486-502. <https://doi.org/10.1287/mnsc.14.7.486>
  各プレイヤーの確率が共通の基本確率分布から条件付き分布として導かれる整合的なゲームと、そうでないゲームを区別して分析した第3部です。[13章](/imperfect/13-hidden-types/)で引用しています。
- Koller, D., Megiddo, N., & von Stengel, B. (1994). Fast algorithms for finding randomized strategies in game trees. In *Proceedings of the 26th Annual ACM Symposium on Theory of Computing (STOC '94)*, pp. 750-759. <https://doi.org/10.1145/195058.195451>
  不完全情報のゲームを標準形に直すと指数的に大きくなる問題に対して、ゲーム木の大きさに比例する系列形を使い、最適な戦略を線形計画法などで効率よく求める方法を示した論文です。[14章](/imperfect/14-extensive-form/)で引用しています。
- Koller, D., Megiddo, N., & von Stengel, B. (1996). Efficient computation of equilibria for extensive two-person games. *Games and Economic Behavior*, 14(2), 247-259. <https://doi.org/10.1006/game.1996.0051>
  完全記憶を持つ2人の零和でない展開形ゲームの均衡を、系列形から得られる小さな線形相補性問題をレムケの方法で解いて計算できることを示した論文です。[14章](/imperfect/14-extensive-form/)で引用しています。
- Kuhn, H. W. (1953). Extensive games and the problem of information. In H. W. Kuhn & A. W. Tucker (Eds.), *Contributions to the Theory of Games, Vol. II* (Annals of Mathematics Studies 28), pp. 193-216. Princeton University Press. <https://doi.org/10.1515/9781400881970-012>
  情報集合を使って展開形ゲームを一般的に定式化し、完全記憶のもとで混合戦略と行動戦略が同等であること(クーンの定理)などを示した論文です。[14章](/imperfect/14-extensive-form/)で引用しています。
- Selten, R. (1965). Spieltheoretische Behandlung eines Oligopolmodells mit Nachfrageträgheit. Teil I: Bestimmung des dynamischen Preisgleichgewichts; Teil II: Eigenschaften des dynamischen Preisgleichgewichts. *Zeitschrift für die gesamte Staatswissenschaft*, 121, 301-324 (Teil I), 667-689 (Teil II). <https://www.jstor.org/stable/40748884> , <https://www.jstor.org/stable/40748908>
  需要に慣性がある寡占モデルの分析の中で、後に部分ゲーム完全均衡と呼ばれる均衡の考え方を初めて導入した論文です(2部構成)。[14章](/imperfect/14-extensive-form/)で引用しています。
- von Stengel, B. (1996). Efficient computation of behavior strategies. *Games and Economic Behavior*, 14(2), 220-246. <https://doi.org/10.1006/game.1996.0050>
  系列形を定式化し、完全記憶を持つ2人零和の展開形ゲームの行動戦略を、ゲーム木の大きさに比例する大きさの線形計画問題で求められることを示した論文です。[14章](/imperfect/14-extensive-form/)で引用しています。
- Aumann, R. J., & Maschler, M. B. (1995). *Repeated Games with Incomplete Information* (with the collaboration of R. E. Stearns). Cambridge, MA: MIT Press. ISBN 0-262-01147-6.
  不完備情報の繰り返しゲームで、私的な情報を持つプレイヤーがその情報をどう使い、どこまで明かすべきかを分析した1966年から1968年の研究報告を再録し、その後の発展を加えた書籍です。[25章](/advanced/25-series/)で引用しています。

## 均衡の計算

線形計画法、反復法、大きな行列の解き方と、計算の難しさを扱う文献です。

- Adler, I. (2013). The equivalence of linear programs and zero-sum games. *International Journal of Game Theory*, 42(1), 165-177. <https://doi.org/10.1007/s00182-012-0328-8>
  Dantzig (1951) の線形計画問題から零和ゲームへの帰着に残っていた例外の場合を補い、両者の等価性を完全な形で示した論文です。[6章](/solve/06-linear-programming/)で引用しています。
- Bland, R. G. (1977). New finite pivoting rules for the simplex method. *Mathematics of Operations Research*, 2(2), 103-107. <https://doi.org/10.1287/moor.2.2.103>
  シンプレックス法が巡回せずに有限回で終わることを保証する簡単なピボットの規則(ブランドの規則)を与え、その有限性を証明した論文です。[6章](/solve/06-linear-programming/)で引用しています。
- Dantzig, G. B. (1951). A proof of the equivalence of the programming problem and the game problem. In T. C. Koopmans (Ed.), *Activity Analysis of Production and Allocation* (Cowles Commission Monograph No. 13), pp. 330-335. New York: Wiley. <https://cowles.yale.edu/research/cfm-13-activity-analysis-production-and-allocation>
  線形計画問題と2人零和の行列ゲームが互いに帰着できることを論じた論文です。[6章](/solve/06-linear-programming/)で引用しています。
- Brown, G. W. (1951). Iterative solution of games by fictitious play. In T. C. Koopmans (Ed.), *Activity Analysis of Production and Allocation* (Cowles Commission Monograph No. 13), pp. 374-376. New York: Wiley. <https://cowles.yale.edu/research/cfm-13-activity-analysis-production-and-allocation>
  各プレイヤーが相手のこれまでの行動の経験分布に最良応答する手続きを繰り返す仮想プレイで、行列ゲームの解を求める方法を提案した論文です。[7章](/solve/07-learning/)で引用しています。
- Daskalakis, C., & Pan, Q. (2014). A counter-example to Karlin's strong conjecture for fictitious play. In *2014 IEEE 55th Annual Symposium on Foundations of Computer Science (FOCS 2014)*, pp. 11-20. <https://doi.org/10.1109/FOCS.2014.10> (arXiv:1412.4840)
  2人零和ゲームの仮想プレイは反復回数 t に対して 1/√t に比例する速さで収束するという Karlin の予想に対して、行プレイヤーの利得行列が単位行列のとき、同点のときにどの行動を選ぶかによっては収束がそれより遅くなりうることを示し、予想を否定した論文です。[7章](/solve/07-learning/)で引用しています。
- Robinson, J. (1951). An iterative method of solving a game. *Annals of Mathematics*, 54(2), 296-301. <https://doi.org/10.2307/1969530>
  Brown の仮想プレイが、2人零和ゲームでゲームの値に収束することを証明した論文です。[7章](/solve/07-learning/)、[18章](/learning/18-self-play/)、[26章](/advanced/26-general-sum/)で引用しています。
- McMahan, H. B., Gordon, G. J., & Blum, A. (2003). Planning in the presence of cost functions controlled by an adversary. In *Proceedings of the 20th International Conference on Machine Learning (ICML 2003)*, pp. 536-543. AAAI Press. <https://cdn.aaai.org/ICML/2003/ICML03-071.pdf>
  敵対者がコストを選ぶ計画問題を行と列が非常に多い行列ゲームとして書き、最良応答の手続きで戦略の集合を少しずつ広げる解法(後に double oracle 法と呼ばれる方法)を示した論文です。[16章](/imperfect/16-scaling/)で引用しています。
- Chen, X., Deng, X., & Teng, S.-H. (2009). Settling the complexity of computing two-player Nash equilibria. *Journal of the ACM*, 56(3), Article 14, 1-57. <https://doi.org/10.1145/1516512.1516516> (arXiv:0704.1678)
  2人の双行列ゲームのナッシュ均衡を求める問題も PPAD 完全であることを証明した論文です。[26章](/advanced/26-general-sum/)で引用しています。
- Daskalakis, C., Goldberg, P. W., & Papadimitriou, C. H. (2009). The complexity of computing a Nash equilibrium. *SIAM Journal on Computing*, 39(1), 195-259. <https://doi.org/10.1137/070699652>
  3人のゲームのナッシュ均衡を求める問題が PPAD 完全であることを、ブラウワーの不動点の問題からの帰着で示した論文です。[26章](/advanced/26-general-sum/)で引用しています。
- Shapley, L. S. (1964). Some topics in two-person games. In M. Dresher, L. S. Shapley, & A. W. Tucker (Eds.), *Advances in Game Theory* (Annals of Mathematics Studies 52), pp. 1-28. Princeton University Press. <https://doi.org/10.1515/9781400882014-002>
  2人ゲームの複数の話題を扱う論文で、各プレイヤーが3つの純粋戦略を持つ零和でないゲームで、仮想プレイが収束せずに回り続ける例を示したことで知られています。[26章](/advanced/26-general-sum/)で引用しています。

## 進化ゲーム理論・メタの分析

集団の中の戦略の割合と、その動きや評価を扱う文献です。

- Maynard Smith, J., & Price, G. R. (1973). The logic of animal conflict. *Nature*, 246(5427), 15-18. <https://doi.org/10.1038/246015a0>
  動物の闘争をゲーム理論とコンピュータシミュレーションで分析し、進化的に安定な戦略の考え方を示した論文です。[12章](/battle/12-meta/)で引用しています。
- Taylor, P. D., & Jonker, L. B. (1978). Evolutionarily stable strategies and game dynamics. *Mathematical Biosciences*, 40(1-2), 145-156. <https://doi.org/10.1016/0025-5564(78)90077-9>
  成功した戦略ほど増える戦略の分布の動き(後にレプリケーター動学と呼ばれる動き)を定式化し、その安定性と進化的に安定な戦略の関係を調べた論文です。[12章](/battle/12-meta/)で引用しています。
- Balduzzi, D., Garnelo, M., Bachrach, Y., et al. (2019). Open-ended learning in symmetric zero-sum games. In *Proceedings of the 36th International Conference on Machine Learning (ICML 2019)*, PMLR 97, pp. 434-443. <https://proceedings.mlr.press/v97/balduzzi19a.html>
  じゃんけんのような非推移的なゲームでは自己対戦の目的が定まらないことを指摘し、エージェントの集団を幾何的に扱う枠組みと、集団の多様性を広げる学習の方法を提案した論文です。[18章](/learning/18-self-play/)で引用しています。
- Elo, A. E. (1978). *The Rating of Chessplayers, Past and Present*. New York: Arco Publishing. ISBN 978-0-668-04721-0.
  チェス選手の強さを対局結果から統計的に推定するレーティング方式(イロレーティング)を体系的に解説した書籍です。[18章](/learning/18-self-play/)で引用しています。
- Balduzzi, D., Tuyls, K., Perolat, J., & Graepel, T. (2018). Re-evaluating evaluation. *Advances in Neural Information Processing Systems 31 (NeurIPS 2018)*. <https://papers.nips.cc/paper_files/paper/2018/hash/cdf1035c34ec380218a8cc9a43d438f9-Abstract.html> (arXiv:1806.02643)
  エージェントどうしやエージェントと課題の評価をゲームとして扱い、冗長な課題やエージェントを加えても結果が変わらない評価の方法(Nash averaging)を提案した論文です。[24章](/advanced/24-team-building/)で引用しています。
- Czarnecki, W. M., Gidel, G., Tracey, B., et al. (2020). Real world games look like spinning tops. *Advances in Neural Information Processing Systems 33 (NeurIPS 2020)*, 17443-17454. <https://papers.nips.cc/paper_files/paper/2020/hash/ca172e964907a97d5ebd876bfdd4adbd-Abstract.html> (arXiv:2004.09468)
  実際のゲームの戦略の空間が、推移的な強さの中ほどで巡回が多い形をしているという仮説を立て、その形が広いクラスのゲームで現れることを証明した論文です。[24章](/advanced/24-team-building/)で引用しています。
- Wellman, M. P. (2006). Methods for empirical game-theoretic analysis. In *Proceedings of the 21st National Conference on Artificial Intelligence (AAAI-06)*, pp. 1552-1555. AAAI Press. <https://cdn.aaai.org/AAAI/2006/AAAI06-248.pdf>
  シミュレーションで得た利得からゲームを作って分析する経験的ゲーム理論分析の方法をまとめた論文です。[24章](/advanced/24-team-building/)で引用しています。

## オンライン学習・後悔最小化

後悔を小さくする学習と、学習の動きが均衡に近づくかどうかを扱う文献です。

- Freund, Y., & Schapire, R. E. (1997). A decision-theoretic generalization of on-line learning and an application to boosting. *Journal of Computer and System Sciences*, 55(1), 119-139. <https://doi.org/10.1006/jcss.1997.1504>
  重み付き多数決を一般の損失に拡張した Hedge を提案し、その応用としてブースティングの方法 AdaBoost を導いた論文です。[7章](/solve/07-learning/)で引用しています。
- Freund, Y., & Schapire, R. E. (1999). Adaptive game playing using multiplicative weights. *Games and Economic Behavior*, 29(1-2), 79-103. <https://doi.org/10.1006/game.1999.0738>
  乗算型の重みの更新でゲームを繰り返すアルゴリズムの性質を示し、ミニマックス定理の新しい証明と、ゲームを近似的に解く方法を与えた論文です。[7章](/solve/07-learning/)で引用しています。
- Littlestone, N., & Warmuth, M. K. (1994). The weighted majority algorithm. *Information and Computation*, 108(2), 212-261. <https://doi.org/10.1006/inco.1994.1009>
  誤った予測者の重みを乗算で減らす重み付き多数決を提案し、誤りの回数が最良の予測者の誤りの回数に対数の項を加えた程度に抑えられることを示した論文です。[7章](/solve/07-learning/)で引用しています。
- Hart, S., & Mas-Colell, A. (2000). A simple adaptive procedure leading to correlated equilibrium. *Econometrica*, 68(5), 1127-1150. <https://doi.org/10.1111/1468-0262.00153>
  使わなかった行動への後悔に比例した確率で行動を変える後悔マッチングを提案し、行動の経験分布が相関均衡の集合に確率1で収束することを示した論文です。[15章](/imperfect/15-cfr/)、[26章](/advanced/26-general-sum/)で引用しています。
- Daskalakis, C., Ilyas, A., Syrgkanis, V., & Zeng, H. (2018). Training GANs with optimism. *International Conference on Learning Representations (ICLR 2018)*. <https://openreview.net/forum?id=SJJySbbAZ> (arXiv:1711.00141)
  GAN の学習で生じる周回に対して楽観的ミラー降下法を提案し、双線形の零和ゲームでは勾配降下が周回するのに対して、その最終反復が均衡に収束することを示した論文です。[19章](/learning/19-gradient/)で引用しています。
- Mertikopoulos, P., Papadimitriou, C., & Piliouras, G. (2018). Cycles in adversarial regularized learning. In *Proceedings of the 29th Annual ACM-SIAM Symposium on Discrete Algorithms (SODA 2018)*, pp. 2703-2717. <https://doi.org/10.1137/1.9781611975031.172>
  零和ゲームで正則化した学習(FTRL)どうしを対戦させると、軌道が初期点の近くに何度も戻り、均衡に収束しないことを示した論文です。[19章](/learning/19-gradient/)で引用しています。
- Sokota, S., D'Orazio, R., Kolter, J. Z., et al. (2023). A unified approach to reinforcement learning, quantal response equilibria, and two-player zero-sum games. *International Conference on Learning Representations (ICLR 2023)*. <https://openreview.net/forum?id=DpE5UYUQzZH> (arXiv:2206.05825)
  ミラー降下法を拡張した magnetic mirror descent を提案し、展開形ゲームの量的応答均衡に一次の情報だけで線形に収束する方法であり、2人零和ゲームの強化学習の方法としても使えることを示した論文です。[19章](/learning/19-gradient/)で引用しています。

## 不完全情報ゲームとポーカー AI

CFR とその発展、相手を読む方法、ポーカーでの成果を扱う文献です。

- Brown, N., Bakhtin, A., Lerer, A., & Gong, Q. (2020). Combining deep reinforcement learning and search for imperfect-information games. *Advances in Neural Information Processing Systems 33 (NeurIPS 2020)*, 17057-17069. <https://papers.nips.cc/paper_files/paper/2020/hash/c61f571dbd2fb949d3fe5ae1608dd48b-Abstract.html> (arXiv:2007.13544)
  自己対戦の強化学習と探索を組み合わせる AlphaZero 型の方法を不完全情報ゲームに拡張した ReBeL を提案し、2人零和ゲームでナッシュ均衡に収束することを示した論文です。[15章](/imperfect/15-cfr/)、[20章](/learning/20-search/)で引用しています。
- Brown, N., & Sandholm, T. (2018). Superhuman AI for heads-up no-limit poker: Libratus beats top professionals. *Science*, 359(6374), 418-424. <https://doi.org/10.1126/science.aao1733>
  事前に計算した大域的な戦略、対局中の部分ゲームの解き直し、相手のプレイから大域的な戦略を補強する自己改善の3つを組み合わせた Libratus が、約12万ハンドで4人のトッププロに大差で勝ったことを報告した論文です。[15章](/imperfect/15-cfr/)で引用しています。
- Brown, N., & Sandholm, T. (2019). Superhuman AI for multiplayer poker. *Science*, 365(6456), 885-890. <https://doi.org/10.1126/science.aay2400>
  自分の複製との自己対戦で学んだ Pluribus が、6人制のノーリミット・テキサスホールデムでトッププロを上回る成績を挙げたことを報告した論文です。[15章](/imperfect/15-cfr/)、[18章](/learning/18-self-play/)で引用しています。
- Bowling, M., Burch, N., Johanson, M., & Tammelin, O. (2015). Heads-up limit hold'em poker is solved. *Science*, 347(6218), 145-149. <https://doi.org/10.1126/science.1259433>
  CFR+ を使って2人制のリミット・テキサスホールデムを本質的に解いた、つまり人間が一生かけてプレイしても完全な解との差を統計的に区別できない戦略を得たと報告した論文です。[15章](/imperfect/15-cfr/)で引用しています。
- Brown, N., Lerer, A., Gross, S., & Sandholm, T. (2019). Deep counterfactual regret minimization. In *Proceedings of the 36th International Conference on Machine Learning (ICML 2019)*, PMLR 97, pp. 793-802. <https://proceedings.mlr.press/v97/brown19b.html> (arXiv:1811.00164)
  ゲームを抽象化して表の CFR で解く代わりに、深層ニューラルネットワークでゲーム全体での CFR の振る舞いを近似する Deep CFR を提案し、表を使わない CFR として初めて大規模なポーカーで成功した論文です。[15章](/imperfect/15-cfr/)で引用しています。
- Lanctot, M., Waugh, K., Zinkevich, M., & Bowling, M. (2009). Monte Carlo sampling for regret minimization in extensive games. *Advances in Neural Information Processing Systems 22 (NIPS 2009)*. <https://papers.nips.cc/paper_files/paper/2009/hash/00411460f7c92d2124a67ea0f4cb5f85-Abstract.html>
  CFR をサンプリングで近似する枠組み(モンテカルロ CFR)を提案し、outcome sampling と external sampling の2つの方式がどちらも高い確率で後悔の上界を持つことを示した論文です。[15章](/imperfect/15-cfr/)で引用しています。
- Moravčík, M., Schmid, M., Burch, N., et al. (2017). DeepStack: Expert-level artificial intelligence in heads-up no-limit poker. *Science*, 356(6337), 508-513. <https://doi.org/10.1126/science.aam6960>
  深層ニューラルネットワークによる価値の推定と、プレイ中に部分ゲームを解き直す方法を組み合わせた DeepStack が、2人制のノーリミット・テキサスホールデムでプロの選手に勝ったことを報告した論文です。[15章](/imperfect/15-cfr/)、[20章](/learning/20-search/)で引用しています。
- Tammelin, O. (2014). Solving large imperfect information games using CFR+. arXiv:1407.5042. <https://arxiv.org/abs/1407.5042>
  CFR+ を提案し、既存の CFR の方法より少ない計算時間とメモリで解ける場合があることを示した論文です。[15章](/imperfect/15-cfr/)で引用しています。
- Zinkevich, M., Johanson, M., Bowling, M., & Piccione, C. (2007). Regret minimization in games with incomplete information. *Advances in Neural Information Processing Systems 20 (NIPS 2007)*. <https://papers.nips.cc/paper_files/paper/2007/hash/08d98638c6fcd194a4b1e6992063e944-Abstract.html>
  展開形ゲームに反実仮想後悔を導入し、これを最小化すると全体の後悔も小さくなり、自己対戦でナッシュ均衡を計算できること(CFR)を示した論文です。[15章](/imperfect/15-cfr/)で引用しています。
- Schmid, M., Moravčík, M., Burch, N., et al. (2023). Student of Games: A unified learning algorithm for both perfect and imperfect information games. *Science Advances*, 9(46), eadg3256. <https://doi.org/10.1126/sciadv.adg3256>
  探索、自己対戦の学習、ゲーム理論の推論を統合した Student of Games を提案し、チェスや囲碁などの完全情報ゲームとポーカーなどの不完全情報ゲームの両方で高い性能を示した論文です。[20章](/learning/20-search/)で引用しています。
- Ganzfried, S., & Sandholm, T. (2015). Safe opponent exploitation. *ACM Transactions on Economics and Computation*, 3(2), 1-28. <https://doi.org/10.1145/2716322>
  繰り返しの2人零和ゲームで、ゲームの値を期待値で保証したまま段階ゲームの均衡から外れて相手から利得を得られることを示し、その条件と方法を与えた論文です。[22章](/learning/22-exploitation/)で引用しています。
- Johanson, M., Zinkevich, M., & Bowling, M. (2007). Computing robust counter-strategies. *Advances in Neural Information Processing Systems 20 (NIPS 2007)*. <https://papers.nips.cc/paper_files/paper/2007/hash/6e7b33fdea3adc80ebd648fffb665bb8-Abstract.html>
  変形したゲームを解くことで、相手の想定される傾向から利得を得つつ、傾向が外れたときの最悪の結果も抑える対抗戦略(制限ナッシュ応答)を計算する方法を提案した論文です。[22章](/learning/22-exploitation/)で引用しています。

## 強化学習・自己対戦・探索

報酬から方策を学ぶ方法、自己対戦、探索と学習の組み合わせを扱う文献です。

- Lanctot, M., Zambaldi, V., Gruslys, A., et al. (2017). A unified game-theoretic approach to multiagent reinforcement learning. *Advances in Neural Information Processing Systems 30 (NIPS 2017)*. <https://papers.nips.cc/paper_files/paper/2017/hash/3323fe11e9595c09af38fe67567a9394-Abstract.html> (arXiv:1711.00832)
  独立に強化学習した方策が訓練の相手に過剰に適合することを示し、方策の集団と経験的なゲームのメタ戦略を交互に更新して double oracle 法などを一般化する PSRO を提案した論文です。[8章](/solve/08-exploitability/)、[16章](/imperfect/16-scaling/)、[17章](/learning/17-reinforcement-learning/)、[18章](/learning/18-self-play/)、[24章](/advanced/24-team-building/)で引用しています。
- Bellman, R. (1957). *Dynamic Programming*. Princeton University Press. 2010年の再刊版: <https://doi.org/10.1515/9781400835386>
  多段階の意思決定の数学理論を導入し、動的計画法という名前とその基本原理(最適性の原理)を示した書籍です。[10章](/battle/10-turns/)、[17章](/learning/17-reinforcement-learning/)で引用しています。
- Heinrich, J., & Silver, D. (2016). Deep reinforcement learning from self-play in imperfect-information games. arXiv:1603.01121. <https://arxiv.org/abs/1603.01121>
  仮想自己対戦と深層強化学習を組み合わせた NFSP を提案し、事前のドメイン知識なしに大規模な不完全情報ゲームの近似的なナッシュ均衡を学習した論文です。[15章](/imperfect/15-cfr/)、[18章](/learning/18-self-play/)で引用しています。
- Littman, M. L. (1994). Markov games as a framework for multi-agent reinforcement learning. In *Machine Learning Proceedings 1994 (Proceedings of the 11th International Conference on Machine Learning)*, pp. 157-163. Morgan Kaufmann. <https://doi.org/10.1016/B978-1-55860-335-6.50027-1>
  マルコフゲームを多エージェント強化学習の枠組みとして提案し、Q 学習の max をミニマックスに置き換えたミニマックス Q 学習を示した論文です。[17章](/learning/17-reinforcement-learning/)で引用しています。
- Mnih, V., Kavukcuoglu, K., Silver, D., et al. (2015). Human-level control through deep reinforcement learning. *Nature*, 518(7540), 529-533. <https://doi.org/10.1038/nature14236>
  画面の画素を入力とする深層 Q ネットワーク(DQN)が、同じアルゴリズムと設定で多数の Atari 2600 のゲームを学び、人間のプロのテスターに並ぶ成績を挙げたことを示した論文です。[17章](/learning/17-reinforcement-learning/)で引用しています。
- Sutton, R. S., & Barto, A. G. (2018). *Reinforcement Learning: An Introduction* (2nd ed.). MIT Press. ISBN 978-0-262-03924-6. <http://incompleteideas.net/book/the-book-2nd.html>
  強化学習の標準的な教科書の第2版で、初版を拡充し、関数近似や方策勾配法も扱っています。[17章](/learning/17-reinforcement-learning/)、[20章](/learning/20-search/)で引用しています。
- Watkins, C. J. C. H., & Dayan, P. (1992). Q-learning. *Machine Learning*, 8(3-4), 279-292. <https://doi.org/10.1007/BF00992698>
  すべての状態ですべての行動が繰り返し試され、行動価値が表で表されていれば、Q 学習が確率1で最適な行動価値に収束することを証明した論文です。[17章](/learning/17-reinforcement-learning/)で引用しています。
- Watkins, C. J. C. H. (1989). *Learning from Delayed Rewards*. PhD thesis, King's College, University of Cambridge. <https://www.cs.rhul.ac.uk/~chrisw/thesis.html>
  強化学習をマルコフ決定過程の制御を学ぶ問題として扱い、Q 学習を含むアルゴリズムを示した博士論文です。[17章](/learning/17-reinforcement-learning/)で引用しています。
- Heinrich, J., Lanctot, M., & Silver, D. (2015). Fictitious self-play in extensive-form games. In *Proceedings of the 32nd International Conference on Machine Learning (ICML 2015)*, PMLR 37, pp. 805-813. <https://proceedings.mlr.press/v37/heinrich15.html>
  仮想プレイを展開形ゲームの行動戦略で実装する2つの変種(全幅の XFP と、機械学習で近似するサンプル版の FSP)を提案した論文です。[18章](/learning/18-self-play/)で引用しています。
- Silver, D., Schrittwieser, J., Simonyan, K., et al. (2017). Mastering the game of Go without human knowledge. *Nature*, 550(7676), 354-359. <https://doi.org/10.1038/nature24270>
  人間の棋譜やルール以外の知識を使わず、自己対戦の強化学習だけで学んだ AlphaGo Zero が、従来の AlphaGo に100戦全勝したことを報告した論文です。[18章](/learning/18-self-play/)、[20章](/learning/20-search/)、[21章](/learning/21-transformer/)で引用しています。
- Silver, D., Hubert, T., Schrittwieser, J., et al. (2018). A general reinforcement learning algorithm that masters chess, shogi, and Go through self-play. *Science*, 362(6419), 1140-1144. <https://doi.org/10.1126/science.aar6404>
  1つのアルゴリズム AlphaZero が自己対戦だけでチェス・将棋・囲碁を学び、それぞれで当時最強のプログラムに勝ったことを示した論文です。[18章](/learning/18-self-play/)、[20章](/learning/20-search/)で引用しています。
- Vinyals, O., Babuschkin, I., Czarnecki, W. M., et al. (2019). Grandmaster level in StarCraft II using multi-agent reinforcement learning. *Nature*, 575(7782), 350-354. <https://doi.org/10.1038/s41586-019-1724-z>
  リーグ形式の多エージェント強化学習で学んだ AlphaStar が、StarCraft II で人間のプレイヤーの上位0.2%にあたるグランドマスターの水準に達したことを報告した論文です。[18章](/learning/18-self-play/)、[24章](/advanced/24-team-building/)で引用しています。
- Perolat, J., De Vylder, B., Hennes, D., et al. (2022). Mastering the game of Stratego with model-free multiagent reinforcement learning. *Science*, 378(6623), 990-996. <https://doi.org/10.1126/science.add4679>
  ゲーム理論にもとづくモデルフリーの深層強化学習(R-NaD)を使った DeepNash が、不完全情報のボードゲームであるストラテゴで人間のエキスパートの水準に達したことを示した論文です。[19章](/learning/19-gradient/)で引用しています。
- Williams, R. J. (1992). Simple statistical gradient-following algorithms for connectionist reinforcement learning. *Machine Learning*, 8(3-4), 229-256. <https://doi.org/10.1007/BF00992696>
  勾配を明示的に計算せずに、期待報酬の勾配の方向に重みを更新する強化学習のアルゴリズム群(REINFORCE)を示した論文です。[19章](/learning/19-gradient/)で引用しています。
- Auer, P., Cesa-Bianchi, N., & Fischer, P. (2002). Finite-time analysis of the multiarmed bandit problem. *Machine Learning*, 47(2-3), 235-256. <https://doi.org/10.1023/A:1013689704352>
  報酬の範囲が有界な多腕バンディットで、UCB1 などの単純な方策が、漸近的にだけでなくすべての時刻で一様に、対数の大きさの後悔を達成することを示した論文です。[20章](/learning/20-search/)で引用しています。
- Kocsis, L., & Szepesvári, C. (2006). Bandit based Monte-Carlo planning. In *Machine Learning: ECML 2006* (Lecture Notes in Computer Science, Vol. 4212), pp. 282-293. Springer. <https://doi.org/10.1007/11871842_29>
  多腕バンディットの UCB をモンテカルロ木探索の行動の選択に適用した UCT を提案し、その一致性を示した論文です。[20章](/learning/20-search/)で引用しています。
- Silver, D., Huang, A., Maddison, C. J., et al. (2016). Mastering the game of Go with deep neural networks and tree search. *Nature*, 529(7587), 484-489. <https://doi.org/10.1038/nature16961>
  方策ネットワークと価値ネットワークをモンテカルロ木探索と組み合わせた AlphaGo が、欧州王者のプロ棋士に互先で5戦全勝したことを報告した論文です。[20章](/learning/20-search/)、[21章](/learning/21-transformer/)で引用しています。

## 機械学習・Transformer・模倣学習

人の行動の記録から学ぶ方法と、系列のモデルを扱う文献です。

- Ouyang, L., Wu, J., Jiang, X., et al. (2022). Training language models to follow instructions with human feedback. *Advances in Neural Information Processing Systems 35 (NeurIPS 2022)*, 27730-27744. <https://papers.nips.cc/paper_files/paper/2022/hash/b1efde53be364a73914f58805a001731-Abstract-Conference.html> (arXiv:2203.02155)
  人間の実演による教師あり学習と、人間の選好から学習した報酬モデルを使う強化学習(RLHF)で、言語モデルを利用者の意図に沿うように調整した論文です。[21章](/learning/21-transformer/)で引用しています。
- Pomerleau, D. A. (1988). ALVINN: An autonomous land vehicle in a neural network. *Advances in Neural Information Processing Systems 1 (NIPS 1988)*. <https://papers.nips.cc/paper_files/paper/1988/hash/812b4ba287f5ee0bc9d43bbf5bbe87fb-Abstract.html>
  カメラとレーザー距離計の画像から進行方向を出力するニューラルネットワーク ALVINN を、シミュレーションの画像で訓練して実際の道路の追従に成功させた論文です。[21章](/learning/21-transformer/)で引用しています。
- Pomerleau, D. A. (1991). Efficient training of artificial neural networks for autonomous navigation. *Neural Computation*, 3(1), 88-97. <https://doi.org/10.1162/neco.1991.3.1.88>
  人間の運転操作を観察するだけで、ニューラルネットワーク ALVINN が実験車の自律走行を5分足らずで学べるようにする訓練の方法(行動クローニング)を述べた論文です。[21章](/learning/21-transformer/)で引用しています。
- Ross, S., Gordon, G. J., & Bagnell, J. A. (2011). A reduction of imitation learning and structured prediction to no-regret online learning. In *Proceedings of the 14th International Conference on Artificial Intelligence and Statistics (AISTATS 2011)*, PMLR 15, pp. 627-635. <https://proceedings.mlr.press/v15/ross11a.html>
  学習した方策で訪れた状態に専門家の行動を集めて訓練データに加える DAgger を提案し、後悔なし学習への帰着で性能を保証した論文です。[21章](/learning/21-transformer/)で引用しています。
- Vaswani, A., Shazeer, N., Parmar, N., et al. (2017). Attention is all you need. *Advances in Neural Information Processing Systems 30 (NIPS 2017)*. <https://papers.nips.cc/paper_files/paper/2017/hash/3f5ee243547dee91fbd053c1c4a845aa-Abstract.html> (arXiv:1706.03762)
  再帰や畳み込みを使わず注意機構だけで構成した系列変換のモデル Transformer を提案し、機械翻訳で当時の最高の性能を達成した論文です。[21章](/learning/21-transformer/)で引用しています。

## 統計

確率分布の違いの測り方、サンプリングの誤差、推定のばらつきを扱う文献です。

- Kullback, S., & Leibler, R. A. (1951). On information and sufficiency. *The Annals of Mathematical Statistics*, 22(1), 79-86. <https://doi.org/10.1214/aoms/1177729694>
  2つの確率分布を識別するための平均の情報量(カルバック・ライブラー情報量)を定義した論文です。[12章](/battle/12-meta/)で引用しています。
- Hoeffding, W. (1963). Probability inequalities for sums of bounded random variables. *Journal of the American Statistical Association*, 58(301), 13-30. <https://doi.org/10.1080/01621459.1963.10500830>
  有界な独立な確率変数の和が平均から離れる確率の上界(ヘフディングの不等式)を導いた論文です。[16章](/imperfect/16-scaling/)で引用しています。
- Efron, B. (1979). Bootstrap methods: Another look at the jackknife. *The Annals of Statistics*, 7(1), 1-26. <https://doi.org/10.1214/aos/1176344552>
  観測データから再標本化を繰り返して、未知の分布のもとでの統計量の標本分布を推定する方法(ブートストラップ)を導入し、ジャックナイフとの関係を論じた論文です。[24章](/advanced/24-team-building/)で引用しています。

## さらに学ぶには

本書の次に読む教科書を、日本語の入門書から順に挙げます。最初の2冊は日本語の入門書、3冊目は日本語の体系的な教科書で、4冊目以降は英語の教科書です。

- 鎌田雄一郎 (2019). 『ゲーム理論入門の入門』. 岩波新書(新赤版1775), 岩波書店. ISBN 978-4-00-431775-3. <https://www.iwanami.co.jp/book/b450147.html>
  ナッシュ均衡、均衡が複数ある問題と存在しない問題、後ろ向き帰納法、不完全情報ゲームを、数式をほとんど使わずに説明した新書です。本書の基礎編の考え方を、数式を使わずにポケモン以外の例で確かめたいときに向いています。
- 渡辺隆裕 (2004). 『図解雑学 ゲーム理論』. ナツメ社. ISBN 978-4-8163-3745-1. <https://ci.nii.ac.jp/ncid/BA68386683>
  ゲーム理論の基本を図を中心に紹介する入門書です。ゲーム理論の基本を、図で確かめながら復習したいときに向いています。
- 岡田章 (2021). 『ゲーム理論 第3版』. 有斐閣. ISBN 978-4-641-16577-9. <https://www.yuhikaku.co.jp/books/detail/9784641165779>
  戦略形・展開形・情報不完備・繰り返しゲームから、協力ゲームと進化ゲームまでを、定義・定理・証明の形で扱う教科書です。本書で証明を省いた定理を証明まで追いたいときや、本書が扱わなかった協力ゲームに進むときに向いています。
- Ferguson, T. S. (2020). *A Course in Game Theory*. World Scientific. <https://doi.org/10.1142/10634>
  不偏な組合せゲーム、2人零和ゲーム、2人一般和ゲーム、協力ゲームを扱う、UCLA の講義テキストを書籍にしたものです。本書の Part I と Part II で扱った2人零和ゲームと、[26章](/advanced/26-general-sum/)の一般和ゲームを、数学の教科書の形で学び直したいときに向いています。
- Osborne, M. J., & Rubinstein, A. (1994). *A Course in Game Theory*. MIT Press. ISBN 978-0-262-65040-3. 著者による全文公開: <https://www.economics.utoronto.ca/osborne/cgt/>
  戦略形ゲーム、展開形ゲーム(完全情報・不完全情報)、提携形ゲームを厳密に扱う大学院の水準の教科書です。本書の[13章](/imperfect/13-hidden-types/)と[14章](/imperfect/14-extensive-form/)で扱った不完備情報と展開形ゲームを、定義と証明の水準で学びたいときに向いています。
- Shoham, Y., & Leyton-Brown, K. (2009). *Multiagent Systems: Algorithmic, Game-Theoretic, and Logical Foundations*. Cambridge University Press. <https://doi.org/10.1017/CBO9780511811654>
  マルチエージェントシステムを、アルゴリズム・ゲーム理論・論理の3つの面から扱う教科書です。均衡の計算と学習を、計算機科学の側から続けて学びたいときに向いています。
- Nisan, N., Roughgarden, T., Tardos, É., & Vazirani, V. V. (Eds.) (2007). *Algorithmic Game Theory*. Cambridge University Press. <https://doi.org/10.1017/CBO9780511800481>
  均衡計算の複雑さ、メカニズムデザイン、均衡の効率性を扱う編著です(4名は編者)。[26章](/advanced/26-general-sum/)で触れた PPAD などの、均衡を求める計算の難しさを詳しく知りたいときに向いています。
- Cesa-Bianchi, N., & Lugosi, G. (2006). *Prediction, Learning, and Games*. Cambridge University Press. <https://doi.org/10.1017/CBO9780511546921>
  エキスパートの助言による予測、後悔最小化、繰り返しゲームでの学習と均衡への収束を統一的に扱うオンライン学習のモノグラフです。[7章](/solve/07-learning/)と[15章](/imperfect/15-cfr/)の後悔なし学習の性質を、証明まで詳しく追いたいときに向いています。
- Sutton, R. S., & Barto, A. G. (2018). *Reinforcement Learning: An Introduction* (2nd ed.). MIT Press. ISBN 978-0-262-03924-6. <http://incompleteideas.net/book/the-book-2nd.html>
  上の「強化学習・自己対戦・探索」にも挙げた強化学習の標準的な教科書です。[17章](/learning/17-reinforcement-learning/)から[20章](/learning/20-search/)で扱った強化学習、関数近似、方策勾配法を、単一エージェントの問題として基礎から学びたいときに向いています。
