function out = evaluateSolution(x, scenario)
routes = decodeSolution(x, scenario);
k = scenario.nUav;
w = scenario.weights;

routeLengths = zeros(k, 1);
obstaclePenalty = 0;
rangePenalty = 0;
emptyPenalty = 0;
allPaths = cell(k, 1);

for u = 1:k
    ids = routes{u};
    pts = scenario.depots(u, :);
    if isempty(ids)
        emptyPenalty = emptyPenalty + 1;
    else
        pts = [pts; scenario.tasks(ids, :)]; %#ok<AGROW>
    end
    pts = [pts; scenario.depots(u, :)]; %#ok<AGROW>
    allPaths{u} = pts;

    for j = 1:size(pts, 1) - 1
        [segLen, segObs] = segmentCost(pts(j, :), pts(j + 1, :), scenario.obstacles);
        routeLengths(u) = routeLengths(u) + segLen;
        obstaclePenalty = obstaclePenalty + segObs;
    end
    rangePenalty = rangePenalty + max(0, routeLengths(u) - scenario.maxRange) / scenario.maxRange;
end

totalLength = sum(routeLengths);
makespan = max(routeLengths) / scenario.speed;
balance = std(routeLengths) / (mean(routeLengths) + eps);
collisionPenalty = collisionCost(allPaths, scenario);

cost = w.length * totalLength ...
    + w.makespan * makespan ...
    + w.balance * balance * 100 ...
    + w.obstacle * obstaclePenalty ...
    + w.collision * collisionPenalty ...
    + w.range * rangePenalty ...
    + w.empty * emptyPenalty;

out.cost = cost;
out.routes = routes;
out.paths = allPaths;
out.totalLength = totalLength;
out.routeLengths = routeLengths;
out.makespan = makespan;
out.balance = balance;
out.obstaclePenalty = obstaclePenalty;
out.collisionPenalty = collisionPenalty;
out.rangePenalty = rangePenalty;
out.emptyPenalty = emptyPenalty;
out.feasible = obstaclePenalty < 1e-9 && collisionPenalty < 1e-9 && rangePenalty < 1e-9 && emptyPenalty == 0;
out.summary = table(totalLength, makespan, balance, obstaclePenalty, collisionPenalty, rangePenalty, emptyPenalty, cost);
end

