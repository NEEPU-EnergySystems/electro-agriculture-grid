function F7 = ap_findings7(C, D, P, SC, RES, ENS, WIN, DU)
%AP_FINDINGS7 Summary checks of the main findings, written to findings7.csv
yrs = C.years;  T = numel(yrs);  yE = yrs(end);  ic = D.country == 1;
fk = @(n) find(strcmp({SC.name}, n), 1);
rows = {};
add = @(rows, k, item, v) [rows; {k, item, v}];
g = (1/(1 + C.rDisc)).^(0:T-1);
j35 = find(yrs >= min(2035, yE));  j40 = find(yrs >= min(2040, yE));
kB = fk('S02_rapid_protection');  kG = fk('S01_gradual_protection');  kNP = fk('S05_rapid_no_protection');

fprintf('\n------ Check 1: grid cost of electro-agriculture and agricultural takeover (China) ------\n');
for k = [kG kB]
    X = RES{k};
    for y = C.exp.snapYears
        j = find(yrs == y, 1);  if isempty(j); continue; end
        [~, rt] = max(X.Ks(:,j).*ic);
        avgL = X.elecArt(rt,j)/8760;
        fprintf('  %-16s %d %-6s average load %6.0f MW | firm increment with takeover %6.0f MW, without %6.0f MW (ratio %.1f) | prefectural reinforcement %5.0f / %5.0f MW | park load / prefectural peak %.0f%%\n', ...
            SC(k).name, y, D.name{rt}, avgL, X.dF(rt,j), X.dFnb(rt,j), X.dFnb(rt,j)/max(X.dF(rt,j), 1), ...
            X.nodeReinf(rt,j), X.nodeReinfNb(rt,j), 100*X.nodeArt(rt,j));
        rows = add(rows, '1', sprintf('%s_%d_firm_MW_with_takeover', SC(k).name, y), X.dF(rt,j));
        rows = add(rows, '1', sprintf('%s_%d_firm_MW_without_takeover', SC(k).name, y), X.dFnb(rt,j));
        rows = add(rows, '1', sprintf('%s_%d_average_load_MW', SC(k).name, y), avgL);
    end
end
if ~isempty(kB) && ~isempty(kNP)
    a = mean(sum(RES{kB}.dF(ic,j40), 1));  b = mean(sum(RES{kNP}.dF(ic,j40), 1));
    fprintf('  Same capacity with and without farm protection: firm increment %.0f MW vs %.0f MW (%+.1f%%)\n', a, b, 100*(a/max(b,1) - 1));
    rows = add(rows, '1', 'effect of protection on increment (%)', 100*(a/max(b,1) - 1));
end
fprintf('  Base-year adequacy calibration (same for all pathways): %d regions topped up, %.0f MW in total\n', sum(RES{kB}.firmCalib(:,1) > 0), sum(RES{kB}.firmCalib(:,1)));
X = RES{kB};  jL = T;
nat = sum(X.dF(ic,jL))/max(sum(X.peak(ic,jL)), 1);
[prov, rp] = max(X.dF(:,jL)./max(X.peak(:,jL), 1).*ic);
fprintf('  Spatial scale (%d): national %.3f%%, max provincial %.2f%% (%s), max park load / prefectural peak %.0f%%\n', ...
    yrs(jL), 100*nat, 100*prov, D.name{rp}, 100*max(X.nodeArt(ic,jL)));

X = RES{kB};  bo = sum(X.Bo(ic,j40), 'all', 'omitnan');  ba = sum(X.Bp(ic,j40) + X.Bi(ic,j40) + X.Bs(ic,j40), 'all', 'omitnan');
fprintf('  Delivery during events (%s, after %d): own stocks %.0f%%, agricultural takeover %.0f%%\n', SC(kB).name, yrs(j40(1)), ...
    100*bo/max(bo + ba, 1), 100*ba/max(bo + ba, 1));
