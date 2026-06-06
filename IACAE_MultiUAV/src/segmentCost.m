function [segLen, obstaclePenalty] = segmentCost(a, b, obstacles)
segLen = norm(b - a);
obstaclePenalty = 0;
for i = 1:size(obstacles, 1)
    c = obstacles(i, 1:2);
    r = obstacles(i, 3);
    d = pointSegmentDistance(c, a, b);
    if d < r
        obstaclePenalty = obstaclePenalty + (r - d) / max(r, eps);
        segLen = segLen + 2.2 * (r - d);
    elseif d < 1.8 * r
        obstaclePenalty = obstaclePenalty + 0.08 * (1.8 * r - d) / r;
    end
end
end

function d = pointSegmentDistance(p, a, b)
ab = b - a;
if norm(ab) < eps
    d = norm(p - a);
    return;
end
t = max(0, min(1, dot(p - a, ab) / dot(ab, ab)));
proj = a + t * ab;
d = norm(p - proj);
end

