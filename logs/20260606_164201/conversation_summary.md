# Conversation Summary - 20260606_164201

## 本次核心需求

用户要求调整主对比实验算法数量和类型：

- 总数控制在 7-9 种。
- 必须包含经典算法、近年基线算法、其他算法的改进算法、AE 及其一个改进算法。
- 同步修改实验计划并更新 `AGENTS.md`。

## 已完成工作

- 将主对比算法集合收敛为 9 种：
  - 经典算法：GA、PSO、GWO、WOA
  - 近年基线算法：CPO、DBO
  - 其他算法改进算法：IACO_2OPT
  - AE 系列：AE、IACAE
- 更新 `AGENTS.md` 中的实验设计原则。
- 更新 `IACAE_MultiUAV/PAPER_EXPERIMENT_PLAN.md` 中的主对比算法计划。
- 更新 `run_all_experiments.m` 与 `smoke_test.m` 的默认算法列表。
- 在 `genericOptimizer.m` 中增加 `IACO_2OPT` 入口和轻量 2-opt 路径顺序改进。

## 下一步计划

- 运行 MATLAB 静态检查和 `smoke_test`。
- 若通过，提交本阶段改动并推送到 GitHub。

