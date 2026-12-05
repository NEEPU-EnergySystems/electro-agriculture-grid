function FT = ap_exp_factorial(C, D, P, WM)
%AP_EXP_FACTORIAL Full-factorial scan (world model, cross-regional coordination, cost-rule siting)
lv.path    = {'gradual','fast','pulse','market'};
lv.protect = {0, 1, 2};
lv.cluster = {'both','farm','remote','demand'};
lv.demand  = {'low','mid','high'};
lv.tech    = {'pess','base','opt'};
lv.grid    = {'base','fastRE'};
lv.wshift  = {0, 7};
lv.climate = {'hist','warm','hot'};
lv.behav   = {true, false};
lv.water   = {1.0, 0.8};
dims = [numel(lv.path) numel(lv.protect) numel(lv.cluster) numel(lv.demand) ...
        numel(lv.tech) numel(lv.grid) numel(lv.wshift) numel(lv.climate) numel(lv.behav) numel(lv.water)];
nAll = prod(dims);
rng(C.seed + 404);
if isfinite(C.exp.factorialN) && C.exp.factorialN < nAll
    pick = sort(randperm(nAll, C.exp.factorialN));
else
    pick = 1:nAll;
end
planOpt = struct('guar', 'wm', 'coord', 'coordinated', 'WM', WM);
Cq = C;  Cq.verbose = false;
rows = cell(numel(pick), 28);
tt = tic;
for i = 1:numel(pick)
    sub = cell(1,10);
    [sub{:}] = ind2sub(dims, pick(i));
    SC = ap_make_scen(C, D, sprintf('F%04d', pick(i)), 'factorial', ...
        'path', lv.path{sub{1}}, 'protect', lv.protect{sub{2}}, 'cluster', lv.cluster{sub{3}}, ...
        'demand', lv.demand{sub{4}}, 'tech', lv.tech{sub{5}}, 'gridPath', lv.grid{sub{6}}, ...
        'weatherShift', lv.wshift{sub{7}}, 'climate', lv.climate{sub{8}}, 'behavior', lv.behav{sub{9}}, ...
        'waterCap', lv.water{sub{10}});
    X = ap_run_trajectory(Cq, D, P, SC, planOpt, struct('type','rule'), []);
    m = ap_traj_metrics(C, D, X);
    rows(i,:) = {pick(i), lv.path{sub{1}}, lv.protect{sub{2}}, lv.cluster{sub{3}}, lv.demand{sub{4}}, ...
                 lv.tech{sub{5}}, lv.grid{sub{6}}, lv.wshift{sub{7}}, m.totalCost, m.dFnat(1), m.dFloc(1), ...
                 m.mutual(1), m.cover(1), m.retain(1), m.Cme(1), m.dF(1), m.subsidy, m.foodSelfMin(1), ...
                 m.energyGapMax(1), m.regime{1}, m.regime{2}, m.dFloc(2), lv.climate{sub{8}}, ...
                 lv.behav{sub{9}}, lv.water{sub{10}}, m.summerBind(1), m.areaVol(1), m.waterCutMax(1)};
    if mod(i, 20) == 0
        fprintf('  Factorial %d/%d, %.1f min elapsed\n', i, numel(pick), toc(tt)/60);
    end
end
FT = cell2table(rows, 'VariableNames', {'id','path','protect','cluster','demand','tech','grid','wshift', ...
    'totalCost','dFnatCN','dFlocCN','mutualCN','coverCN','retainCN','CmeCN','dFCN','subsidy', ...
    'foodSelfMinCN','energyGapMaxCN','regimeCN','regimeUS','dFlocUS','climate','behavior','waterCap', ...
    'summerBindCN','areaVolCN','waterCutCN'});
writetable(FT, fullfile(C.outDir, 'factorial_wm.csv'), 'Encoding', 'UTF-8');
fprintf('  Factorial scan done: %d cases\n', height(FT));
P0 = unique(FT.path, 'stable');
for k = 1:numel(P0)
    q = FT(strcmp(FT.path, P0{k}), :);
    fprintf('    %-8s local dF median %.2f%%  national dF median %.2f%%  mutual %.0f%%  competition %.0f%%\n', ...
        P0{k}, 100*median(q.dFlocCN), 100*median(q.dFnatCN), ...
        100*mean(strcmp(q.regimeCN, 'Mutual backing')), 100*mean(strcmp(q.regimeCN, 'Competition-dominated')));
end
end
