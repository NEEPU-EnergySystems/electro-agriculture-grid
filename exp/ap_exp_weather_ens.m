function ENS = ap_exp_weather_ens(C, D, P, SC, RES)
%AP_EXP_WEATHER_ENS Weather ensemble: each core pathway on several weather sequences with the exact model
nE = C.wx.nEns;  nS = numel(SC);
shifts = round(linspace(0, D.Wy - 1, nE + 1));  shifts = shifts(2:end);
exact = struct('guar', 'exact', 'coord', 'coordinated');
Cq = C;  Cq.verbose = false;
ENS.shifts = [0 shifts];
ENS.name = {SC.name};
ENS.m = cell(nS, nE + 1);
ENS.series = cell(nS, nE + 1);
for k = 1:nS
    ENS.m{k,1} = ap_traj_metrics(C, D, RES{k});
    ENS.series{k,1} = ap_ens_series(D, RES{k});
    fck = fullfile(C.outDir, sprintf('ckpt_ens_%02d.mat', k));
    if C.resume && exist(fck, 'file') && ap_ck_ok(fck, C)
        L = load(fck);  ENS.m(k,:) = L.mk;  ENS.series(k,:) = L.sk;
        fprintf('  Loaded %s\n', fck);  continue;
    end
    out = ap_par_map(C, @(e) ap_ens_member(C, Cq, D, P, SC(k), shifts(e), exact), nE, [SC(k).name ' weather member']);
    for e = 1:nE
        ENS.m{k,e+1} = out{e}.m;  ENS.series{k,e+1} = out{e}.s;
    end
    mk = ENS.m(k,:);  sk = ENS.series(k,:);   %#ok<NASGU>
    modelVer = C.modelVer;   %#ok<NASGU>
    save(fck, 'mk', 'sk', 'modelVer');
end
rows = {};
for k = 1:nS
    M = ENS.m(k,:);
    for c = 1:2
        dFl = cellfun(@(m) m.dFloc(c), M);  mu = cellfun(@(m) m.mutual(c), M);
        cv  = cellfun(@(m) m.cover(c), M);  ret = cellfun(@(m) m.retain(c), M);
        cme = cellfun(@(m) m.Cme(c), M);    sumB = cellfun(@(m) m.summerBind(c), M);
        reg = cellfun(@(m) m.regime{c}, M, 'UniformOutput', false);
        [u, ~, j] = unique(reg);  cnt = accumarray(j(:), 1);  [~, im] = max(cnt);
        rows(end+1,:) = {SC(k).name, c, ap_pct(dFl,50), ap_pct(dFl,10), ap_pct(dFl,90), ...
            ap_pct(mu,50), ap_pct(cv,50), ap_pct(ret,50), ap_pct(cme,50), ap_pct(cme,10), ap_pct(cme,90), ...
            mean(sumB), u{im}, cnt(im)/numel(reg)};   %#ok<AGROW>
    end
end
ENS.table = cell2table(rows, 'VariableNames', {'scenario','country','dFlocP50','dFlocP10','dFlocP90', ...
    'mutualP50','coverP50','retainP50','CmeP50','CmeP10','CmeP90','summerBindShare','regimeMode','regimeFreq'});
writetable(ENS.table, fullfile(C.outDir, 'weather_ensemble.csv'), 'Encoding', 'UTF-8');
fprintf('  Weather ensemble: %d pathways x %d sequences\n', nS, nE + 1);
end

function SCe = ap_make_scen_member(C, D, SC, shift)
SCe = SC;  SCe.weatherShift = shift;
rs = RandStream('mt19937ar', 'Seed', C.seed + 11 + 97*shift);
SCe.priceShock = exp(0.08*randn(rs, C.T, 2, 3));
SCe.weatherSeq = mod((0:C.T-1)' + 3 + shift, D.Wy) + 1;
SCe.rnd.info   = randn(rs, C.T, D.R, 5);
SCe.rnd.outage = randn(rs, C.T, D.R);
SCe.rnd.delay  = rand(rs, C.T, D.R);
SCe.rnd.hogPh  = 2*pi*rand(rs);
end

function s = ap_ens_series(D, X)
for c = 1:2
    ic = D.country == c;
    s.dF(c,:)  = sum(X.dF(ic,:), 1);
    s.Cme(c,:) = sum(X.Cme(ic,:), 1);
    s.qs(c,:)  = sum(X.qs(ic,:), 1);
    s.ret(c,:) = sum(X.procActive(ic,:) + X.procIdle(ic,:), 1);
    s.dFloc(c,:) = max(X.dF(ic,:)./max(X.peak(ic,:), 1), [], 1);
    s.dFnb(c,:) = sum(X.dFnb(ic,:), 1, 'omitnan');
    s.F0(c,:)   = sum(max(X.F0(ic,:), 0), 1, 'omitnan');
    if isfield(X, 'capPaid'); s.capPaid(c,:) = sum(X.capPaid(ic,:), 1); else; s.capPaid(c,:) = 0*s.dF(c,:); end
    if isfield(X, 'nodeReinf'); s.nodeReinf(c,:) = sum(X.nodeReinf(ic,:), 1, 'omitnan'); end
end
s.mandDual = X.mandDual;
s.cost = X.cost;
yrsN = size(X.qs, 2);  j40 = max(1, yrsN - 10):yrsN;
s.mutualR = mean(X.mutual(:,j40), 2);  s.coverR = mean(X.cover(:,j40), 2);
s.KsR = X.Ks(:,end);  s.dFlocR = X.dF(:,end)./max(X.peak(:,end), 1);
hasK = X.Ks(:,j40) > 1e-6;
s.summerR = sum(hasK & X.bind(:,j40) == 2, 2)./max(sum(hasK, 2), 1);
s.summerR(sum(hasK,2) == 0) = NaN;
s.KsRT  = X.Ks;  s.dFr = X.dF./max(X.peak, 1);  s.mutR = X.mutual;  s.bindR = X.bind;
s.retR  = (X.procActive + X.procIdle)./max(X.procActive(:,1), 1e-9);
s.wcutR = X.waterCut;  s.drR = X.drought;  s.areaR = X.areaCorn;
s.pCorn = X.pCorn;  s.foodSelf = X.foodSelf;  s.energyGap = X.energyGap;
s.shareAdj = X.shareAdj;  s.subMult = X.subMult;
for c = 1:2
    ic = D.country == c;
    s.mutN(c,:) = sum(X.Cme(ic,:), 1)./max(sum(X.dFnb(ic,:), 1), 1e-6);
end
end

function v = ap_pct(x, p)
%AP_PCT Quantile (linear interpolation)
x = sort(x(:));  n = numel(x);
if n == 0; v = NaN; return; end
if n == 1; v = x; return; end
h = (n - 1)*p/100 + 1;
lo = floor(h);  hi = min(lo + 1, n);
v = x(lo) + (h - lo)*(x(hi) - x(lo));
end

function o = ap_ens_member(C, Cq, D, P, SC, shift, exact)
SCe = ap_make_scen_member(C, D, SC, shift);
X = ap_run_trajectory(Cq, D, P, SCe, exact, struct('type','rule'), []);
o.m = ap_traj_metrics(C, D, X);
o.s = ap_ens_series(D, X);
end
