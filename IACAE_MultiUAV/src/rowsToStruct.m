function s = rowsToStruct(rows, names)
if isempty(rows)
    s = struct();
    return;
end
for i = 1:size(rows, 1)
    for j = 1:numel(names)
        s(i).(names{j}) = rows{i, j}; %#ok<AGROW>
    end
end
end

