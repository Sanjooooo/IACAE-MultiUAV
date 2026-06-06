clear; clc; close all;
addpath(genpath(fullfile(pwd, 'src')));

if ~exist('results', 'dir')
    mkdir('results');
end

rng(12);
opts = defaultOptions();
opts.maxIter = 120;
opts.popSize = 50;
opts.runs = 10;
opts.verbose = false;

scenarioNames = {'small', 'medium', 'dense', 'large'};
algorithms = {'ACO', 'GA', 'PSO', 'DE', 'GWO', 'WOA', 'CPO', 'DBO', 'AE', 'HCRS_AE', 'CCEA_AE', 'IACAE'};

mainResults = runMainComparison(scenarioNames, algorithms, opts);
save(fullfile('results', 'main_comparison.mat'), 'mainResults');
writetable(struct2table(mainResults), fullfile('results', 'main_comparison.csv'));

ablationResults = runAblationStudy('medium', opts);
save(fullfile('results', 'ablation.mat'), 'ablationResults');
writetable(struct2table(ablationResults), fullfile('results', 'ablation.csv'));

paramResults = runParameterStudy('medium', opts);
save(fullfile('results', 'parameter_study.mat'), 'paramResults');
writetable(struct2table(paramResults), fullfile('results', 'parameter_study.csv'));

mathResults = runMathBenchmarks(opts);
save(fullfile('results', 'math_benchmarks.mat'), 'mathResults');
writetable(struct2table(mathResults), fullfile('results', 'math_benchmarks.csv'));

fprintf('\nAll experiments finished. Results saved in %s\n', fullfile(pwd, 'results'));
