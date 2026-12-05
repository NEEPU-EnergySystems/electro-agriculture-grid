function ABL = ap_exp_ablation(C, D, P, SC, WMs, critics)
%AP_EXP_ABLATION Planning schemes S0–S6, all run in closed loop on the exact model
exact = struct('guar', 'exact', 'coord', 'coordinated');
mkPlan = @(wm) struct('guar', 'wm', 'coord', 'coordinated', 'WM', wm);
nSd = min(numel(critics), numel(WMs));
Cq = C;  Cq.verbose = false;
ABL.name = {};  ABL.res = {};  ABL.metrics = {};  ABL.time = [];  ABL.seedM = {};
learned = {'S0_proposed', 'S1_world_model_without_duals', 'S2_linear_surrogate', 'S4_myopic_planning', 'S5_no_coordination', 'S6_equal_allocation'};
for q = 1:numel(learned)
    Ms = cell(1, nSd);  tq = 0;
    for s = 1:nSd
        pol = struct('type','rl','critic',critics{s},'explore',0);
        switch q
            case 1; pl = mkPlan(WMs(s).dual);
            case 2; pl = mkPlan(WMs(s).plain);
            case 3; pl = mkPlan(WMs(s).linear);
            case 4; pol = struct('type','myopic','explore',0);  pl = mkPlan(WMs(s).dual);
            case 5; pl = mkPlan(WMs(s).dual);  pl.coord = 'none';
            case 6; pl = mkPlan(WMs(s).dual);  pl.coord = 'equal';
        end
        fprintf('  Scheme %s (seed %d/%d)...\n', learned{q}, s, nSd);
        tt = tic;
        rng(C.seed + 707 + 1000*s);
        X = ap_run_trajectory(Cq, D, P, SC, exact, pol, pl);
        tq = tq + toc(tt);
        Ms{s} = ap_traj_metrics(C, D, X);
        if s == 1; X1 = X; end
    end
    ABL.name{end+1} = learned{q};  ABL.res{end+1} = X1;  ABL.metrics{end+1} = Ms{1};
    ABL.seedM{end+1} = Ms;  ABL.time(end+1) = tq/nSd;
end
fprintf('  Scheme S3_cost_rule_siting ...\n');
tt = tic;
X = ap_run_trajectory(Cq, D, P, SC, exact, struct('type','rule'), []);
ABL.name{end+1} = 'S3_cost_rule_siting';  ABL.res{end+1} = X;  ABL.metrics{end+1} = ap_traj_metrics(C, D, X);
ABL.seedM{end+1} = {ABL.metrics{end}};  ABL.time(end+1) = toc(tt);
[~, o] = sort(cellfun(@(s) s(1:2), ABL.name, 'UniformOutput', false));
ABL.name = ABL.name(o);  ABL.res = ABL.res(o);  ABL.metrics = ABL.metrics(o);
ABL.seedM = ABL.seedM(o);  ABL.time = ABL.time(o);
rows = cell(numel(ABL.name), 18);
ctrl = @(m) m.deficit + m.subsidy + m.support + m.strand;
M0 = ABL.seedM{1};
for i = 1:numel(ABL.name)
    Ms = ABL.seedM{i};
    tc = cellfun(@(m) m.totalCost, Ms);  fg = cellfun(@(m) m.firmGWyr, Ms);  cc = cellfun(ctrl, Ms);
    m = ABL.metrics{i};
    n = min(numel(Ms), numel(M0));
    if numel(Ms) > 1
        d  = cellfun(@(m) m.totalCost, Ms(1:n)) - cellfun(@(m) m.totalCost, M0(1:n));
        dc = cellfun(ctrl, Ms(1:n)) - cellfun(ctrl, M0(1:n));
    else
        d  = tc - mean(cellfun(@(m) m.totalCost, M0));  dc = cc - mean(cellfun(ctrl, M0));
    end
    rows(i,:) = {ABL.name{i}, mean(tc), std(tc), mean(cc), mean(fg), m.deficit, m.subsidy, m.support, ...
                 m.retain(1), m.Cme(1), m.dFloc(1), m.mutual(1), mean(d), std(d), mean(dc), sum(dc > 0), numel(Ms), ABL.time(i)/60};
end
ABL.table = cell2table(rows, 'VariableNames', {'scheme','totalCost','totalCostSd','ctrlCost','firmGWyr','deficitCost', ...
    'subsidyCost','supportCost','retainCN','CmeCN','dFlocCN','mutualCN','dTotalVsS0','dTotalSd','dCtrlVsS0','seedsS0Better','nSeeds','minutes'});
writetable(ABL.table, fullfile(C.outDir, 'ablation.csv'), 'Encoding', 'UTF-8');
disp(ABL.table);
fprintf('  Controllable cost relative to S0 (paired difference, 1e8 CNY):\n');
for i = 2:numel(ABL.name)
    r = ABL.table(i,:);
    fprintf('    %-18s %+9.1f (%+.1f%%), seeds where S0 is better %d/%d\n', r.scheme{1}, r.dCtrlVsS0, ...
        100*r.dCtrlVsS0/max(ABL.table.ctrlCost(1), 1), r.seedsS0Better, r.nSeeds);
end
end
