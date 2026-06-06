function scenario = createScenario(kind)
if nargin < 1
    kind = 'medium';
end

switch lower(kind)
    case 'small'
        nUav = 3; nTasks = 18; nObs = 5; area = [0 100; 0 100];
    case 'medium'
        nUav = 4; nTasks = 30; nObs = 9; area = [0 120; 0 120];
    case 'dense'
        nUav = 5; nTasks = 38; nObs = 16; area = [0 140; 0 140];
    case 'large'
        nUav = 6; nTasks = 55; nObs = 18; area = [0 180; 0 180];
    otherwise
        error('Unknown scenario: %s', kind);
end

scenario.name = kind;
scenario.nUav = nUav;
scenario.nTasks = nTasks;
scenario.dim = 2 * nTasks;
scenario.area = area;
scenario.speed = 12;
scenario.safeDistance = 5;
scenario.maxRange = 260;
scenario.weights.length = 1.0;
scenario.weights.makespan = 0.65;
scenario.weights.balance = 0.35;
scenario.weights.obstacle = 80;
scenario.weights.collision = 120;
scenario.weights.range = 60;
scenario.weights.empty = 30;

depotX = linspace(area(1,1) + 10, area(1,2) - 10, nUav)';
scenario.depots = [depotX, repmat(area(2,1) + 8, nUav, 1)];

taskX = area(1,1) + 12 + (area(1,2) - area(1,1) - 24) * rand(nTasks, 1);
taskY = area(2,1) + 20 + (area(2,2) - area(2,1) - 30) * rand(nTasks, 1);
scenario.tasks = [taskX, taskY];

obs = zeros(nObs, 3);
for i = 1:nObs
    obs(i, 1) = area(1,1) + 18 + (area(1,2) - area(1,1) - 36) * rand();
    obs(i, 2) = area(2,1) + 18 + (area(2,2) - area(2,1) - 36) * rand();
    obs(i, 3) = 5 + 7 * rand();
end
scenario.obstacles = obs;
end

