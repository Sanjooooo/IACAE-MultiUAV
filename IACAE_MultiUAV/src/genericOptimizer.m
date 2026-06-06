function [best, history] = genericOptimizer(name, scenario, opts)
dim = scenario.dim;
lb = opts.lower * ones(1, dim);
ub = opts.upper * ones(1, dim);
N = opts.popSize;
T = opts.maxIter;

X = rand(N, dim);
fit = evalPop(X, scenario);
[bestCost, idx] = min(fit);
bestX = X(idx, :);

history.bestCost = zeros(T, 1);
history.meanCost = zeros(T, 1);

switch upper(name)
    case 'PSO'
        V = zeros(N, dim);
        pBest = X; pFit = fit;
    otherwise
        V = [];
        pBest = [];
        pFit = [];
end

for t = 1:T
    tau = t / T;
    switch upper(name)
        case 'ACO'
            Xnew = acoStep(X, fit, scenario, lb, ub, tau, false);
        case 'IACO_2OPT'
            Xnew = acoStep(X, fit, scenario, lb, ub, tau, true);
        case 'GA'
            Xnew = gaStep(X, fit, lb, ub, tau);
        case 'PSO'
            [Xnew, V] = psoStep(X, V, pBest, bestX, lb, ub, tau);
        case 'DE'
            Xnew = deStep(X, fit, lb, ub, tau);
        case 'GWO'
            Xnew = gwoStep(X, fit, lb, ub, tau);
        case 'IGWO_OBL'
            Xnew = igwoOblStep(X, fit, lb, ub, tau);
        case 'WOA'
            Xnew = woaStep(X, bestX, lb, ub, tau);
        case 'AE'
            Xnew = aeStep(X, fit, bestX, lb, ub, tau);
        case 'CPO'
            Xnew = cpoStep(X, fit, bestX, lb, ub, tau);
        case 'DBO'
            Xnew = dboStep(X, fit, bestX, lb, ub, tau);
        otherwise
            error('Unknown generic optimizer: %s', name);
    end

    newFit = evalPop(Xnew, scenario);
    improve = newFit < fit;
    X(improve, :) = Xnew(improve, :);
    fit(improve) = newFit(improve);

    if strcmpi(name, 'PSO')
        pImprove = fit < pFit;
        pBest(pImprove, :) = X(pImprove, :);
        pFit(pImprove) = fit(pImprove);
    end

    [iterBest, idx] = min(fit);
    if iterBest < bestCost
        bestCost = iterBest;
        bestX = X(idx, :);
    end
    history.bestCost(t) = bestCost;
    history.meanCost(t) = mean(fit);
end

best.x = bestX;
best.cost = bestCost;
best.metrics = evaluateSolution(bestX, scenario);
end

function Xnew = acoStep(X, fit, scenario, lb, ub, tau, useTwoOpt)
[N, D] = size(X);
n = scenario.nTasks;
k = scenario.nUav;
[~, ord] = sort(fit);
eliteNum = max(2, ceil(0.25 * N));
elite = X(ord(1:eliteNum), :);
assignBias = zeros(n, k);
orderBias = zeros(n, 1);
for e = 1:eliteNum
    routes = decodeSolution(elite(e, :), scenario);
    for u = 1:k
        ids = routes{u};
        assignBias(ids, u) = assignBias(ids, u) + 1 / e;
        for j = 1:numel(ids)
            orderBias(ids(j)) = orderBias(ids(j)) + j / max(1, numel(ids));
        end
    end
end
assignBias = assignBias + 1e-6;
orderBias = orderBias / max(orderBias + eps);
Xnew = X;
for i = 1:N
    child = rand(1, D);
    if rand < 0.8
        for task = 1:n
            prob = assignBias(task, :) .^ (1.2 + 0.8 * tau);
            prob = prob / sum(prob);
            u = roulette(prob);
            child(task) = (u - 1 + 0.15 + 0.70 * rand()) / k;
            if orderBias(task) > 0
                child(n + task) = min(max(orderBias(task) + 0.20 * randn(), 0), 1);
            end
        end
    end
    if rand < 0.3
        mask = rand(1, D) < 0.08;
        child(mask) = rand(1, sum(mask));
    end
    if useTwoOpt
        child = twoOptRandomKey(child, scenario);
    end
    Xnew(i, :) = min(max(child, lb), ub);
end
end

