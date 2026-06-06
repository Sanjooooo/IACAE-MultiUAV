function results = runMathBenchmarks(opts)
benchmarks = {'sphere_sep', 'rastrigin_sep', 'rosenbrock_linked', 'elliptic_grouped'};
algorithms = {'GA', 'PSO', 'DE', 'GWO', 'WOA', 'CPO', 'DBO', 'AE', 'CCEA_AE', 'IACAE'};
dim = 80;
rows = {};
idx = 0;
mathOpts = opts;
mathOpts.maxIter = max(80, round(0.7 * opts.maxIter));
mathOpts.popSize = opts.popSize;
mathOpts.runs = min(opts.runs, 8);

for b = 1:numel(benchmarks)
    problem = createMathProblem(benchmarks{b}, dim);
    for a = 1:numel(algorithms)
        vals = zeros(mathOpts.runs, 1);
        times = zeros(mathOpts.runs, 1);
        for r = 1:mathOpts.runs
            rng(4000 + 100*b + 10*a + r);
            t0 = tic;
            vals(r) = runMathOptimizer(algorithms{a}, problem, mathOpts);
            times(r) = toc(t0);
        end
        idx = idx + 1;
        rows(idx, :) = {benchmarks{b}, algorithms{a}, mean(vals), std(vals), min(vals), mean(times)}; %#ok<AGROW>
        fprintf('Math %-18s %-8s mean %.3e\n', benchmarks{b}, algorithms{a}, mean(vals));
    end
end

results = rowsToStruct(rows, {'benchmark','algorithm','meanValue','stdValue','bestValue','meanRuntime'});
end

function problem = createMathProblem(name, dim)
problem.name = name;
problem.dim = dim;
problem.lower = -5 * ones(1, dim);
problem.upper = 5 * ones(1, dim);
switch name
    case 'sphere_sep'
        problem.fun = @(x) sum(x.^2);
        problem.groups = num2cell(1:dim);
    case 'rastrigin_sep'
        problem.fun = @(x) 10 * dim + sum(x.^2 - 10 * cos(2*pi*x));
        problem.groups = num2cell(1:dim);
    case 'rosenbrock_linked'
        problem.fun = @(x) sum(100 * (x(2:end) - x(1:end-1).^2).^2 + (x(1:end-1) - 1).^2);
        problem.groups = arrayfun(@(i) i:min(dim, i+3), 1:4:dim, 'UniformOutput', false);
    case 'elliptic_grouped'
        coeff = 10.^linspace(0, 6, dim);
        problem.fun = @(x) sum(coeff .* x.^2) + 10 * sum((x(1:2:end-1) - x(2:2:end)).^2);
        problem.groups = arrayfun(@(i) i:min(dim, i+5), 1:6:dim, 'UniformOutput', false);
    otherwise
        error('Unknown benchmark');
end
end

function bestVal = runMathOptimizer(algorithm, problem, opts)
if strcmpi(algorithm, 'IACAE')
    bestVal = mathIacae(problem, opts, 'full');
elseif strcmpi(algorithm, 'CCEA_AE')
    bestVal = mathIacae(problem, opts, 'static');
else
    bestVal = mathGeneric(algorithm, problem, opts);
end
end

