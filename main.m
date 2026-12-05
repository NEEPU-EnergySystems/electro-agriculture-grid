%% ========================================================================
%  Photosynthetic and electro-agriculture: co-evolution of food security and grid evolution
%  Main script: runs all experiments step by step
%  Usage: open MATLAB in this folder and run main
%  Requires the Optimization Toolbox (linprog); the Parallel Computing Toolbox is optional
%  Run mode: C.runMode in config/ap_config.m, 'quick' (code check) or 'full' (article results)
%  ========================================================================
clear; clc; close all;
rootDir = fileparts(mfilename('fullpath'));
addpath(genpath(rootDir));
tAll = tic;
fprintf('============================================================\n');
fprintf('  Photosynthetic and electro-agriculture: food security and grid evolution\n');
fprintf('============================================================\n');

%% STEP 1  Global configuration
fprintf('\n[STEP 1] Global configuration...\n');
C = ap_config(rootDir);
rng(C.seed);
fprintf('  Run mode %s; years %d-%d; long event %d h; typical week %d h\n', ...
    C.runMode, C.years(1), C.years(end), C.eventH, C.typH);
diary off;  logFile = fullfile(C.outDir, sprintf('run_log_%s_%s.txt', C.runMode, datestr(now, 'yyyymmdd_HHMM')));
diary(logFile);  fprintf('  Run log: %s\n', logFile);
C = ap_pool(C);

%% STEP 2  Regional data
fprintf('\n[STEP 2] Regional data...\n');
D = ap_load_data(C);
fprintf('  %d regions (China %d, United States %d), %d weather years\n', ...
    D.R, sum(D.country==1), sum(D.country==2), D.Wy);
if D.isDemo
    fprintf('  Note: test data in use; results are for code checks only.\n');
end

%% STEP 3  Parameter library and learning of planting responses
fprintf('\n[STEP 3] Parameter library and planting responses...\n');
P = ap_params(C, D);
[P, agriFit] = ap_fit_agri_response(C, D, P);
A26 = ap_art_energy(P.art, 2026);
fprintf('  Electro-agriculture: methanol %.3f t/t, CO2 %.3f t/t, H2 %.1f kg/t; electricity in 2026 %.2f MWh/t\n', ...
    P.art.mMeOH/P.art.Y, P.art.mMeOH/P.art.Y*P.art.mCO2perMeOH, ...
    P.art.mMeOH/P.art.Y*P.art.mH2perMeOH*1000, A26.eUnit);

%% STEP 4  Historical back-test (2010–2024): calibration and out-of-sample test of planting behaviour
fprintf('\n[STEP 4] Historical back-test and calibration...\n');
[P, BT] = ap_backtest(C, D, P);

%% STEP 5  Cost decomposition of electro-agriculture and pilot calibration
fprintf('\n[STEP 5] Cost decomposition of electro-agriculture...\n');
costTab = ap_cost_check(C, P);

%% STEP 6  Core pathways
fprintf('\n[STEP 6] Core pathways...\n');
SC = ap_scenarios(C, D);
for k = 1:numel(SC); fprintf('  %-26s %s\n', SC(k).name, SC(k).desc); end

%% STEP 7  Co-evolution of core pathways (exact grid model with cross-regional coordination)
fprintf('\n[STEP 7] Co-evolution of core pathways (exact model)...\n');
fck = fullfile(C.outDir, 'ckpt_core.mat');
useCk = false;
if C.resume && exist(fck, 'file')
    L = load(fck);
    useCk = isfield(L, 'scNames') && isequal(L.scNames, {SC.name}) && isfield(L, 'modelVer') && strcmp(L.modelVer, C.modelVer);   % Recompute when the pathway set or model version changes
    if useCk; RES = L.RES;  fprintf('  Loaded %s\n', fck); else; fprintf('  Checkpoint pathways differ from current pathways; recomputing\n'); end
