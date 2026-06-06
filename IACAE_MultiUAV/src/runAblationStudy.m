function results = runAblationStudy(scenarioName, opts)
scenario = createScenario(scenarioName);
variants = {'NoDecomp', 'StaticSchedule', 'RandomSchedule', 'NoConflict', 'IACAE'};
variantKeys = {'nodecomp', 'staticschedule', 'randomschedule', 'noconflict', 'full'};

rows = {};
for v = 1:numel(variants)
    costs = zeros(opts.runs, 1);
    feas = false(opts.runs, 1);
    times = zeros(opts.runs, 1);
    for r = 1:opts.runs
        rng(2000 + 100*v + r);
        t0 = tic;
        [best, ~] = iacaeOptimize(scenario, opts, variantKeys{v});
        times(r) = toc(t0);
        costs(r) = best.cost;
        feas(r) = best.metrics.feasible;
    end
    rows(v, :) = {scenarioName, variants{v}, mean(costs), std(costs), min(costs), mean(feas), mean(times)}; %#ok<AGROW>
    fprintf('Ablation %-15s mean %.3f feasible %.2f\n', variants{v}, mean(costs), mean(feas));
end

results = rowsToStruct(rows, {'scenario','variant','meanCost','stdCost','bestCost','feasibleRatio','meanRuntime'});
end