function bestVal = mathIacae(problem, opts, variant)
N = opts.popSize; D = problem.dim; T = opts.maxIter;
lb = problem.lower; ub = problem.upper;
X = lb + rand(N, D) .* (ub - lb);
fit = arrayfun(@(i) problem.fun(X(i,:)), (1:N)');
[bestVal, idx] = min(fit); bestX = X(idx,:);
groups = problem.groups;
counts = zeros(1, numel(groups)); rewards = counts; lastMean = mean(fit);
for t = 1:T
    if strcmpi(variant, 'static')
        g = mod(t - 1, numel(groups)) + 1;
    else
        g = selectMathGroup(counts, rewards, t, opts);
    end
    dims = groups{g};
    [~, order] = sort(fit);
    eliteMean = mean(X(order(1:max(2,ceil(0.25*N))),:), 1);
    for i = 1:N
        trial = mathAeStepSub(i, X, fit, bestX, eliteMean, order, dims, t/T, lb, ub);
        f = problem.fun(trial);
        if f < fit(i)
            X(i,:) = trial; fit(i) = f;
            if f < bestVal
                bestVal = f; bestX = trial;
            end
        end
    end
    reward = max(0, lastMean - mean(fit)) / (abs(lastMean) + eps);
    counts(g) = counts(g) + 1;
    rewards(g) = rewards(g) + (reward - rewards(g)) / counts(g);
    lastMean = mean(fit);
end
end

function g = selectMathGroup(counts, rewards, iter, opts)
unused = find(counts == 0);
if ~isempty(unused)
    g = unused(1);
else
    [~, g] = max(rewards + opts.ucbC * sqrt(log(iter + 1) ./ (counts + eps)));
end
end

function trial = mathAeStepSub(i, X, fit, bestX, eliteMean, order, dims, tau, lb, ub)
[N, D] = size(X);
idx = setdiff(1:N, i);
p = idx(randperm(numel(idx), 4));
x = X(i,:);
eliteNum = max(2, ceil(0.25*N));
xElite = X(order(randi(eliteNum)), :);
step = zeros(1,D);
step(dims) = 0.35*rand(1,numel(dims)).*(eliteMean(dims)-x(dims)) + ...
    0.30*rand(1,numel(dims)).*(bestX(dims)-x(dims)) + ...
    (0.35-0.12*tau)*(X(p(1),dims)-X(p(2),dims)) + ...
    0.08*(2*rand(1,numel(dims))-1).*(ub(dims)-lb(dims));
trial = x;
trial(dims) = x(dims) + step(dims);
trial(dims) = 0.80*trial(dims) + 0.20*xElite(dims);
trial = min(max(trial, lb), ub);
end

function bestVal = mathGeneric(algorithm, problem, opts)
N = opts.popSize; D = problem.dim; T = opts.maxIter;
lb = problem.lower; ub = problem.upper;
X = lb + rand(N, D) .* (ub - lb);
fit = arrayfun(@(i) problem.fun(X(i,:)), (1:N)');
[bestVal, idx] = min(fit); bestX = X(idx,:);
V = zeros(N, D); pBest = X; pFit = fit;
for t = 1:T
    tau = t / T;
    switch upper(algorithm)
        case 'PSO'
            w = 0.8 - 0.4*tau;
            V = w*V + 1.5*rand(N,D).*(pBest-X) + 1.5*rand(N,D).*(bestX-X);
            Xnew = X + V;
        case 'DE'
            Xnew = X;
            for i = 1:N
                ids = randperm(N, 3);
                Xnew(i,:) = X(ids(1),:) + 0.6*(X(ids(2),:) - X(ids(3),:));
            end
        case 'GA'
            Xnew = X;
            for i = 1:N
                p1 = randi(N); p2 = randi(N);
                mask = rand(1,D) < 0.5;
                Xnew(i,mask) = X(p1,mask);
                Xnew(i,~mask) = X(p2,~mask);
                mut = rand(1,D) < 0.08;
                Xnew(i,mut) = Xnew(i,mut) + 0.2*randn(1,sum(mut));
            end
        case 'CPO'
            X01 = (X - lb) ./ (ub - lb);
            Xnew01 = cpoStepLocal(X01, fit, (bestX-lb)./(ub-lb), tau);
            Xnew = lb + Xnew01 .* (ub - lb);
        case 'DBO'
            X01 = (X - lb) ./ (ub - lb);
            Xnew01 = dboStepLocal(X01, fit, (bestX-lb)./(ub-lb), tau);
            Xnew = lb + Xnew01 .* (ub - lb);
        otherwise
            X01 = (X - lb) ./ (ub - lb);
            Xnew01 = mathAeLike01(upper(algorithm), X01, fit, (bestX-lb)./(ub-lb), tau);
            Xnew = lb + Xnew01 .* (ub - lb);
    end
    Xnew = min(max(Xnew, lb), ub);
    fNew = arrayfun(@(i) problem.fun(Xnew(i,:)), (1:N)');
    imp = fNew < fit;
    X(imp,:) = Xnew(imp,:); fit(imp) = fNew(imp);
    if strcmpi(algorithm, 'PSO')
        pImp = fit < pFit; pBest(pImp,:) = X(pImp,:); pFit(pImp) = fit(pImp);
    end
    [v, id] = min(fit);
    if v < bestVal
        bestVal = v; bestX = X(id,:);
    end
end
end

function Xnew = mathAeLike01(algorithm, X, fit, bestX, tau)
switch algorithm
    case 'GWO'
        Xnew = gwoStepLocal(X, fit, tau);
    case 'WOA'
        Xnew = woaStepLocal(X, bestX, tau);
    otherwise
        Xnew = aeStepLocal(X, fit, bestX, tau);
end
Xnew = min(max(Xnew, 0), 1);
end

function Xnew = aeStepLocal(X, fit, bestX, tau)
[N,D] = size(X); [~,ord] = sort(fit); eliteMean = mean(X(ord(1:max(2,ceil(.25*N))),:),1); Xnew = X;
for i=1:N
    p = randperm(N,4); x = X(i,:);
    step = .35*rand(1,D).*(eliteMean-x)+.30*rand(1,D).*(bestX-x)+(.25-.10*tau)*(X(p(1),:)-X(p(2),:))+.05*(2*rand(1,D)-1);
    Xnew(i,:) = x + step;
end
end

function Xnew = gwoStepLocal(X, fit, tau)
[N,D]=size(X); [~,ord]=sort(fit); leaders=X(ord(1:3),:); a=2*(1-tau); Xnew=zeros(N,D);
for i=1:N
    acc=zeros(1,D);
    for j=1:3
        A=2*a*rand(1,D)-a; C=2*rand(1,D); acc=acc+leaders(j,:)-A.*abs(C.*leaders(j,:)-X(i,:));
    end
    Xnew(i,:)=acc/3;
end
end

function Xnew = woaStepLocal(X, bestX, tau)
[N,D]=size(X); a=2*(1-tau); Xnew=X;
for i=1:N
    A=2*a*rand(1,D)-a; C=2*rand(1,D);
    Xnew(i,:)=bestX-A.*abs(C.*bestX-X(i,:));
end
end

function Xnew = cpoStepLocal(X, fit, bestX, tau)
[N,D]=size(X); [~,ord]=sort(fit); elite=X(ord(1:max(2,ceil(.2*N))),:); Xnew=X;
for i=1:N
    shelter=elite(randi(size(elite,1)),:);
    Xnew(i,:)=X(i,:)+.45*rand(1,D).*(shelter-X(i,:))+.25*(bestX-X(i,:))+.08*(1-tau)*randn(1,D);
end
Xnew=min(max(Xnew,0),1);
end

function Xnew = dboStepLocal(X, fit, bestX, tau)
[N,D]=size(X); [~,wid]=max(fit); worst=X(wid,:); Xnew=X;
for i=1:N
    if rand<.5
        Xnew(i,:)=X(i,:)+.35*abs(X(i,:)-worst).*(2*rand(1,D)-1);
    else
        Xnew(i,:)=bestX+(1-tau)*(rand(1,D)-.5)+.20*randn(1,D).*abs(X(i,:)-bestX);
    end
end
Xnew=min(max(Xnew,0),1);
end
