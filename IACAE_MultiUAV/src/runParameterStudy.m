function results = runParameterStudy(scenarioName, opts)
scenario = createScenario(scenarioName);
rows = {};
idx = 0;

settings = {
    'interactionThreshold', [0.04 0.08 0.12 0.18]
    'schedulePeriod', [1 3 5 10]
    'exchangeRate', [0.10 0.20 0.30 0.40]
    'ucbC', [0.30 0.50 0.70 1.00]
};

baseRuns = min(opts.runs, 8);
for p = 1:size(settings, 1)
    param = settings{p, 1};
    values = settings{p, 2};
    for j = 1:numel(values)
        localOpts = opts;
        localOpts.(param) = values(j);
        localOpts.runs = baseRuns;
        costs = zeros(baseRuns, 1);
        for r = 1:baseRuns
            rng(3000 + 100*p + 10*j + r);
            best = iacaeOptimizeSingle(scenario, localOpts);
            costs(r) = best.cost;
        end
        idx = idx + 1;
        rows(idx, :) = {scenarioName, param, values(j), mean(costs), std(costs), min(costs)}; %#ok<AGROW>
        fprintf('Param %-20s %.3g mean %.3f\n', param, values(j), mean(costs));
    end
end

results = rowsToStruct(rows, {'scenario','parameter','value','meanCost','stdCost','bestCost'});
end

function best = iacaeOptimizeSingle(scenario, opts)
[best, ~] = iacaeOptimize(scenario, opts, 'full');
end

