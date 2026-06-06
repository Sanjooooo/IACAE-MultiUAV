function opts = defaultOptions()
opts.popSize = 50;
opts.maxIter = 150;
opts.runs = 20;
opts.verbose = false;
opts.lower = 0;
opts.upper = 1;
opts.interactionThreshold = 0.08;
opts.schedulePeriod = 5;
opts.exchangeRate = 0.25;
opts.ucbC = 0.7;
opts.alphaStep = 0.45;
opts.mutationRate = 0.12;
opts.conflictWeightBoost = 1.4;
end