function x = twoOptRandomKey(x, scenario)
n = scenario.nTasks;
routes = decodeSolution(x, scenario);
for u = 1:scenario.nUav
    route = routes{u};
    if numel(route) < 4
        continue;
    end
    bestRoute = route;
    bestLen = routeLength(route, scenario.depots(u, :), scenario.tasks);
    for trial = 1:6
        ij = sort(randperm(numel(route), 2));
        if ij(2) <= ij(1) + 1
            continue;
        end
        cand = route;
        cand(ij(1):ij(2)) = cand(ij(2):-1:ij(1));
        candLen = routeLength(cand, scenario.depots(u, :), scenario.tasks);
        if candLen < bestLen
            bestLen = candLen;
            bestRoute = cand;
        end
    end
    if ~isequal(bestRoute, route)
        for pos = 1:numel(bestRoute)
            x(n + bestRoute(pos)) = (pos - 0.5) / numel(bestRoute);
        end
    end
end
end

function len = routeLength(route, depot, tasks)
pts = [depot; tasks(route, :); depot];
seg = diff(pts, 1, 1);
len = sum(sqrt(sum(seg.^2, 2)));
end

function idx = roulette(prob)
c = cumsum(prob(:));
idx = find(rand() <= c, 1, 'first');
end

function fit = evalPop(X, scenario)
fit = zeros(size(X, 1), 1);
for i = 1:size(X, 1)
    fit(i) = evaluateSolution(X(i, :), scenario).cost;
end
end

function Xnew = gaStep(X, fit, lb, ub, tau)
[N, D] = size(X);
Xnew = X;
[~, ord] = sort(fit);
for i = 1:N
    p1 = tournament(fit);
    p2 = tournament(fit);
    mask = rand(1, D) < 0.5;
    child = X(p1, :);
    child(mask) = X(p2, mask);
    sigma = 0.18 * (1 - tau) + 0.03;
    mut = rand(1, D) < (0.08 + 0.05 * (1 - tau));
    child(mut) = child(mut) + sigma * randn(1, sum(mut));
    if i <= 2
        child = X(ord(i), :);
    end
    Xnew(i, :) = min(max(child, lb), ub);
end
end

function idx = tournament(fit)
ids = randi(numel(fit), 1, 3);
[~, j] = min(fit(ids));
idx = ids(j);
end

function [Xnew, V] = psoStep(X, V, pBest, gBest, lb, ub, tau)
w = 0.8 - 0.4 * tau;
c1 = 1.5; c2 = 1.5;
V = w * V + c1 * rand(size(X)) .* (pBest - X) + c2 * rand(size(X)) .* (gBest - X);
V = max(min(V, 0.25), -0.25);
Xnew = min(max(X + V, lb), ub);
end

function Xnew = deStep(X, fit, lb, ub, tau)
[N, D] = size(X);
F = 0.7 - 0.25 * tau;
CR = 0.85;
Xnew = X;
[~, bestId] = min(fit);
for i = 1:N
    ids = randperm(N, 3);
    while any(ids == i)
        ids = randperm(N, 3);
    end
    mutant = X(i,:) + F * (X(bestId,:) - X(i,:)) + F * (X(ids(1),:) - X(ids(2),:));
    mask = rand(1, D) < CR;
    mask(randi(D)) = true;
    trial = X(i,:);
    trial(mask) = mutant(mask);
    Xnew(i,:) = min(max(trial, lb), ub);
end
end

function Xnew = gwoStep(X, fit, lb, ub, tau)
[N, D] = size(X);
[~, ord] = sort(fit);
alpha = X(ord(1), :); beta = X(ord(2), :); delta = X(ord(3), :);
a = 2 * (1 - tau);
Xnew = zeros(N, D);
for i = 1:N
    Xnew(i,:) = wolfPos(X(i,:), alpha, a) / 3 + wolfPos(X(i,:), beta, a) / 3 + wolfPos(X(i,:), delta, a) / 3;
end
Xnew = min(max(Xnew, lb), ub);
end

function Xnew = igwoOblStep(X, fit, lb, ub, tau)
[N, D] = size(X);
base = gwoStep(X, fit, lb, ub, tau);
[~, ord] = sort(fit);
alpha = X(ord(1), :);
span = ub - lb;
Xnew = base;

% Opposition-based learning helps the improved GWO baseline retain global
% coverage without adding a separate heavy local planner.
opp = lb + ub - base;
useOpp = rand(N, 1) < (0.35 * (1 - 0.5 * tau));
Xnew(useOpp, :) = opp(useOpp, :);

eliteNum = max(2, ceil(0.18 * N));
for i = 1:N
    if rand < 0.45
        guide = X(ord(randi(eliteNum)), :);
        perturb = 0.10 * (1 - tau) * randn(1, D) .* span;
        Xnew(i, :) = 0.60 * Xnew(i, :) + 0.25 * guide + 0.15 * alpha + perturb;
    end
end
Xnew = min(max(Xnew, lb), ub);
end

