clear; clc; close all;
addpath(genpath(fullfile(pwd, 'src')));

rng(7);
scenario = createScenario('medium');
opts = defaultOptions();
opts.maxIter = 80;
opts.popSize = 40;
opts.verbose = true;

fprintf('Running IACAE demo on %s scenario...\n', scenario.name);
[best, history] = iacaeOptimize(scenario, opts);
metrics = evaluateSolution(best.x, scenario);

disp(metrics.summary);
figure('Color', 'w', 'Name', 'IACAE Multi-UAV Demo');
plotSolution(best.x, scenario);

figure('Color', 'w', 'Name', 'Convergence');
plot(history.bestCost, 'LineWidth', 1.6);
grid on;
xlabel('Iteration');
ylabel('Best composite cost');
title('IACAE convergence');

