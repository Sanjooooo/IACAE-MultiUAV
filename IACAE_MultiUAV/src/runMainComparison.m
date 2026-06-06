function results = runMainComparison(scenarioNames, algorithms, opts)
rows = {};
idx = 0;
for s = 1:numel(scenarioNames)
    scenario = createScenario(scenarioNames{s});
    for a = 1:numel(algorithms)
        costs = zeros(opts.runs, 1);
        feasible = false(opts.runs, 1);
        runtimes = zeros(opts.runs, 1);
        lengths = zeros(opts.runs, 1);
        makespans = zeros(opts.runs, 1);
        collisions = zeros(opts.runs, 1);

        for r = 1:opts.runs
            rng(1000*s + 100*a + r);
            t0 = tic;
            [best, ~] = runOptimizer(algorithms{a}, scenario, opts);
            runtimes(r) = toc(t0);
            costs(r) = best.cost;
            feasible(r) = best.metrics.feasible;
            lengths(r) = best.metrics.totalLength;
            makespans(r) = best.metrics.makespan;
            collisions(r) = best.metrics.collisionPenalty;
        end

        idx = idx + 1;
        rows{idx, 1} = scenarioNames{s}; %#ok<AGROW>
        rows{idx, 2} = algorithms{a};
        rows{idx, 3} = mean(costs);
        rows{idx, 4} = std(costs);
        rows{idx, 5} = min(costs);
        rows{idx, 6} = mean(feasible);
        rows{idx, 7} = mean(lengths);
        rows{idx, 8} = mean(makespans);
        rows{idx, 9} = mean(collisions);
        rows{idx, 10} = mean(runtimes);
        fprintf('Main %-8s %-8s mean %.3f feasible %.2f\n', scenarioNames{s}, algorithms{a}, mean(costs), mean(feasible));
    end
end

results = rowsToStruct(rows, {'scenario','algorithm','meanCost','stdCost','bestCost', ...
    'feasibleRatio','meanLength','meanMakespan','meanCollision','meanRuntime'});
end

