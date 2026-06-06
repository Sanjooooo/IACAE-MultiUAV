# IACAE Multi-UAV Research Framework

This folder implements a MATLAB simulation framework for the proposed second-paper direction:

**Interaction-Aware Cooperative Alpha Evolution for Joint Task Allocation and Path Planning of Multiple UAVs**

The implementation is intentionally self-contained and does not modify the submitted `FAEAE` paper files.

## Main Idea

The multi-UAV problem is encoded as random keys:

- `x(1:nTasks)` controls task assignment to UAVs.
- `x(nTasks+1:2*nTasks)` controls task visiting order within each UAV.

The proposed IACAE does not run a heavy single-UAV planner for every UAV. Instead, it uses:

- interaction-aware variable grouping,
- UCB-based subproblem scheduling,
- assignment/order/conflict-specific alpha updates,
- lightweight segment-level obstacle and collision evaluation.

This directly targets the complexity concern when moving from single-UAV FAEAE to multi-UAV coordination.

## Quick Start

Run a smoke demo:

```matlab
cd IACAE_MultiUAV
run_demo
```

Run the complete experiment suite:

```matlab
cd IACAE_MultiUAV
run_all_experiments
```

Results are written to `results/`.

## Implemented Experiments

- Main comparison: GA, PSO, DE, GWO, WOA, AE, static CCEA-AE, and IACAE.
- Ablation: no decomposition, static schedule, random schedule, no conflict group, full IACAE.
- Parameter analysis: interaction threshold, scheduling period, exchange rate.
- Mathematical validation: separable and nonseparable large-scale benchmark functions.
- Scalability scenarios: different UAV counts, task counts, and obstacle densities.

## Paper Mapping

Suggested paper sections:

- Problem formulation: `src/evaluateSolution.m`, `src/decodeSolution.m`
- Proposed method: `src/iacaeOptimize.m`
- Baselines: `src/runOptimizer.m`
- Experiments: `run_all_experiments.m`
- Visualization: `src/plotSolution.m`