rows = add(rows, '1', 'own-stock share of replacement delivery during events', bo/max(bo + ba, 1));
if nargin >= 8 && istable(DU) && height(DU) > 0
    q = DU(strcmp(DU.variant, 'base') & DU.country == 1, :);
    for d = unique(q.days)'
        z = q(q.days == d, :);
        sh = z.takeover./max(z.Fbare - z.F0, 1);
        fprintf('  Event %2d d: takeover median %6.0f MW (%4.1f%% of duty cap), positive in %3.0f%% of region-weather-year pairs\n', d, median(z.takeover), 100*median(sh), 100*mean(z.takeover > 1));
        rows = add(rows, '1', sprintf('duration_%02dd_takeover_median_MW', d), median(z.takeover));
        rows = add(rows, '1', sprintf('duration_%02dd_takeover_positive_share', d), mean(z.takeover > 1));
    end
    fprintf('  Theoretical critical duration (median of Chinese clusters): %.1f d\n', median(q.Tth, 'omitnan'));
    rows = add(rows, '1', 'theoretical critical duration (d)', median(q.Tth, 'omitnan'));
end

fprintf('\n------ Check 2: processing capacity substituting firm capacity (China, after %d, takeover regions) ------\n', yrs(j35(1)));
H = C.eventH;  yS = P.proc.yS;  cF = P.grid.cF(1);
for k = [kG kB]
    X = RES{k};
    bp = X.Bp(:,j35);  bt = X.Bp(:,j35) + X.Bi(:,j35) + X.Bs(:,j35);  cme = X.Cme(:,j35);
    bp(~isfinite(bp)) = 0;  bt(~isfinite(bt)) = 0;  cme(~isfinite(cme)) = 0;
    use = cme > 1 & bp > 1 & repmat(ic, 1, numel(j35));
    if ~any(use(:)); fprintf('  %s: no processing takeover\n', SC(k).name); continue; end
    cmeP  = cme(use).*bp(use)./max(bt(use), 1);
    capKt = bp(use)/1000/(H/8760);
    rate  = cmeP./max(capKt/10, 1e-9);
    hold  = capKt/yS*1000*P.proc.idleCost;
    Pi    = cmeP*cF./max(hold, 1);
    PiC   = cmeP*cF./max(capKt/yS*1000*P.proc.idleCostCons, 1);
    fprintf('  %-16s firm capacity substituted per 10 kt/yr processing: median %.1f MW (10%%-90%%: %.1f-%.1f); value/holding cost median %.0f (10th pct %.0f), ratio > 1 in %.0f%% of region-years\n', ...
        SC(k).name, median(rate), ap_q(rate,0.1), ap_q(rate,0.9), median(Pi), ap_q(Pi,0.1), 100*mean(Pi > 1));
    rows = add(rows, '2', [SC(k).name '_MW_per_10kt'], median(rate));
    rows = add(rows, '2', [SC(k).name '_value_cost_ratio'], median(Pi));
    rows = add(rows, '2', [SC(k).name '_share_ratio_above_1'], mean(Pi > 1));
    fprintf('  %-16s strict holding cost: value/holding cost median %.0f (10th pct %.0f), ratio > 1 in %.0f%% of region-years\n', ...
        SC(k).name, median(PiC), ap_q(PiC,0.1), 100*mean(PiC > 1));
    rows = add(rows, '2', [SC(k).name '_strict_value_cost_ratio'], median(PiC));
end
fprintf('  (holding cost %.0f CNY per t maize per yr; firm capacity %.0f x1e4 CNY per MW per yr)\n', P.proc.idleCost, cF/1e4);

