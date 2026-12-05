function WIN = ap_exp_window(C, D, P, RES0)
%AP_EXP_WINDOW Share–speed scan (exact model): responsibility share x year the share is reached
if strcmp(C.runMode, 'quick')
    shares = [0.05 0.15 0.30];         ry = [2030 2034];
else
    shares = [0.03 0.05 0.10 0.15 0.20 0.30 0.40 0.50];  ry = [2030 2034 2042 2050];
end
[sg, rg] = ndgrid(shares, ry);  sg = sg(:);  rg = rg(:);  nG = numel(sg);
ryP = ry(ry <= 2042);  nP = numel(ryP);  n = nG + nP;
SCw = repmat(ap_make_scen(C, D, 'W0', 'scan', 'path', 'fast', 'target', sg(1), 'reachYear', rg(1)), n, 1);
for i = 1:nG
    SCw(i) = ap_make_scen(C, D, sprintf('W%02d_share%.0f%%_reached%d', i, 100*sg(i), rg(i)), 'share-speed scan', ...
        'path', 'fast', 'target', sg(i), 'reachYear', rg(i));
end
for i = 1:nP
    SCw(nG+i) = ap_make_scen(C, D, sprintf('P%02d_share15%%_reached%d_retreat', i, ryP(i)), 'retreat test', ...
        'path', 'pulse', 'target', 0.15, 'reachYear', ryP(i), 'retreatTo', 0.2);
end
fck = fullfile(C.outDir, 'ckpt_window.mat');
if C.resume && exist(fck, 'file') && ap_ck_ok(fck, C)
    L = load(fck);  out = L.out;  fprintf('  Loaded %s\n', fck);
else
    exact = struct('guar', 'exact', 'coord', 'coordinated');
    Cq = C;  Cq.verbose = false;
    out = ap_par_map(C, @(i) ap_win_metrics(C, D, ap_run_trajectory(Cq, D, P, SCw(i), exact, struct('type','rule'), [])), ...
        n, 'share-speed scan');
    modelVer = C.modelVer;   %#ok<NASGU>
    save(fck, 'out', 'modelVer');
end
yrs = C.years;  T = numel(yrs);
rows = cell(nG, 18);  ser = cell(n*T, 9);  q = 0;
for i = 1:n
    m = out{i};
    if i <= nG
    rows(i,:) = {SCw(i).name, sg(i), rg(i), m.CmeMax, m.tCmeMax, m.CmeEnd, m.jointEMean, m.jointMMean, ...
        m.retainEnd, m.dFnatEnd, m.dFlocEnd, m.nodeArtMax, m.nodeReinfEnd, m.nodeReinfNbEnd, ...
        m.ratioEnd, m.cost, m.dFtopAbs, m.CmeTopAbs};
    end
    for t = 1:T
        q = q + 1;
        ser(q,:) = {SCw(i).name, SCw(i).target, SCw(i).reachYear, yrs(t), m.CmeS(t), m.dFS(t), m.retS(t), m.jointES(t), m.nodeArtS(t)};
    end
end
WIN.table = cell2table(rows, 'VariableNames', {'scenario','share','reachYear','CmeMaxMW','yearCmeMax','CmeEndMW', ...
    'jointEMean','jointMMean','retainEnd','dFnatEnd','dFprovMaxEnd','nodeArtMax','nodeReinfEndMW','nodeReinfNbEndMW', ...
    'CmeOverDF','discCost','dFtopMW','CmeTopMW'});
WIN.series = cell2table(ser, 'VariableNames', {'scenario','share','reachYear','year','CmeMW','dFMW','retain','jointE','nodeArt'});
WIN.shares = shares;  WIN.ry = ry;
pr = cell(nP, 7);
for i = 1:nP
    m = out{nG+i};  jr = max(1, T-4):T;
    kRef = find(abs(sg - min(shares)) < 1e-9 & rg == ryP(i), 1);
    mr = out{kRef};
    rJ = mean(m.jointES(jr))/max(mean(mr.jointES(jr)), 1e-9);
    rR = mean(m.retS(jr))/max(mean(mr.retS(jr)), 1e-9);
    pr(i,:) = {SCw(nG+i).name, ryP(i), ryP(i) - C.years(1), mean(m.jointES(jr)), mean(mr.jointES(jr)), rJ, rR};