function y = wolfPos(x, leader, a)
A = 2 * a * rand(size(x)) - a;
C = 2 * rand(size(x));
D = abs(C .* leader - x);
y = leader - A .* D;
end

function Xnew = woaStep(X, bestX, lb, ub, tau)
[N, D] = size(X);
a = 2 * (1 - tau);
Xnew = X;
for i = 1:N
    p = rand();
    if p < 0.5
        A = 2 * a * rand(1, D) - a;
        C = 2 * rand(1, D);
        if norm(A) < 1
            Dv = abs(C .* bestX - X(i,:));
            Xnew(i,:) = bestX - A .* Dv;
        else
            xr = X(randi(N), :);
            Dv = abs(C .* xr - X(i,:));
            Xnew(i,:) = xr - A .* Dv;
        end
    else
        b = 1;
        l = -1 + 2 * rand(1, D);
        Dv = abs(bestX - X(i,:));
        Xnew(i,:) = Dv .* exp(b .* l) .* cos(2*pi*l) + bestX;
    end
end
Xnew = min(max(Xnew, lb), ub);
end

function Xnew = aeStep(X, fit, bestX, lb, ub, tau)
[N, D] = size(X);
[~, order] = sort(fit);
eliteNum = max(2, ceil(0.25 * N));
eliteMean = mean(X(order(1:eliteNum), :), 1);
rho = 0.15 + 0.85 * (1 - tau)^1.2;
span = ub - lb;
Xnew = X;
for i = 1:N
    idxPool = setdiff(1:N, i);
    perm = idxPool(randperm(numel(idxPool), min(4, numel(idxPool))));
    while numel(perm) < 4
        perm(end+1) = idxPool(randi(numel(idxPool))); %#ok<AGROW>
    end
    xr1 = X(perm(1), :); xr2 = X(perm(2), :);
    xr3 = X(perm(3), :); xr4 = X(perm(4), :);
    xElite = X(order(randi(eliteNum)), :);
    x = X(i, :);
    step = (0.30 + 0.10 * (1 - tau)) * rand(1, D) .* (eliteMean - x) + ...
        (0.25 + 0.10 * tau) * rand(1, D) .* (bestX - x) + ...
        (0.22 + 0.08 * (1 - tau)) * (0.6 * (xr1 - xr2) + 0.4 * (xr3 - xr4)) + ...
        0.08 * rand(1, D) .* (xElite - x) + ...
        0.06 * rho * (2 * rand(1, D) - 1) .* span;
    trial = x + step;
    eta = 0.20 + 0.35 * (1 - tau);
    mixElite = 0.10 + 0.10 * tau;
    Xnew(i,:) = min(max((1 - eta - mixElite) * trial + eta * x + mixElite * xElite, lb), ub);
end
end

function Xnew = cpoStep(X, fit, bestX, lb, ub, tau)
% Lightweight CPO-style baseline: defense/exploration alternation around
% elite and random shelter points. It is included as a recent metaheuristic
% comparator, not as a claimed exact reproduction of every CPO variant.
[N, D] = size(X);
[~, ord] = sort(fit);
elite = X(ord(1:max(2, ceil(0.2*N))), :);
span = ub - lb;
Xnew = X;
for i = 1:N
    x = X(i,:);
    shelter = elite(randi(size(elite,1)), :);
    r = rand();
    if r < 0.35
        step = rand(1,D) .* (shelter - x) + 0.15*(1-tau)*randn(1,D).*span;
    elseif r < 0.70
        peer = X(randi(N), :);
        step = 0.55*(bestX - abs(peer)) + 0.35*rand(1,D).*(peer - x);
    else
        step = 0.25*(2*rand(1,D)-1).*span.*(1-tau) + 0.30*(bestX - x);
    end
    Xnew(i,:) = min(max(x + step, lb), ub);
end
end

function Xnew = dboStep(X, fit, bestX, lb, ub, tau)
% Lightweight DBO-style baseline with rolling, breeding, and stealing
% phases for recent swarm optimizer comparison.
[N, D] = size(X);
[~, worstId] = max(fit);
worstX = X(worstId, :);
span = ub - lb;
Xnew = X;
for i = 1:N
    x = X(i,:);
    p = rand();
    if p < 0.35
        step = 0.35 * abs(x - worstX) .* (2*rand(1,D)-1);
    elseif p < 0.70
        localLb = max(lb, bestX - (1-tau) * span);
        localUb = min(ub, bestX + (1-tau) * span);
        step = localLb + rand(1,D).*(localUb-localLb) - x;
    else
        peer = X(randi(N), :);
        step = randn(1,D).*abs(x - bestX) + rand(1,D).*(peer - x);
    end
    Xnew(i,:) = min(max(x + step, lb), ub);
end
end
