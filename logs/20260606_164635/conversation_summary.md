# Conversation Summary - 20260606_164635

## 本次核心需求

用户希望主对比实验中经典算法减少为 3 个，并增加 1 个“其他算法的改进算法”，使算法类别更平衡。

## 已完成工作

- 将主对比算法集合保持为 9 种，但调整类别比例：
  - 经典算法：GA、PSO、GWO
  - 近年基线算法：CPO、DBO
  - 其他算法改进算法：IACO_2OPT、IGWO_OBL
  - AE 系列：AE、IACAE
- 从默认主对比中移除 WOA。
- 新增 `IGWO_OBL` 作为改进 GWO 基线，包含反向学习和精英扰动。
- 更新 `AGENTS.md`、`PAPER_EXPERIMENT_PLAN.md`、`run_all_experiments.m`、`smoke_test.m` 和相关 optimizer 入口。

## 下一步计划

- 运行 MATLAB 静态检查和 `smoke_test`。
- 通过后提交并推送 GitHub。