fprintf('\n------ Check 3: direction of backing and co-location (China vs US) ------\n');
X = RES{kB};
for c = 1:2
    icc = D.country == c;
    Ks = X.Ks(:,T).*icc;
    if sum(Ks) <= 0; continue; end
    [~, rt] = max(Ks);
    mu = mean(X.mutual(rt,j40));  cv = mean(X.cover(rt,j40));
    spare = max((X.procActive(:,T) + X.procIdle(:,T))*yS*P.proc.uMax - X.qa(:,T), 0);
    loc = min(spare./max(X.qs(:,T), 1e-9), 1);  loc(X.qs(:,T) <= 1e-9) = 0;
    colo = sum(Ks.*loc)/sum(Ks);
    pw = (X.procActive(:,T) + X.procIdle(:,T)).*icc;  pw = pw/max(sum(pw), 1e-9);
    dist = sum(Ks.*(D.dist*pw))/sum(Ks);
    fprintf('  %s: largest cluster %s, %s (takeover share %.2f, cover share %.2f); local spare processing share %.2f, mean distance to processing %.0f km\n', ...
        ap_cn(c), D.name{rt}, ap_regime(mu, cv), mu, cv, colo, dist);
    rows = add(rows, '3', sprintf('country%d_colocation', c), colo);
    rows = add(rows, '3', sprintf('country%d_mean_distance_km', c), dist);
end
fprintf('  Firm increment under joint crop shortfall and grid stress: see STEP 10 and four_states.csv\n');

fprintf('\n------ Check 4: sources of takeover supply (China) ------\n');
for k = [kB fk('S06_rapid_within_belts') fk('S07_rapid_away_from_belts') fk('S25_rapid_consumption_siting')]
    X = RES{k};
    bp = sum(X.Bp(ic,j40), 'all', 'omitnan');  bi = sum(X.Bi(ic,j40), 'all', 'omitnan');  bs = sum(X.Bs(ic,j40), 'all', 'omitnan');
    tot = max(bp + bi + bs, 1);
    fprintf('  %-18s firm capacity saved by takeover %6.0f MW; sources: local processing %4.0f%%, stocks %4.0f%%, shipments %4.0f%%\n', ...
        SC(k).name, mean(sum(X.Cme(ic,j40), 1)), 100*bp/tot, 100*bi/tot, 100*bs/tot);
    rows = add(rows, '4', [SC(k).name '_cross_regional_share'], bs/tot);
    rows = add(rows, '4', [SC(k).name '_takeover_MW'], mean(sum(X.Cme(ic,j40), 1)));
end
fprintf('  (long event %d h; effect of coordination on cost: STEP 16, schemes S5 and S6)\n', C.eventH);

fprintf('\n------ Check 5: transfer history (China) ------\n');
k0 = fk('S00_no_electro');  kP = fk('S03_surge_retreat_protection');  kS = fk('S30_steady_low_share_protection');  kPn = fk('S31_surge_retreat_no_protection');
jp = find(yrs >= min(2042, yE));
lst = {k0, kS, kP, kPn};  M = nan(4, 5);
fprintf('  %-22s %11s %11s %12s %12s %12s\n', 'pathway (mean after retreat)', 'processing_kt', 'material_buffer_kt', 'firm_increment_MW', 'takeover_MW', 'discounted_cost_1e8CNY');
for i = 1:4
    if isempty(lst{i}); continue; end
    X = RES{lst{i}};
    M(i,:) = [mean(sum(X.procActive(ic,jp) + X.procIdle(ic,jp), 1)), mean(sum(X.matBuffer(ic,jp), 1)), ...
              mean(sum(X.dF(ic,jp), 1)), mean(sum(X.Cme(ic,jp), 1)), sum(X.cost(jp).*g(jp))];
    fprintf('  %-22s %11.0f %11.0f %12.0f %12.0f %12.0f\n', SC(lst{i}).name, M(i,:));
    rows = add(rows, '5', [SC(lst{i}).name '_processing_after_retreat'], M(i,1));
    rows = add(rows, '5', [SC(lst{i}).name '_takeover_after_retreat'], M(i,4));
end
if all(isfinite(M([1 3],1)))
    fprintf('  Retreat vs never transferred: processing %+.1f%%, material buffer %+.1f%%, firm increment %.0f MW, cost %+.1f%%\n', ...
        100*(M(3,1)/M(1,1) - 1), 100*(M(3,2)/max(M(1,2),1) - 1), M(3,3), 100*(M(3,5)/M(1,5) - 1));
