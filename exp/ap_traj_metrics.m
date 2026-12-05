function m = ap_traj_metrics(C, D, X)
%AP_TRAJ_METRICS Key trajectory metrics (China and US)
yrs = C.years;  cn = D.country;  T = numel(yrs);
j50 = T;  j40 = find(yrs >= min(2040, yrs(end)));
for c = 1:2
    ic = cn == c;
    pk = sum(X.peak(ic,:), 1);
    m.dFnat(c)   = sum(X.dF(ic,j50))/max(pk(j50),1);
    m.dFloc(c)   = max(X.dF(ic,j50)./max(X.peak(ic,j50),1));
    [~, o] = max(X.Ks(ic,j50));  icI = find(ic);  rt = icI(o);
    m.topRegion{c} = D.name{rt};
    m.mutual(c)  = mean(X.mutual(rt,j40));
    m.cover(c)   = mean(X.cover(rt,j40));
    m.sigma(c)   = mean(X.sigma(rt,j40));
    m.retain(c)  = sum(X.procActive(ic,j50) + X.procIdle(ic,j50))/max(sum(X.procActive(ic,1)),1);
    m.Cme(c)     = sum(X.Cme(ic,j50));
    m.dF(c)      = sum(X.dF(ic,j50));
    m.foodSelfMin(c) = min(X.foodSelf(c,:));
    m.energyGapMax(c) = max(X.energyGap(c,:));
    m.regime{c}  = ap_regime(m.mutual(c), m.cover(c));
    hasK = X.Ks(ic,j40) > 1e-6;  bd = X.bind(ic,j40);
    m.summerBind(c) = sum(bd(hasK) == 2)/max(nnz(hasK), 1);
    m.waterCutMax(c) = max(X.waterCut(ic,:), [], 'all');
    aC = sum(X.areaCorn(ic,:), 1);
    m.areaVol(c)  = std(diff(aC)./aC(1:end-1));
    m.priceVol(c) = std(diff(log(X.pCorn(c,:))));
    m.hhShare(c)  = mean(X.hhShare(ic & ~D.demandOnly, j50));
    m.incomeMin(c) = min(X.income(c,:)/max(X.income(c,1), 1e-9));
    m.subMultMax(c) = max(X.subMult(c,:));
    m.shareAdjMin(c) = min(X.shareAdj(c,:));
    m.artStrand(c) = sum(X.artStrand(ic,j50));
    m.dacShare(c)  = sum(X.fDAC(ic,j50).*X.qs(ic,j50))/max(sum(X.qs(ic,j50)), 1e-9);
end
g = (1/(1+0.08)).^(0:T-1);
m.totalCost = sum(X.cost.*g);
m.subsidy   = sum(X.costSubsidy);
m.support   = sum(X.costSupport);
m.deficit   = sum(X.costDeficit);
m.idle      = sum(X.costIdle);
m.strand    = sum(X.costStrandF) + sum(X.costStrandArt);
m.firmGWyr  = sum(X.F(:))/1000;
end
