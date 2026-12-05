function SUM = ap_summarize(C, D, P, RES, SC)
%AP_SUMMARIZE Summary of core-pathway indicators and checks of findings
nS = numel(RES);  yrs = C.years;  cn = D.country;
cName = {'China','United States'};
for k = 1:nS
    X = RES{k};
    s = struct();
    for c = 1:2
        ic = cn == c;
        s.share(c,:)    = X.share(c,:);
        s.qs(c,:)       = sum(X.qs(ic,:), 1);
        s.procRet(c,:)  = sum(X.procActive(ic,:) + X.procIdle(ic,:), 1);
        s.procAct(c,:)  = sum(X.procActive(ic,:), 1);
        s.dF(c,:)       = sum(X.dF(ic,:), 1);
        s.dFnb(c,:)     = sum(X.dFnb(ic,:), 1);
        s.Cme(c,:)      = sum(X.Cme(ic,:), 1);
        s.Cem(c,:)      = sum(X.Cem(ic,:), 1);
        s.deficit(c,:)  = sum(X.deficit(ic,:), 1);
        s.peak(c,:)     = sum(X.peak(ic,:), 1);
        s.dFnat(c,:)    = s.dF(c,:)./max(s.peak(c,:), 1);
        s.dFlocMax(c,:) = max(X.dF(ic,:)./max(X.peak(ic,:), 1), [], 1);
        [~, top] = max(X.Ks(ic,end));
        icI = find(ic);  rTop = icI(top);
        s.topName{c}      = D.name{rTop};
        s.sigmaTop(c,:)   = X.sigma(rTop,:);
        s.sigShipTop(c,:) = X.sigShip(rTop,:);
        s.mutualTop(c,:)  = X.mutual(rTop,:);
        s.coverTop(c,:)   = X.cover(rTop,:);
        nT = size(X.Cme, 2);  jl = max(1, nT-2):nT;
        [~, tc] = max(mean(X.Cme(ic,jl), 2));  rC = icI(tc);
        s.cmeName{c}  = D.name{rC};
        s.sigmaCme(c,:) = X.sigma(rC,:);
        takeKt = (X.Bp(rC,:) + X.Bi(rC,:) + X.Bs(rC,:))/1000;  takeKt(~isfinite(takeKt)) = 0;
        s.avgCme(c,:)   = X.Cme(rC,:)./max(takeKt, 1e-3).*(takeKt > 1e-3);
        s.mandDual(c,:)   = X.mandDual(c,:);
        s.pCorn(c,:)      = X.pCorn(c,:);
        s.foodSelf(c,:)   = X.foodSelf(c,:);
        s.energyGap(c,:)  = X.energyGap(c,:);
        hasK = X.Ks(ic,:) > 1e-6;  bd = X.bind(ic,:) == 2;
        s.summerShare(c,:) = sum(hasK & bd, 1)./max(sum(hasK, 1), 1);
        ws = ic & isfinite(D.waterCap);
        wc = X.waterCut(ws,:);
        if isempty(wc); s.waterCut(c,:) = zeros(1, numel(yrs)); else; s.waterCut(c,:) = max(wc, [], 1); end
        s.areaCorn(c,:)   = sum(X.areaCorn(ic,:), 1);
        s.subMult(c,:)    = X.subMult(c,:);
        s.shareAdj(c,:)   = X.shareAdj(c,:);
        s.income(c,:)     = X.income(c,:);
    end
    s.cost = X.cost;
    s.metrics = ap_traj_metrics(C, D, X);
    SUM(k) = s;   %#ok<AGROW>
    ap_write_series(C, SC(k).name, yrs, s, cName);
end

pick = intersect([2030 2035 2040 2045 2050], yrs);
ip = arrayfun(@(y) find(yrs == y), pick);
yE = yrs(end);  yN = @(y) find(yrs == min(y, yE), 1);
fprintf('\n------ Key indicators by pathway (China) ------\n');
fprintf('%-22s %6s %8s %9s %8s %8s %8s %8s %8s\n', 'pathway', 'year', 'electro_kt', 'processing_kt', ...
    'ΔF MW', 'takeover_MW', 'national_share', 'local_max', 'self_sufficiency');
for k = 1:nS
    for j = ip
        fprintf('%-22s %6d %8.0f %9.0f %8.0f %8.0f %7.2f%% %7.2f%% %7.2f\n', SC(k).name, yrs(j), ...
            SUM(k).qs(1,j), SUM(k).procRet(1,j), SUM(k).dF(1,j), SUM(k).Cme(1,j), ...
            100*SUM(k).dFnat(1,j), 100*SUM(k).dFlocMax(1,j), SUM(k).foodSelf(1,j));
    end
