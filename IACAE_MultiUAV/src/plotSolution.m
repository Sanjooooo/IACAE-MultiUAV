function plotSolution(x, scenario)
metrics = evaluateSolution(x, scenario);
hold on; axis equal; grid on;
xlim(scenario.area(1, :));
ylim(scenario.area(2, :));
xlabel('x'); ylabel('y');
title(sprintf('%s: cost %.2f, feasible %d', scenario.name, metrics.cost, metrics.feasible));

theta = linspace(0, 2*pi, 80);
for i = 1:size(scenario.obstacles, 1)
    c = scenario.obstacles(i, 1:2);
    r = scenario.obstacles(i, 3);
    fill(c(1) + r*cos(theta), c(2) + r*sin(theta), [0.9 0.35 0.25], ...
        'FaceAlpha', 0.25, 'EdgeColor', [0.65 0.1 0.05]);
end

scatter(scenario.tasks(:, 1), scenario.tasks(:, 2), 28, 'k', 'filled');
scatter(scenario.depots(:, 1), scenario.depots(:, 2), 70, 's', 'filled');

colors = lines(scenario.nUav);
for u = 1:scenario.nUav
    pts = metrics.paths{u};
    plot(pts(:, 1), pts(:, 2), '-o', 'Color', colors(u, :), ...
        'LineWidth', 1.5, 'MarkerSize', 4, 'MarkerFaceColor', colors(u, :));
end
legend({'Obstacle', 'Tasks', 'Depots'}, 'Location', 'bestoutside');
hold off;
end

