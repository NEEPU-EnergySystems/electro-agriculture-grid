function C = ap_config(rootDir)
%AP_CONFIG Global configuration
C.rootDir  = rootDir;
C.dataDir  = fullfile(rootDir, 'data');
C.outDir   = fullfile(rootDir, 'results');
C.figDir   = fullfile(C.outDir, 'figs');
if ~exist(C.outDir, 'dir'); mkdir(C.outDir); end
if ~exist(C.figDir, 'dir'); mkdir(C.figDir); end

%% Run mode: 'quick' checks the code (about 20–30 min on 8 cores), 'full' gives the article results (about 3–4 h on 8 cores)
C.runMode  = 'full';
C.modelVer = '2.1';   % Model version: core pathways are recomputed when checkpoints have another version
C.useParallel = true;   % Run pathways and weather members in parallel (Parallel Computing Toolbox; serial fallback)
C.nWorkers    = 8;   % Number of parallel workers
C.poolType    = 'Processes';   % Linear programmes run in parallel only in process pools
C.resume   = true;   % Reuse saved results of completed steps (resume after interruption)

C.years    = 2026:2050;   % Years of co-evolution
C.T        = numel(C.years);
C.fx       = 7.2;   % CNY per US dollar
C.rDisc    = 0.08;   % Discount rate
C.eventH   = 336;   % Long adequacy event (two weeks of low wind–solar output and cold-wave load)
C.typH     = 168;   % Typical week
C.quarterWeeks = 13;   % Window of crop-shortfall backing (one quarter)
C.seed     = 20261127;
C.lpOpt    = optimoptions('linprog', 'Algorithm', 'dual-simplex', 'Display', 'none');
C.verbose  = true;
C.calibFirm0 = true;   % Base-year adequacy calibration: firm capacity topped up to meet the adequacy criterion (reported separately)

%% World model
C.wm.nSamples  = 1500;   % Number of exact LP samples
C.wm.hidden    = [64 64];
C.wm.epochs    = 400;
C.wm.batch     = 128;
C.wm.lr        = 1e-3;
C.wm.lambdaDual = 0.5;   % Weight of the dual-consistency loss
C.wm.delta     = 0.05;   % Finite-difference step in standardized space
C.wm.valFrac   = 0.15;
C.wm.ridge     = 1e-3;   % Ridge coefficient of the linear surrogate

%% Learning-based planning (LSTD value function and cross-entropy planning)
C.rl.rounds    = 2;   % Policy evaluation–improvement rounds
C.rl.episodes  = 4;   % World-model rollouts per round
C.rl.pop       = 24;   % Number of cross-entropy candidates
C.rl.elite     = 6;
C.rl.iters     = 3;
C.rl.gamma     = 1/(1 + C.rDisc);
C.rl.reg       = 1e-3;
C.rl.sigma0    = 1.0;
C.rl.explore   = 0.3;
C.rl.supportMax = 300;   % Upper bound of the processing retention subsidy (CNY per t maize)
C.rl.horizon   = 3;   % Rollout horizon of cross-entropy planning (covers the construction lag of electro-agriculture)

%% Cross-regional coordination
C.coord.maxIter = 8;
C.coord.tol     = 0.001;

%% Weather ensemble and random seeds
C.wx.nEns      = 9;   % Additional weather sequences per core pathway (10 sequences including the core one)
C.nSeeds       = 5;   % Random seeds for world-model training
C.nSeedsRL     = 3;   % Random seeds for learning and planning-scheme comparison

%% Experiments
C.exp.snapYears   = [2030 2035 2040 2045 2050];
C.exp.factorialN  = 400;   % Factorial samples evaluated with the world model (Inf for all)
C.exp.verifyN     = 6;   % Factorial results verified with the exact model
C.exp.gsaN        = 300;   % Latin hypercube samples for global sensitivity

if strcmp(C.runMode, 'quick')
    C.years = 2026:2044;  C.T = numel(C.years);   % Covers several years after the surge and retreat (2036–2040)
    C.wm.nSamples = 200;  C.wm.epochs = 120;
    C.rl.rounds = 1;  C.rl.episodes = 1;  C.rl.pop = 8;  C.rl.iters = 1;
    C.exp.snapYears = [2030 2035 2040];
    C.exp.factorialN = 12;  C.exp.verifyN = 1;  C.exp.gsaN = 20;
    C.wx.nEns = 1;  C.nSeeds = 2;  C.nSeedsRL = 1;
    C.coord.maxIter = 5;  C.rl.horizon = 2;
end
end