end
fprintf('\n------ Regimes by pathway (largest cluster, 2040-2050) ------\n');
for k = 1:nS
    m = SUM(k).metrics;
    fprintf('  %-22s China: %-6s(%s, takeover share %.2f, cover share %.2f)  US: %-6s(%s)\n', SC(k).name, ...
        m.regime{1}, m.topRegion{1}, m.mutual(1), m.cover(1), m.regime{2}, m.topRegion{2});
end

kG = ap_find(SC, 'S01_gradual_protection');  kP = ap_find(SC, 'S03_surge_retreat_protection');
if ~isempty(kG) && ~isempty(kP)
    fprintf('\n------ Same share, different history (China) ------\n');
    for j = find(yrs >= min(2041, yE) & yrs <= min(2045, yE))
        sP = SUM(kP).share(1,j);
        [~, jG] = min(abs(SUM(kG).share(1,:) - sP));
        fprintf('  surge-retreat %d (share %.3f) takeover %.2f cover %.2f processing %.0f kt | gradual %d (share %.3f) takeover %.2f cover %.2f processing %.0f kt\n', ...
            yrs(j), sP, SUM(kP).mutualTop(1,j), SUM(kP).coverTop(1,j), SUM(kP).procRet(1,j), ...
            yrs(jG), SUM(kG).share(1,jG), SUM(kG).mutualTop(1,jG), SUM(kG).coverTop(1,jG), SUM(kG).procRet(1,jG));
    end
end

fprintf('\n------ Firm capacity saved per kt/yr spare processing (MW) ------\n');
for k = [ap_find(SC,'S01_gradual_protection') ap_find(SC,'S02_rapid_protection') ap_find(SC,'S11_rapid_severe_cold')]
    fprintf('  %-22s cluster (%s) marginal: ', SC(k).name, SUM(k).topName{1});
    fprintf('%d:%.3f ', [yrs(ip); SUM(k).sigmaTop(1,ip)]);
    fprintf('| cross-regional: ');
    fprintf('%.3f ', SUM(k).sigShipTop(1,ip));
    fprintf('\n    largest takeover region (%s) marginal: ', SUM(k).cmeName{1});
    fprintf('%d:%.3f ', [yrs(ip); SUM(k).sigmaCme(1,ip)]);
    fprintf('| average (MW per kt of event takeover): ');
    fprintf('%.3f ', SUM(k).avgCme(1,ip));
    fprintf('\n');
end

if ~isempty(kP) && ~isempty(kG)
    j0 = yN(2036);
    ret = SUM(kP).procRet(1,:);  base = SUM(kG).procRet(1,:);
    rec = find(yrs > min(2040, yE - 1) & ret >= 0.95*base, 1);
    fprintf('\n------ Asymmetric evolution (China, surge and retreat) ------\n');
    fprintf('  processing in 2036 %.0f kt, gradual pathway %.0f kt\n', ret(j0), base(j0));
    if isempty(rec)
        fprintf('  after the 2040 retreat, processing stays below 95%% of the gradual pathway to 2050 (construction lag %d yr)\n', P.art.buildLag);
    else
        fprintf('  after retreat, processing recovers to 95%% of the gradual pathway in %d (construction lag %d yr)\n', yrs(rec), P.art.buildLag);
    end
    jr = find(yrs >= min(2040, yE));
    fprintf('  mean firm duty after retreat: surge-retreat %.0f MW, gradual %.0f MW\n', mean(SUM(kP).dF(1,jr)), mean(SUM(kG).dF(1,jr)));
end
kF = ap_find(SC, 'S06_rapid_within_belts');  kR = ap_find(SC, 'S07_rapid_away_from_belts');
if ~isempty(kF) && ~isempty(kR)
    j = yN(2040);
    fprintf('  %d within belts: dF %.0f MW, takeover %.0f MW, local max %.2f%%; away from belts: dF %.0f MW, takeover %.0f MW, local max %.2f%%\n', yrs(j), ...
        SUM(kF).dF(1,j), SUM(kF).Cme(1,j), 100*SUM(kF).dFlocMax(1,j), ...
        SUM(kR).dF(1,j), SUM(kR).Cme(1,j), 100*SUM(kR).dFlocMax(1,j));
end

j = yN(2045);
fprintf('\n------ Effect of farm protection (China, %d) ------\n', yrs(j));
pairs = {'S01_gradual_protection','S04_gradual_no_protection'; 'S02_rapid_protection','S05_rapid_no_protection'; 'S08_rapid_strong_protection','S02_rapid_protection';
         'S09_market_driven','S27_market_no_protection'; 'S28_market_strong_protection','S09_market_driven'; 'S29_market_capacity_charges','S09_market_driven'};