end
WIN.pulse = cell2table(pr, 'VariableNames', {'scenario','reachYear','transferYears','jointEPulse','jointERef','jointRatio','retainRatio'});
writetable(WIN.pulse, fullfile(C.outDir, 'window_pulse.csv'), 'Encoding', 'UTF-8');
fprintf('  Reversibility of retreat (15%% to 3%%, relative to a steady %.0f%%):\n', 100*min(shares));
for i = 1:nP
    fprintf('    reached %d (transfer over %2d yr): takeover after retreat %5.1f%% of reference, processing %5.1f%% of reference\n', ...
        ryP(i), WIN.pulse.transferYears(i), 100*WIN.pulse.jointRatio(i), 100*WIN.pulse.retainRatio(i));
end
writetable(WIN.table,  fullfile(C.outDir, 'window_scan.csv'), 'Encoding', 'UTF-8');
writetable(WIN.series, fullfile(C.outDir, 'window_series.csv'), 'Encoding', 'UTF-8');
fprintf('  Share-speed scan (China): mean takeover as share of required firm capacity (%%)\n');
fprintf('    %-12s', 'year reached');  fprintf('%7.0f%%', 100*shares);  fprintf('\n');
for j = 1:numel(ry)
    v = WIN.table.jointEMean(WIN.table.reachYear == ry(j));
    fprintf('    %-12d', ry(j));  fprintf('%8.3f', 100*v);
    [~, im] = max(v);
    fprintf('   peak share %.0f%%', 100*shares(im));
    if im < numel(shares) && v(end) < 0.9*max(v); fprintf(' (falls by %.0f%% at higher shares)', 100*(1 - v(end)/max(max(v),1e-12))); end
    k1 = find(WIN.table.reachYear == ry(j) & WIN.table.dFnatEnd >= 0.01, 1);
    if isempty(k1); fprintf(', national impact below 1%% in the scanned range'); else; fprintf(', share at which national impact reaches 1%% %.0f%%', 100*WIN.table.share(k1)); end
    fprintf('\n');
end
fprintf('  Three-level impact (2050, reached %d): share  national dF/peak  max provincial  node park load/node peak  node reinforcement MW (no takeover)\n', ry(min(2,end)));
sel = find(WIN.table.reachYear == ry(min(2,end)));
for k = sel(:)'
    r = WIN.table(k,:);
    fprintf('    %5.0f%%   %7.3f%%   %7.2f%%   %7.1f%%   %8.0f（%.0f）\n', 100*r.share, 100*r.dFnatEnd, 100*r.dFprovMaxEnd, ...
        100*r.nodeArtMax, r.nodeReinfEndMW, r.nodeReinfNbEndMW);
end
WIN.base = ap_win_metrics(C, D, RES0);
end

function m = ap_win_metrics(C, D, X)
%AP_WIN_METRICS Trajectory metrics for the scan (China)
ic = D.country == 1;  T = numel(C.years);
CmeS = sum(X.Cme(ic,:), 1);  dFS = sum(X.dF(ic,:), 1);
F0S  = sum(max(X.F0(ic,:), 0), 1);  pk = sum(X.peak(ic,:), 1);
retS = sum(X.procActive(ic,:) + X.procIdle(ic,:), 1)/max(sum(X.procActive(ic,1)), 1);
CemS = sum(X.Cem(ic,:), 1);  demQ = sum(X.dem(ic,:), 1)*1000/4;
m.CmeS = CmeS;  m.dFS = dFS;  m.retS = retS;
m.jointES = CmeS./max(F0S, 1);
m.nodeArtS = max(X.nodeArt(ic,:), [], 1);
[m.CmeMax, j] = max(CmeS);  m.tCmeMax = C.years(j);
m.CmeEnd = CmeS(T);
m.jointEMean = mean(m.jointES);
m.jointMMean = mean(min(CemS./max(demQ, 1), 1));
m.retainEnd = retS(T);
m.dFnatEnd = dFS(T)/max(pk(T), 1);
m.dFlocEnd = max(X.dF(ic,T)./max(X.peak(ic,T), 1));
m.nodeArtMax = max(X.nodeArt(ic,T));
m.nodeReinfEnd = sum(X.nodeReinf(ic,T), 'omitnan');
m.nodeReinfNbEnd = sum(X.nodeReinfNb(ic,T), 'omitnan');
m.ratioEnd = CmeS(T)/max(dFS(T), 1);
[~, rt] = max(X.Ks(:,T).*ic);
m.dFtopAbs = X.dF(rt,T);  m.CmeTopAbs = X.Cme(rt,T);
m.cost = X.totalCost;
m.nodeArtS(~isfinite(m.nodeArtS)) = 0;
end
