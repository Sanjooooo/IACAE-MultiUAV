function [best, history] = iacaeOptimize(scenario, opts, variant)
if nargin < 3
    variant = 'full';
end

dim = scenario.dim;
lb = opts.lower * ones(1, dim);
ub = opts.upper * ones(1, dim);
popSize = opts.popSize;
maxIter = opts.maxIter;

X = rand(popSize, dim);
fit = evaluatePopulation(X, scenario);
[bestCost, idx] = min(fit);
bestX = X(idx, :);

groups = buildInteractionGroups(bestX, scenario, opts, variant);
nGroups = numel(groups);
counts = zeros(1, nGroups);
rewards = zeros(1, nGroups);
lastFit = fit;

history.bestCost = zeros(maxIter, 1);
history.meanCost = zeros(maxIter, 1);
history.scheduledGroup = zeros(maxIter, 1);
history.nGroups = nGroups;

for iter = 1:maxIter
    if mod(iter - 1, opts.schedulePeriod) == 0
        groups = buildInteractionGroups(bestX, scenario, opts, variant);
        nGroups = numel(groups);
        counts = resizeVector(counts, nGroups);
        rewards = resizeVector(rewards, nGroups);
    end

    gIdx = selectGroup(counts, rewards, iter, opts, variant);
    dims = groups{gIdx};
    history.scheduledGroup(iter) = gIdx;

    [~, order] = sort(fit, 'ascend');
    eliteNum = max(2, ceil(0.25 * popSize));
    eliteMean = mean(X(order(1:eliteNum), :), 1);

    for i = 1:popSize
        xNew = X(i, :);
        xCandidate = alphaSubspaceStep(i, X, fit, bestX, eliteMean, order, dims, iter, opts, lb, ub, variant);

        xNew(dims) = xCandidate(dims);
        xNew = min(max(xNew, lb), ub);
        fNew = evaluateSolution(xNew, scenario).cost;

        if fNew < fit(i)
            X(i, :) = xNew;
            fit(i) = fNew;
            if fNew < bestCost
                bestCost = fNew;
                bestX = xNew;
            end
        end
    end

    reward = max(0, mean(lastFit) - mean(fit)) / (abs(mean(lastFit)) + eps);
    counts(gIdx) = counts(gIdx) + 1;
    rewards(gIdx) = rewards(gIdx) + (reward - rewards(gIdx)) / counts(gIdx);
    lastFit = fit;

    history.bestCost(iter) = bestCost;
    history.meanCost(iter) = mean(fit);
    if opts.verbose && (mod(iter, 20) == 0 || iter == 1)
        fprintf('IACAE iter %4d/%4d best %.4f group %d\n', iter, maxIter, bestCost, gIdx);
    end
end

best.x = bestX;
best.cost = bestCost;
best.metrics = evaluateSolution(bestX, scenario);
end

function fit = evaluatePopulation(X, scenario)
fit = zeros(size(X, 1), 1);
for i = 1:size(X, 1)
    fit(i) = evaluateSolution(X(i, :), scenario).cost;
end
end

function groups = buildInteractionGroups(x, scenario, opts, variant)
n = scenario.nTasks;
k = scenario.nUav;
assignDims = 1:n;
orderDims = n+1:2*n;

switch lower(variant)
    case 'nodecomp'
        groups = {1:2*n};
        return;
    case 'staticschedule'
        groups = {assignDims, orderDims};
        return;
    case 'hcrs'
        groups = cell(scenario.nUav + 1, 1);
        groups{1} = assignDims;
        for u = 1:scenario.nUav
            ids = find(mod((1:n) - 1, scenario.nUav) + 1 == u);
            groups{u + 1} = unique([ids, n + ids]);
        end
        return;
    case 'noconflict'
        includeConflict = false;
    otherwise
        includeConflict = true;
end

routes = decodeSolution(x, scenario);
groups = cell(0, 1);
groups{end+1} = assignDims;

for u = 1:k
    ids = routes{u};
    if isempty(ids)
        continue;
    end
    groups{end+1} = unique([ids(:)', n + ids(:)']);
end

if includeConflict
    conflictTasks = detectConflictTasks(routes, scenario);
    if ~isempty(conflictTasks)
        groups{end+1} = unique([conflictTasks(:)', n + conflictTasks(:)']);
    end
end

if isempty(groups)
    groups = {1:2*n};
end

% Merge tiny groups to avoid excessive scheduling overhead.
minGroupSize = max(2, ceil(opts.interactionThreshold * 2 * n));
large = {};
buffer = [];
for i = 1:numel(groups)
    if numel(groups{i}) >= minGroupSize
        large{end+1} = groups{i}; %#ok<AGROW>
    else
        buffer = unique([buffer, groups{i}]); %#ok<AGROW>
    end