end
if ~useCk
    exact = struct('guar', 'exact', 'coord', 'coordinated');
    if C.useParallel
        Cq = C;  Cq.verbose = false;   % Report each pathway after it finishes when running in parallel
        RES = ap_par_map(C, @(k) ap_run_trajectory(Cq, D, P, SC(k), exact, struct('type','rule'), []), numel(SC), 'core pathways');
    else
        RES = cell(numel(SC),1);
        for k = 1:numel(SC)
            fprintf('\n[STEP 7.%d] Pathway %s ...\n', k, SC(k).name);
            tk = tic;
            RES{k} = ap_run_trajectory(C, D, P, SC(k), exact, struct('type','rule'), []);
            fprintf('  Done in %.1f min\n', toc(tk)/60);
        end
    end
    scNames = {SC.name};  modelVer = C.modelVer;  save(fck, 'RES', 'scNames', 'modelVer', '-v7.3');
end

%% STEP 8  Summary of indicators and checks of findings
fprintf('\n[STEP 8] Summary of indicators...\n');
SUM = ap_summarize(C, D, P, RES, SC);

%% STEP 9  Weather ensemble (several weather sequences per core pathway, exact model)
fprintf('\n[STEP 9] Weather ensemble (%d sequences per pathway)...\n', C.wx.nEns + 1);
ENS = ap_exp_weather_ens(C, D, P, SC, RES);

%% STEP 10 Four supply–demand states (rapid pathway)
fprintf('\n[STEP 10] Four supply-demand states...\n');
k2 = find(strcmp({SC.name}, 'S02_rapid_protection'), 1);
T4 = ap_exp_fourstates(C, D, P, SC(k2), RES{k2});
fprintf('\n[STEP 10] Event duration, stock and load-range test...\n');
DU = ap_exp_duration(C, D, P, SC(k2), RES{k2});

%% STEP 11 Share–speed scan (exact model): grid impact at node, provincial/state and national level
fprintf('\n[STEP 11] Share-speed scan...\n');
WIN = ap_exp_window(C, D, P, RES{find(strcmp({SC.name}, 'S00_no_electro'), 1)});

%% STEP 12 Summary checks of the main findings
fprintf('\n[STEP 12] Summary checks of findings...\n');
F7 = ap_findings7(C, D, P, SC, RES, ENS, WIN, DU);

%% STEP 13 Training samples of the world model (exact LP, winter and summer events)
fprintf('\n[STEP 13] World-model training samples (%d)...\n', C.wm.nSamples);
SM = ap_wm_sample(C, D, P, C.wm.nSamples);

%% STEP 14 Training of the world model: dual-constrained, unconstrained and linear (several seeds)
fprintf('\n[STEP 14] Training the world model (%d seeds)...\n', C.nSeeds);
fwm = fullfile(C.outDir, 'ckpt_wm.mat');
if C.resume && exist(fwm, 'file')
    load(fwm, 'WMs', 'WMrep');  fprintf('  Loaded %s\n', fwm);
else
    for s = 1:C.nSeeds
        fprintf('  Seed %d/%d\n', s, C.nSeeds);
        [WMs(s).dual,   WMrep(s).dual]   = ap_wm_train(C, SM, 'dual',   s - 1);   %#ok<SAGROW>
        [WMs(s).plain,  WMrep(s).plain]  = ap_wm_train(C, SM, 'plain',  s - 1);   %#ok<SAGROW>
        [WMs(s).linear, WMrep(s).linear] = ap_wm_train(C, SM, 'linear', s - 1);   %#ok<SAGROW>
    end
    save(fwm, 'WMs', 'WMrep');
end
eF = @(f) arrayfun(@(r) r.(f).maeF, WMrep);  eS = @(f) arrayfun(@(r) r.(f).maeSigma, WMrep);
fprintf('  Validation error of required firm capacity (share of peak, mean +/- s.d.): dual %.2f+/-%.2f%%, no dual %.2f+/-%.2f%%, linear %.2f+/-%.2f%%\n', ...
    100*mean(eF('dual')), 100*std(eF('dual')), 100*mean(eF('plain')), 100*std(eF('plain')), ...
    100*mean(eF('linear')), 100*std(eF('linear')));
