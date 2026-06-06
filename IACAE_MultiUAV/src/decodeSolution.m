function routes = decodeSolution(x, scenario)
n = scenario.nTasks;
k = scenario.nUav;
assignKeys = min(max(x(1:n), 0), 1);
orderKeys = min(max(x(n+1:2*n), 0), 1);

assignments = min(k, floor(assignKeys * k) + 1);
routes = cell(k, 1);
for u = 1:k
    taskIds = find(assignments == u);
    if isempty(taskIds)
        routes{u} = [];
    else
        [~, idx] = sort(orderKeys(taskIds), 'ascend');
        routes{u} = taskIds(idx)';
    end
end
end

