---
title: 実装の索引
description: 本文の「実装を読む」の節で読んだ nash-mbt と pkdx のファイルと関数を、読んでいる章へのリンク付きでまとめる。
sidebar:
  label: 実装の索引
---

本文の「実装を読む」の節で読んだファイルと関数の一覧です。
読んだ版は nash-mbt 0.1.1 と pkdx の commit dbded21 です。リポジトリごとに、ファイル名の順に並べています。

## nash-mbt

nash-mbt は、零和2人行列ゲームの均衡を計算する MoonBit のライブラリです。

| ファイル | 関数など | 章 |
| --- | --- | --- |
| `divergence.mbt` | `row_exploitability` / `col_exploitability` / `nashconv` | [8章 搾取可能性と解の検算](/solve/08-exploitability/) |
| `divergence.mbt` | `kl_divergence` | [12章 メタと使用率](/battle/12-meta/) |
| `fictitious.mbt` | `fictitious_play` / `mwu` | [7章 繰り返しで均衡に近づく: 仮想プレイと乗算型重み更新](/solve/07-learning/) |
| `simplex.mbt` | `Tableau::pivot` / `Tableau::choose_entering` / `Tableau::choose_leaving` | [6章 線形計画法で均衡を解く](/solve/06-linear-programming/) |
| `simplex.mbt` | `solve_lp` | [6章 線形計画法で均衡を解く](/solve/06-linear-programming/) |
| `solver.mbt` | `detect_pure_saddle` | [3章 鞍点: 読み合いのいらない対面](/model/03-saddle-point/) |
| `solver.mbt` | `solve_zero_sum` | [6章 線形計画法で均衡を解く](/solve/06-linear-programming/) |

## pkdx

pkdx は、nash-mbt を使ってポケモン対戦の選出の均衡などを計算するツールです。ファイルはすべて `src/payoff/` にあります。

| ファイル | 関数など | 章 |
| --- | --- | --- |
| `cli_meta.mbt` | `compute_meta_divergence` | [12章 メタと使用率](/battle/12-meta/) |
| `double_dp.mbt` | `joints_for` / `product_joints` / `prune_slot_actions` | [23章 ダブルバトル: 行動の組み合わせ](/advanced/23-doubles/) |
| `double_turn.mbt` | `joint_matrix_value` / `eliminate_dominated` | [23章 ダブルバトル: 行動の組み合わせ](/advanced/23-doubles/) |
| `from_character.mbt` | `MatchupVector::cross` / `from_characters` / `Character::convert` / `equal_power_transform` | [18章 自己対戦と非推移性](/learning/18-self-play/) |
| `move_meta.mbt` | `clamp_rank` / `clamp_rank_for` | [27章 モデルの限界と感度](/advanced/27-model-limits/) |
| `nash_repair.mbt` | `repair_simplex` / `RepairLp::solve` | [8章 搾取可能性と解の検算](/solve/08-exploitability/) |
| `nash_solver.mbt` | `guaranteed_interval` / `verify_simplex` / `solve_with_fallback` | [8章 搾取可能性と解の検算](/solve/08-exploitability/) |
| `screened_switching_game.mbt` | `team_payoff_matrix_screened` / `screen_nash_scores` | [16章 大きなゲームを扱う: 枝刈り・サンプリング・double oracle](/imperfect/16-scaling/) |
| `switching_game.mbt` | `SwitchingGameState` / `terminal_value` | [10章 ターンを重ねるゲーム](/battle/10-turns/) |
| `switching_game.mbt` | `apply_damage_variants_fanout` | [11章 運を含むゲーム: 命中・乱数・急所](/battle/11-chance/) |
| `switching_game.mbt` | `terminal_value` | [20章 探索と学習: AlphaZero からの距離](/learning/20-search/) |
| `switching_game.mbt` | `outcomes_from_calc_result` / `crit_mixed_outcomes` | [27章 モデルの限界と感度](/advanced/27-model-limits/) |
| `switching_game.mbt` | `hp_ratio` / `terminal_value` | [27章 モデルの限界と感度](/advanced/27-model-limits/) |
| `switching_game_turn.mbt` | `value` | [10章 ターンを重ねるゲーム](/battle/10-turns/) |
| `switching_game_turn.mbt` | `alive_actions` / `transition_with_cache` | [10章 ターンを重ねるゲーム](/battle/10-turns/) |
| `switching_game_turn.mbt` | `transition_with_cache` | [11章 運を含むゲーム: 命中・乱数・急所](/battle/11-chance/) |
| `team_monte_carlo.mbt` | `team_monte_carlo_value` | [16章 大きなゲームを扱う: 枝刈り・サンプリング・double oracle](/imperfect/16-scaling/) |
| `team_payoff.mbt` | `combinations_with_lead` / `team_payoff_matrix_switching` | [9章 選出のゲーム](/battle/09-selection/) |