fprintf('  Validation error of takeover slope (MW per kt/yr): dual %.3f+/-%.3f, no dual %.3f+/-%.3f, linear %.3f+/-%.3f\n', ...
    mean(eS('dual')), std(eS('dual')), mean(eS('plain')), std(eS('plain')), mean(eS('linear')), std(eS('linear')));

%% STEP 15 Temporal-difference value learning and cross-entropy policy improvement (several seeds)
fprintf('\n[STEP 15] TD value learning and cross-entropy policy improvement (%d seeds)...\n', C.nSeedsRL);
frl = fullfile(C.outDir, 'ckpt_rl.mat');
if C.resume && exist(frl, 'file')
    load(frl, 'critics', 'rlHist');  fprintf('  Loaded %s\n', frl);
else
    critics = cell(1, C.nSeedsRL);  rlHist = cell(1, C.nSeedsRL);
    for s = 1:C.nSeedsRL
        planOpt = struct('guar', 'wm', 'coord', 'coordinated', 'WM', WMs(s).dual);
        fprintf('  Seed %d/%d\n', s, C.nSeedsRL);
        [critics{s}, rlHist{s}] = ap_rl_train(C, D, P, SC(k2), planOpt, s - 1);
    end
    save(frl, 'critics', 'rlHist');
end

%% STEP 16 Planning schemes S0–S6 (closed loop on the exact model, several seeds for learned schemes)
fprintf('\n[STEP 16] Planning schemes S0-S6...\n');
fab = fullfile(C.outDir, 'ckpt_ablation.mat');
if C.resume && exist(fab, 'file')
    load(fab, 'ABL');  fprintf('  Loaded %s\n', fab);
else
    ABL = ap_exp_ablation(C, D, P, SC(k2), WMs(1:C.nSeedsRL), critics);
    save(fab, 'ABL', '-v7.3');
end

%% STEP 17 Full-factorial scan with the world model and verification with the exact model
fprintf('\n[STEP 17] Full-factorial scan and verification...\n');
fft = fullfile(C.outDir, 'ckpt_factorial.mat');
if C.resume && exist(fft, 'file')
    load(fft, 'FT', 'VT');  fprintf('  Loaded %s\n', fft);
else
    FT = ap_exp_factorial(C, D, P, WMs(1).dual);
    VT = ap_exp_verify(C, D, P, FT);
    save(fft, 'FT', 'VT');
end

%% STEP 18 Global sensitivity analysis and relationship regimes
fprintf('\n[STEP 18] Global sensitivity and regimes...\n');
fgs = fullfile(C.outDir, 'ckpt_gsa.mat');
if C.resume && exist(fgs, 'file')
    load(fgs, 'GSA');  fprintf('  Loaded %s\n', fgs);
else
    GSA = ap_exp_gsa(C, D, P, WMs(1).dual);
    save(fgs, 'GSA');
end

%% STEP 19 Figures
fprintf('\n[STEP 19] Figures...\n');
ap_plot_all(C, D, P, SC, RES, SUM, costTab, T4, WMrep, ABL, FT, GSA, ENS, BT, DU, WIN);
fprintf('  Figures saved to %s\n', C.figDir);

%% STEP 20 Save all results
fprintf('\n[STEP 20] Saving results...\n');
save(fullfile(C.outDir, 'results_all.mat'), 'C', 'D', 'P', 'SC', 'RES', 'SUM', 'costTab', 'T4', ...
     'WMrep', 'ABL', 'FT', 'VT', 'GSA', 'ENS', 'BT', 'agriFit', 'rlHist', 'WIN', 'F7', 'DU', '-v7.3');
fprintf('\nAll done in %.1f min.\n', toc(tAll)/60);
diary off;