end
if ~isempty(buffer)
    large{end+1} = buffer;
end
groups = large;
end

function ids = detectConflictTasks(routes, scenario)
ids = [];
paths = cell(scenario.nUav, 1);
for u = 1:scenario.nUav
    seq = routes{u};
    pts = scenario.depots(u, :);
    if ~isempty(seq)
        pts = [pts; scenario.tasks(seq, :)]; %#ok<AGROW>
    end
    pts = [pts; scenario.depots(u, :)]; %#ok<AGROW>
    paths{u} = pts;
end

for i = 1:scenario.nUav-1
    for j = i+1:scenario.nUav
        for a = 1:size(paths{i}, 1)-1
            for b = 1:size(paths{j}, 1)-1
                d = segmentSegmentDistance(paths{i}(a,:), paths{i}(a+1,:), paths{j}(b,:), paths{j}(b+1,:));
                if d < 1.5 * scenario.safeDistance
                    ids = [ids, routeTaskAt(routes{i}, a), routeTaskAt(routes{i}, a+1), ...
                        routeTaskAt(routes{j}, b), routeTaskAt(routes{j}, b+1)]; %#ok<AGROW>
                end
            end
        end
    end
end
ids = unique(ids(ids > 0));
end

function id = routeTaskAt(route, idx)
if idx >= 1 && idx <= numel(route)
    id = route(idx);
else
    id = 0;
end
end

function d = segmentSegmentDistance(a, b, c, dpt)
samples = linspace(0, 1, 8);
d = inf;
for s = samples
    p = a + s * (b - a);
    for t = samples
        q = c + t * (dpt - c);
        d = min(d, norm(p - q));
    end
end
end

function gIdx = selectGroup(counts, rewards, iter, opts, variant)
if strcmpi(variant, 'randomschedule')
    gIdx = randi(numel(counts));
    return;
end
unused = find(counts == 0);
if ~isempty(unused)
    gIdx = unused(1);
    return;
end
score = rewards + opts.ucbC * sqrt(log(iter + 1) ./ (counts + eps));
[~, gIdx] = max(score);
end

function xNew = alphaSubspaceStep(i, X, fit, bestX, eliteMean, order, dims, iter, opts, lb, ub, variant)
[popSize, dim] = size(X);
x = X(i, :);
idxPool = setdiff(1:popSize, i);
perm = idxPool(randperm(numel(idxPool), min(4, numel(idxPool))));
while numel(perm) < 4
    perm(end+1) = idxPool(randi(numel(idxPool))); %#ok<AGROW>
end

xr1 = X(perm(1), :);
xr2 = X(perm(2), :);
xr3 = X(perm(3), :);
xr4 = X(perm(4), :);
eliteNum = max(2, ceil(0.25 * popSize));
xElite = X(order(randi(eliteNum)), :);

tau = iter / opts.maxIter;
rho = 0.15 + 0.85 * (1 - tau)^1.2;
span = ub - lb;

dirBest = bestX - x;
dirElite = eliteMean - x;
dirSample = xElite - x;
diff12 = xr1 - xr2;
diff34 = xr3 - xr4;

if strcmpi(variant, 'nodecomp')
    localBoost = 1.0;
else
    localBoost = min(2.0, sqrt(dim / max(1, numel(dims))));
end

step = zeros(1, dim);
step(dims) = localBoost * ( ...
    (0.30 + 0.10 * (1 - tau)) * rand(1, numel(dims)) .* dirElite(dims) + ...
    (0.25 + 0.10 * tau) * rand(1, numel(dims)) .* dirBest(dims) + ...
    (0.22 + 0.08 * (1 - tau)) * (0.6 * diff12(dims) + 0.4 * diff34(dims)) + ...
    0.08 * rand(1, numel(dims)) .* dirSample(dims) + ...
    0.06 * rho * (2 * rand(1, numel(dims)) - 1) .* span(dims));

xNew = x + opts.alphaStep * step;
eta = 0.20 + 0.35 * (1 - tau);
mixElite = 0.10 + 0.10 * tau;
xNew(dims) = (1 - eta - mixElite) * xNew(dims) + eta * x(dims) + mixElite * xElite(dims);

if rand < opts.mutationRate
    mutDims = dims(rand(size(dims)) < 0.25);
    if isempty(mutDims)
        mutDims = dims(randi(numel(dims)));
    end
    xNew(mutDims) = rand(1, numel(mutDims));
end
end

function y = resizeVector(x, n)
y = zeros(1, n);
m = min(numel(x), n);
y(1:m) = x(1:m);
end