end
if all(isfinite(M([2 3],4)))
    fprintf('  Same low share: takeover %.0f MW on the steady pathway, %.0f MW after surge and retreat\n', M(2,4), M(3,4));
end
if ~isempty(ENS) && isfield(ENS, 'series') && ~isempty(k0) && ~isempty(kP) && size(ENS.series,1) >= max(k0,kP)
    nE = size(ENS.series, 2);  cnt = 0;  ok = 0;
    for e = 1:nE
        s0 = ENS.series{k0,e};  sP = ENS.series{kP,e};
        if isempty(s0) || isempty(sP); continue; end
        ok = ok + 1;  cnt = cnt + (mean(sP.ret(1,jp)) < mean(s0.ret(1,jp)));
    end
    fprintf('  Weather ensemble: retreat leaves less processing than never transferred in %d/%d sequences\n', cnt, ok);
    rows = add(rows, '5', 'weather-sequence agreement share', cnt/max(ok,1));
end
if ~isempty(WIN) && isfield(WIN, 'table')
    Wt = WIN.table;
    fprintf('  Takeover against share (firm capacity saved as share of required, time mean):\n');
    for j = 1:numel(WIN.ry)
        sel = Wt.reachYear == WIN.ry(j);  v = Wt.jointEMean(sel);  s = Wt.share(sel);
        [vm, im] = max(v);
        fprintf('    reached %d: %s%%; peak at share %.0f%%%s\n', WIN.ry(j), mat2str(round(1000*v')/10), 100*s(im), ...
            ap_yn(im < numel(v) && v(end) < 0.9*vm, ', falling at higher shares', ''));
        rows = add(rows, '5', sprintf('reached_%d_peak_share', WIN.ry(j)), s(im));
    end
    if isfield(WIN, 'pulse')
        for i = 1:height(WIN.pulse)
            fprintf('    retreat after %2d-yr transfer: takeover %.0f%% and processing %.0f%% of the steady low share\n', ...
                WIN.pulse.transferYears(i), 100*WIN.pulse.jointRatio(i), 100*WIN.pulse.retainRatio(i));
            rows = add(rows, '5', sprintf('transfer_%dyr_reversible_share', WIN.pulse.transferYears(i)), WIN.pulse.jointRatio(i));
        end
    end
end

fprintf('\n------ Check 6: farm protection and park charges (China) ------\n');
kN = fk('S33_rapid_charges_no_protection');  kPr = fk('S34_rapid_charges_protection');  kT2 = fk('S35_rapid_charges_targeted');
lst = {kN, kPr, kT2};  lbl = {'no protection', 'farm protection', 'targeted retention subsidy'};  V = nan(3, 4);
for i = 1:3
    if isempty(lst{i}); continue; end
    X = RES{lst{i}};
    paid = sum(X.capPaid(ic,:), 'all');  q = sum(X.qs(ic,:), 'all')*1000;
    V(i,:) = [paid, paid*1e8/max(q,1), mean(X.mandDual(1,:)), mean(sum(X.dF(ic,j40), 1))];
    fprintf('  %-20s capacity and reinforcement charges %7.1f x1e8 CNY (%5.1f CNY/t), implicit subsidy %6.0f CNY/t, firm increment %6.0f MW\n', lbl{i}, V(i,:));
    rows = add(rows, '6', [lbl{i} '_charges_1e8CNY'], V(i,1));
    rows = add(rows, '6', [lbl{i} '_implicit_subsidy'], V(i,3));
end
if all(isfinite(V(1:2,1)))
    fprintf('  Farm protection changes park charges by %+.1f%% and implicit subsidy by %+.1f%%\n', 100*(V(2,1)/max(V(1,1),1e-9) - 1), 100*(V(2,3)/max(V(1,3),1e-9) - 1));
end
kU = fk('S08_rapid_strong_protection');  kT = fk('S32_rapid_targeted_subsidy');
if ~isempty(kB) && ~isempty(kT)
    base = mean(sum(RES{kB}.Cme(ic,j40), 1));
    for kk = [kU kT]
        X = RES{kk};
        dC = mean(sum(X.Cme(ic,j40), 1)) - base;  sup = sum(X.costSupport);
        fprintf('  %-22s takeover gain %6.0f MW, retention subsidy %6.1f x1e8 CNY, %6.1f MW per 1e8 CNY\n', SC(kk).name, dC, sup, dC/max(sup, 1e-6));
        rows = add(rows, '6', [SC(kk).name '_MW_per_1e8CNY'], dC/max(sup, 1e-6));
    end
end

fprintf('\n------ Check 7: technology level and value of farm protection (China, after %d) ------\n', yrs(j40(1)));
pairs = {'base technology', kB, kNP; 'high technology', fk('S15_rapid_high_technology'), fk('S36_rapid_high_technology_no_protection')};
for i = 1:size(pairs, 1)
    kp = pairs{i,2};  kn = pairs{i,3};
    if isempty(kp); continue; end
    Xp = RES{kp};
    dF = mean(sum(Xp.dF(ic,j40), 1));  cm = mean(sum(Xp.Cme(ic,j40), 1));  dnb = mean(sum(Xp.dFnb(ic,j40), 1));
    pv = NaN;
    if ~isempty(kn); pv = cm - mean(sum(RES{kn}.Cme(ic,j40), 1)); end
    fprintf('  %-8s firm increment %6.0f MW (without takeover %6.0f MW), takeover %6.0f MW; takeover gain from protection %6.0f MW\n', pairs{i,1}, dF, dnb, cm, pv);
    rows = add(rows, '7', [pairs{i,1} '_takeover_gain_from_protection_MW'], pv);
    rows = add(rows, '7', [pairs{i,1} '_increment_without_takeover_MW'], dnb);
end
kPs = fk('S16_rapid_low_technology');
if ~isempty(kPs)
    Xs = RES{kPs};
    fprintf('  low technology firm increment %6.0f MW (without takeover %6.0f MW), takeover %6.0f MW\n', ...
        mean(sum(Xs.dF(ic,j40), 1)), mean(sum(Xs.dFnb(ic,j40), 1)), mean(sum(Xs.Cme(ic,j40), 1)));
end

fprintf('\n------ Paired comparison over 10 weather sequences (China) ------\n');
if ~isempty(ENS) && isfield(ENS, 'series')
    J = find(yrs >= min(2040, yE));  Jp = find(yrs >= min(2042, yE));
    sm = @(v, j) sum(v(1,j));
    tests = {
     '1 agricultural takeover / firm-capacity increment (S02)',        kB, [], @(a) sm(a.Cme, J)/max(sm(a.dF, J), 1), 1;
     '1 firm increment without / with takeover (S02)',    kB, [], @(a) sm(a.dFnb, J)/max(sm(a.dF, J), 1), 1;
     '5 retreat minus never-transferred, processing capacity (%)',     fk('S03_surge_retreat_protection'), fk('S00_no_electro'), @(a) mean(a.ret(1,Jp)), -1;
     '5 steady low share minus retreat, takeover (MW)',  fk('S30_steady_low_share_protection'), fk('S03_surge_retreat_protection'), @(a) mean(a.Cme(1,Jp)), 0;
     '6 protection minus no protection, park charges (%)',     fk('S34_rapid_charges_protection'), fk('S33_rapid_charges_no_protection'), @(a) sum(a.capPaid(1,:)), -1;
     '6 targeted minus no protection, park charges (%)',     fk('S35_rapid_charges_targeted'), fk('S33_rapid_charges_no_protection'), @(a) sum(a.capPaid(1,:)), -1;
     '6 targeted minus uniform subsidy, takeover (MW)',    fk('S32_rapid_targeted_subsidy'), fk('S08_rapid_strong_protection'), @(a) mean(a.Cme(1,J)), 0;
     '6 within crop belts, protection minus no protection, takeover (MW)', fk('S06_rapid_within_belts'), fk('S37_rapid_within_belts_no_protection'), @(a) mean(a.Cme(1,J)), 0;
     '6 Xinjiang cluster, protection minus no protection, takeover (MW)', kB, kNP, @(a) mean(a.Cme(1,J)), 0;
     '7 base minus high technology, increment without takeover (MW)',  kB, fk('S15_rapid_high_technology'), @(a) mean(a.dFnb(1,J)), 0};
    for i = 1:size(tests, 1)
        single = tests{i,5} == 1;
        if ~single && isempty(tests{i,3}); fprintf('  %-30s no data\n', tests{i,1}); continue; end
        [v, n] = ap_pair(ENS, tests{i,2}, tests{i,3}, tests{i,4}, tests{i,5});
        if isempty(v); fprintf('  %-30s no data\n', tests{i,1}); continue; end
        if single
            fprintf('  %-30s median %.2f (10%%-90%%: %.2f-%.2f), %d/%d sequences above 1\n', tests{i,1}, median(v), ap_q(v,0.1), ap_q(v,0.9), sum(v > 1), n);
            rows = add(rows, 'significance', tests{i,1}, median(v));
        else
            fprintf('  %-30s mean %+.2f (10%%-90%%: %+.2f-%+.2f), %d/%d sequences with the same sign\n', tests{i,1}, mean(v), ap_q(v,0.1), ap_q(v,0.9), max(sum(v > 0), sum(v < 0)), n);
            rows = add(rows, 'significance', tests{i,1}, mean(v));
            rows = add(rows, 'significance', [tests{i,1} '_same_sign_share'], max(sum(v > 0), sum(v < 0))/n);
        end
    end
    kk = kB;  cnt = 0;  nn = 0;
    for e = 1:size(ENS.series, 2)
        a = ENS.series{kk,e};  if isempty(a) || ~isfield(a, 'mutualR'); continue; end
        nn = nn + 1;
        [~, r1] = max(a.KsR.*(D.country == 1));  [~, r2] = max(a.KsR.*(D.country == 2));
        cnt = cnt + (a.mutualR(r1) > 0.5 && a.mutualR(r2) < 0.1);
    end
    fprintf('  %-30s holds in %d/%d sequences\n', '3 mutual backing in China, no takeover in the US', cnt, nn);
    rows = add(rows, 'significance', '3 share holding in both China and US', cnt/max(nn,1));
end

F7.table = cell2table(rows, 'VariableNames', {'conclusion', 'item', 'value'});
writetable(F7.table, fullfile(C.outDir, 'findings7.csv'), 'Encoding', 'UTF-8');
end

function s = ap_yn(b, y, n)
if b; s = y; else; s = n; end
end

function s = ap_cn(c)
if c == 1; s = 'China'; else; s = 'United States'; end
end

function v = ap_q(x, p)
%AP_Q Quantile
x = sort(x(isfinite(x)));
if isempty(x); v = NaN; return; end
v = x(max(1, min(numel(x), round(p*(numel(x) - 1)) + 1)));
end

function [v, n] = ap_pair(ENS, kA, kB, f, mode)
%AP_PAIR Paired comparison: mode 1 returns the indicator of kA; -1 the relative difference (%); 0 the absolute difference
v = [];  n = 0;
if isempty(kA) || size(ENS.series, 1) < kA || (mode ~= 1 && size(ENS.series, 1) < kB); return; end
for e = 1:size(ENS.series, 2)
    a = ENS.series{kA,e};  if isempty(a); continue; end
    if mode == 1
        v(end+1) = f(a);   %#ok<AGROW>
    else
        b = ENS.series{kB,e};  if isempty(b); continue; end
        if mode == -1; v(end+1) = 100*(f(a)/max(abs(f(b)), 1e-9) - 1); else; v(end+1) = f(a) - f(b); end   %#ok<AGROW>
    end
end
n = numel(v);
end
