function [best, history] = runOptimizer(name, scenario, opts)
name = upper(name);
switch name
    case 'IACAE'
        [best, history] = iacaeOptimize(scenario, opts, 'full');
    case 'CCEA_AE'
        [best, history] = iacaeOptimize(scenario, opts, 'staticschedule');
    case 'HCRS_AE'
        [best, history] = iacaeOptimize(scenario, opts, 'hcrs');
    case 'AE'
        [best, history] = genericOptimizer('AE', scenario, opts);
    case {'ACO', 'IACO_2OPT', 'GA', 'PSO', 'DE', 'GWO', 'IGWO_OBL', 'WOA', 'CPO', 'DBO'}
        [best, history] = genericOptimizer(name, scenario, opts);
    otherwise
        error('Unknown optimizer: %s', name);
end
end
