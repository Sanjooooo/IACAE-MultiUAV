function penalty = collisionCost(paths, scenario)
dt = 0.8;
samples = cell(numel(paths), 1);
maxT = 0;
for u = 1:numel(paths)
    samples{u} = samplePath(paths{u}, scenario.speed, dt);
    if ~isempty(samples{u})
        maxT = max(maxT, samples{u}(end, 1));
    end
end

penalty = 0;
times = 0:dt:maxT;
for t = times
    pos = nan(numel(paths), 2);
    for u = 1:numel(paths)
        pos(u, :) = interpolateSample(samples{u}, t);
    end
    for i = 1:numel(paths)-1
        for j = i+1:numel(paths)
            if any(isnan(pos(i, :))) || any(isnan(pos(j, :)))
                continue;
            end
            d = norm(pos(i, :) - pos(j, :));
            if d < scenario.safeDistance
                penalty = penalty + (scenario.safeDistance - d) / scenario.safeDistance;
            end
        end
    end
end
penalty = penalty / max(1, numel(times));
end

function s = samplePath(pts, speed, dt)
if size(pts, 1) < 2
    s = [];
    return;
end
t = 0;
s = [0, pts(1, :)];
for i = 1:size(pts, 1)-1
    a = pts(i, :);
    b = pts(i+1, :);
    dist = norm(b - a);
    dur = dist / speed;
    steps = max(1, ceil(dur / dt));
    for q = 1:steps
        tau = q / steps;
        s = [s; t + tau * dur, a + tau * (b - a)]; %#ok<AGROW>
    end
    t = t + dur;
end
end

function p = interpolateSample(s, t)
if isempty(s)
    p = [nan, nan];
elseif t <= s(1, 1)
    p = s(1, 2:3);
elseif t >= s(end, 1)
    p = s(end, 2:3);
else
    idx = find(s(:, 1) >= t, 1, 'first');
    lo = s(idx - 1, :);
    hi = s(idx, :);
    tau = (t - lo(1)) / max(hi(1) - lo(1), eps);
    p = lo(2:3) + tau * (hi(2:3) - lo(2:3));
end
end

