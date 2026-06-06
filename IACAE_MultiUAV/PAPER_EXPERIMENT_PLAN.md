# Paper Experiment Plan

## Proposed Title

Interaction-Aware Cooperative Alpha Evolution for Joint Task Allocation and Path Planning of Multiple UAVs

## Relationship to the Submitted FAEAE Paper

Reusable ideas from `D:\MATLAB\Project\FAEAE_matlab`:

- AE-style update structure from `optimizer_AE_uav.m`.
- UCB scheduling principle from `selectOperator_UCB.m`.
- UAV experiment organization: main comparison, ablation, parameter sensitivity, statistical tables.
- CEC-style mathematical validation structure from `cec2017_framework`.

Not directly reused:

- Full FAEAE repair/regeneration pipeline, because multi-UAV use would amplify runtime.
- Single-UAV spline encoding, because this paper studies task allocation and route sequencing first.

## Proposed Method

IACAE uses random-key encoding for joint task allocation and route ordering:

- assignment keys decide which UAV serves each task;
- order keys decide the visiting sequence inside each UAV route.

The main architecture innovation is interaction-aware cooperative evolution:

- assignment group controls global load distribution;
- route groups control UAV-local visiting order;
- conflict group is generated from near-crossing route segments;
- UCB scheduling decides which subproblem receives search budget.

This makes the second paper distinct from strategy-stacking metaheuristic papers.

## Main Comparison Algorithms

Use **9 algorithms** in the main comparison. This keeps the experiment comprehensive without diluting the paper focus.

Classical baselines:

- GA
- PSO
- GWO

Recent swarm/metaheuristic baselines:

- CPO-style baseline
- DBO-style baseline

Improved non-AE baseline:

- IACO_2OPT: improved ACO with elite pheromone construction and route-level 2-opt order refinement.
- IGWO_OBL: improved GWO with opposition-based learning and elite perturbation.

AE-family baselines:

- AE
- IACAE

The CPO/DBO/IACO_2OPT/IGWO_OBL baselines are lightweight implementations for fair code-level comparison in this framework. If the paper targets a journal with strict reproduction expectations, replace them with author-provided or exactly reproduced versions before final submission.

## Experiments

Main comparison:

- Scenarios: small, medium, dense, large.
- Metrics: cost, route length, makespan, feasible ratio, collision penalty, runtime.

Ablation:

- NoDecomp
- StaticSchedule
- RandomSchedule
- NoConflict
- Full IACAE

Parameter sensitivity:

- interaction threshold
- schedule period
- exchange rate
- UCB coefficient

Mathematical validation:

- separable Sphere
- separable Rastrigin
- linked Rosenbrock
- grouped elliptic function

These benchmarks test whether cooperative decomposition helps separable and nonseparable large-scale optimization, supporting the architecture-level claim.

## Run Commands

Quick smoke test:

```matlab
cd D:\MATLAB\Project\demo\IACAE_MultiUAV
smoke_test
```

Demo:

```matlab
cd D:\MATLAB\Project\demo\IACAE_MultiUAV
run_demo
```

Full experiments:

```matlab
cd D:\MATLAB\Project\demo\IACAE_MultiUAV
run_all_experiments
```