for q = 1:size(pairs,1)
    a = ap_find(SC, pairs{q,1});  b = ap_find(SC, pairs{q,2});
    if isempty(a) || isempty(b); continue; end
    fprintf('  %s vs %s: processing %+.0f kt, takeover %+.0f MW, firm duty %+.0f MW, electro output %+.0f kt\n', ...
        pairs{q,1}, pairs{q,2}, SUM(a).procRet(1,j) - SUM(b).procRet(1,j), SUM(a).Cme(1,j) - SUM(b).Cme(1,j), ...
        SUM(a).dF(1,j) - SUM(b).dF(1,j), SUM(a).qs(1,j) - SUM(b).qs(1,j));
end
fprintf('\n------ Dual security: min starch self-sufficiency / max firm shortfall share (China) ------\n');
for k = 1:nS
    fprintf('  %-22s %.3f / %.2f%%\n', SC(k).name, min(SUM(k).foodSelf(1,:)), 100*max(SUM(k).energyGap(1,:)));
end
fprintf('\n------ Event types, water, planting behaviour, policy response and technology risk (China) ------\n');
fprintf('%-22s %8s %8s %8s %8s %8s %8s %8s %8s\n', 'pathway', 'summer_binding', 'irrigation_cut', 'area_volatility', 'price_volatility', ...
    'subsidy_multiplier', 'share_adjustment', 'stranded_kt', 'direct_capture');
for k = 1:nS
    m = SUM(k).metrics;
    fprintf('%-22s %7.0f%% %7.1f%% %7.2f%% %7.2f%% %8.2f %8.2f %8.0f %7.1f%%\n', SC(k).name, 100*m.summerBind(1), ...
        100*m.waterCutMax(1), 100*m.areaVol(1), 100*m.priceVol(1), m.subMultMax(1), m.shareAdjMin(1), ...
        m.artStrand(1), 100*m.dacShare(1));
end
pr2 = {'S20_rapid_rational_planting','S02_rapid_protection','planting behaviour'; 'S21_rapid_no_policy_response','S02_rapid_protection','policy response'; ...
       'S22_rapid_no_technology_risk','S02_rapid_protection','technology risk'; 'S19_rapid_historical_climate','S02_rapid_protection','climate trend'; ...
       'S18_rapid_strong_warming','S02_rapid_protection','strong warming'; 'S24_rapid_tight_water','S02_rapid_protection','tight water'; ...
       'S25_rapid_consumption_siting','S02_rapid_protection','consumption siting'};
for q = 1:size(pr2,1)
    a = ap_find(SC, pr2{q,1});  b = ap_find(SC, pr2{q,2});
    if isempty(a) || isempty(b); continue; end
    ma = SUM(a).metrics;  mb = SUM(b).metrics;
    fprintf('  %s (%s vs %s): local dF %+.2f pts, takeover %+.0f MW, processing retention %+.3f, total cost %+.1f x1e8 CNY, regime %s -> %s\n', ...
        pr2{q,3}, pr2{q,1}, pr2{q,2}, 100*(ma.dFloc(1) - mb.dFloc(1)), ma.Cme(1) - mb.Cme(1), ...
        ma.retain(1) - mb.retain(1), ma.totalCost - mb.totalCost, mb.regime{1}, ma.regime{1});
end
end

function k = ap_find(SC, name)
k = find(strcmp({SC.name}, name), 1);
end

function ap_write_series(C, name, yrs, s, cName)
flds = {'share','qs','procRet','procAct','dF','dFnb','Cme','Cem','deficit','peak','dFnat','dFlocMax', ...
        'sigmaTop','sigShipTop','mutualTop','coverTop','mandDual','pCorn','foodSelf','energyGap', ...
        'summerShare','waterCut','areaCorn','subMult','shareAdj','income'};
rows = cell(2*numel(yrs), 3 + numel(flds));
n = 0;
for c = 1:2
    for t = 1:numel(yrs)
        n = n + 1;
        v = cellfun(@(f) s.(f)(c,t), flds, 'UniformOutput', false);
        rows(n,:) = [{name, cName{c}, yrs(t)}, v];
    end
end
T = cell2table(rows, 'VariableNames', [{'scenario','country','year'}, flds]);
writetable(T, fullfile(C.outDir, sprintf('series_%s.csv', name(1:min(3,end)))), 'Encoding', 'UTF-8');
end
