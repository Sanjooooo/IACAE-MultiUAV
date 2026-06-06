clear; clc;
addpath(genpath(fullfile(pwd, 'src')));
rng(1);
scenario = createScenario('small');
opts = defaultOptions();
opts.popSize = 12;
opts.maxIter = 8;
opts.runs = 2;
opts.verbose = false;

[best, hist] = iacaeOptimize(scenario, opts);
assert(isfield(best, 'cost') && isfinite(best.cost));
assert(numel(hist.bestCost) == opts.maxIter);

algs = {'ACO', 'GA', 'PSO', 'DE', 'GWO', 'WOA', 'CPO', 'DBO', 'AE', 'HCRS_AE', 'CCEA_AE', 'IACAE'};
for i = 1:numel(algs)
    [b, h] = runOptimizer(algs{i}, scenario, opts);
    assert(isfinite(b.cost), algs{i});
    assert(numel(h.bestCost) == opts.maxIter, algs{i});
end

mainResults = runMainComparison({'small'}, {'AE', 'IACAE'}, opts);
assert(numel(mainResults) == 2);

mathResults = runMathBenchmarks(opts);
assert(~isempty(mathResults));

fprintf('Smoke test passed. Best IACAE cost: %.4f\n', best.cost);
