function VT = ap_exp_verify(C, D, P, FT)
%AP_EXP_VERIFY Verify representative factorial cases on the exact model (chosen by cost quantiles)
n = min(C.exp.verifyN, height(FT));
ok = isfinite(FT.totalCost);  idxOk = find(ok);
if isempty(idxOk); fprintf('  No valid factorial cost; verification skipped\n'); VT = table(); return; end
n = min(n, numel(idxOk));
[~, o] = sort(FT.totalCost(idxOk));  o = idxOk(o);
pickRows = o(unique(round(linspace(1, numel(o), n))));
Cq = C;  Cq.verbose = false;
exact = struct('guar', 'exact', 'coord', 'coordinated');
rows = cell(numel(pickRows), 9);
for i = 1:numel(pickRows)
    f = FT(pickRows(i), :);
    SC = ap_make_scen(C, D, sprintf('V%04d', f.id), 'verification', 'path', f.path{1}, 'protect', f.protect, ...
        'cluster', f.cluster{1}, 'demand', f.demand{1}, 'tech', f.tech{1}, 'gridPath', f.grid{1}, ...
        'weatherShift', f.wshift, 'climate', f.climate{1}, 'behavior', f.behavior, 'waterCap', f.waterCap);
    fprintf('  Verifying case %d (%s/%s/%s)...\n', f.id, f.path{1}, f.cluster{1}, f.tech{1});
    X = ap_run_trajectory(Cq, D, P, SC, exact, struct('type','rule'), []);
    m = ap_traj_metrics(C, D, X);
    rows(i,:) = {f.id, f.totalCost, m.totalCost, f.dFlocCN, m.dFloc(1), f.CmeCN, m.Cme(1), ...
                 f.regimeCN{1}, m.regime{1}};
end
VT = cell2table(rows, 'VariableNames', {'id','costWM','costExact','dFlocWM','dFlocExact', ...
    'CmeWM','CmeExact','regimeWM','regimeExact'});
VT.costRelErr = abs(VT.costWM - VT.costExact)./max(abs(VT.costExact), 1e-9);
VT.regimeMatch = strcmp(VT.regimeWM, VT.regimeExact);
writetable(VT, fullfile(C.outDir, 'factorial_verify.csv'), 'Encoding', 'UTF-8');
fprintf('  World-model verification: mean relative cost error %.2f%%, regime agreement %.0f%%\n', ...
    100*mean(VT.costRelErr, 'omitnan'), 100*mean(VT.regimeMatch));
end
