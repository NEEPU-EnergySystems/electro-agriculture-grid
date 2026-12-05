function [S, Y] = ap_step_year(C, D, P, SC, S, t, act, opt)
%AP_STEP_YEAR One-year step of co-evolution of photosynthetic agriculture, electro-agriculture and the grid
R  = D.R;  yS = P.proc.yS;  cn = D.country;
col = @(v) v(:);
yr = C.years(t);
w  = SC.weatherSeq(min(t, numel(SC.weatherSeq)));
A  = ap_art_energy(P.art, yr);
protectOn = SC.protect >= 1;
tr = min(t, size(SC.rnd.outage,1));

[S.Ks,   S.artQueue, arrK] = ap_queue_pop(S.Ks,   S.artQueue);
[S.Kw,   S.reQW]           = ap_queue_pop(S.Kw,   S.reQW);
[S.Ksol, S.reQS, arrS]     = ap_queue_pop(S.Ksol, S.reQS);
[S.firm, S.firmQueue]      = ap_queue_pop(S.firm, S.firmQueue);
[S.procActive, S.procQueue] = ap_queue_pop(S.procActive, S.procQueue);
S.cum = S.cum + sum(arrK);

enz = P.risk.swapDays/P.risk.enzymeDays;
if P.risk.on
    S.artAvail = min(max(1 - P.risk.outMean - P.risk.outSd*SC.rnd.outage(tr,:)' - enz, 0.6), 1);
else
    S.artAvail = (1 - enz)*ones(R,1);
end

yaW = D.yieldAnom(:,:,w);
neg = yaW < 1;
yaW(neg) = 1 - (1 - yaW(neg))*(1 + P.clim.droughtAmp*(t-1));
yaW = max(yaW, 0.3);
dem = D.starchDem0.*(1 + col(P.mkt.growth(cn))).^(t-1);
other = D.otherStarch0*(1 + P.soc.otherGrowth)^(t-1).*yaW(:,3);
demNet = max(dem - other, 0);

pr = ap_expect_prices(S, D, P, SC, t);
if ~isfield(S, 'plantAsc') || isempty(S.plantAsc); S.plantAsc = ap_plant_asc(S, D, P, pr); end
pr.asc = S.plantAsc;
aNew = ap_agri_plant(S, D, P, pr, protectOn);
S.areaPrev = S.area;  S.area = aNew;

drought = max(0, 1 - yaW(:,1));
Wb = ap_water_balance(S, D, P, A, S.area, drought);
yExp  = D.yield0.*(1 + P.agri.yieldTrend).^(t-1);
yAct  = yExp.*yaW;
yAct(:,1) = yAct(:,1).*Wb.yieldF;
outKt = S.area.*yAct;
irrMWh = S.area(:,1).*D.irrShare.*D.irrKWhHa.*(1 + P.agri.irrSurge*drought).*Wb.phi;
irrMW  = irrMWh/P.grid.irrSeasonH;

S0m = S;  qaG = S.qaLag;  nIt = 4;  if isfield(P.mkt, 'fpIter'); nIt = P.mkt.fpIter; end
for itM = 1:nIt
    Sx = S0m;  Sx.qaLag = qaG;
    [pCorn, Sx, cflow] = ap_corn_market(Sx, D, P, SC, outKt(:,1), t, protectOn);
    pcR = col(pCorn(cn));  p0R = col(D.price0.corn(cn));
    ethRun   = min(max(1 - P.proc.ethSens*(pcR./p0R - 1), 0.5), 1.1);
    co2Avail = D.ethCO2.*ethRun;
    [cVar, cFull, src] = ap_art_region_cost(Sx, D, P, yr, co2Avail, t);
    localKt = outKt(:,1)*P.proc.localMax*yS;
    remoteC = col(P.mkt.shipFix(cn) + P.mkt.shipVar(cn)*2*P.proc.radiusKm);   % CNY per t maize
    qa = zeros(R,1);  qs = zeros(R,1);  pS = zeros(R,1);  qRem = zeros(R,1);
    mandDual = zeros(1,2);  unserved = zeros(1,2);  shareNow = zeros(1,2);
    for c = 1:2
        idx = find(cn == c);
        shareNow(c) = ap_share_path(SC, c, yr)*Sx.pol.shareAdj(c);
        in.dem   = demNet(idx);
        in.qaMax = Sx.procActive(idx)*yS*P.proc.uMax;
        in.qaLoc = min(in.qaMax, localKt(idx));
        in.ca    = (pCorn(c) + D.price0.procCost(c) - P.proc.coprodCredit(c))/yS;
        in.caRem = remoteC(idx)/yS;
        in.cs    = cVar(idx);
        in.mandate = min(shareNow(c)*sum(dem(idx)), sum(Sx.Ks(idx)*P.art.uMaxAnnual.*Sx.artAvail(idx)));
        in.qsMax = Sx.Ks(idx)*P.art.uMaxAnnual.*Sx.artAvail(idx);
        in.open  = yr >= P.mkt.openYear(c,:);
        in.wtp   = P.mkt.wtpFactor*D.price0.starch(c);
        M = ap_market_clear(C, P, D, idx, in);
        qa(idx) = M.qa;  qs(idx) = M.qs;  pS(idx) = M.price;  qRem(idx) = M.qaRem;
        mandDual(c) = M.mandDual;  unserved(c) = M.unserved;
    end
    if max(abs(qa - qaG)) < 1e-3*max(sum(qa), 1); break; end
    qaG = 0.5*qaG + 0.5*qa;
end
S = Sx;  S.qaLag = S0m.qaLag;
procure = qRem./max(qa, 1e-9).*remoteC;
procure(qa <= 1e-9) = 0;

margin = yS*pS + col(P.proc.coprodCredit(cn)) - pcR - col(D.price0.procCost(cn)) - procure;
margin(D.demandOnly) = 0;
support = zeros(R,1);
if isfield(act, 'procSupport') && ~isempty(act.procSupport); support = act.procSupport(:); end
if SC.protect >= 2
    if isfield(SC, 'protectMode') && strcmp(SC.protectMode, 'targeted')
        support = max(support, ap_target_support(D, P, S));
    else
        support = max(support, P.pol.supportFixed);
    end
end
paid = (margin < 0).*support;
marginEff = margin + paid;
supportCost = sum(paid.*qa/yS*1000);
ds = zeros(R,1);
for c = 1:2
    ds(cn == c) = max(0, ap_share_path(SC, c, yr + 3) - ap_share_path(SC, c, yr))*S.pol.shareAdj(c);
end
[S, idleCost] = ap_proc_update(S, marginEff, P, D, ds);
spareAll = max(S.procActive*yS*P.proc.uMax - qa, 0);

peakNow = D.grid.peak.*(1 + col(P.grid.loadGrowth(cn))).^(t-1);
[imp0, Z] = ap_zone_import(D, P, S, peakNow);
ctx = struct('qa', qa, 'qs', qs, 'spareAll', spareAll, 'irrMW', irrMW, 'drought', drought, 'imp', imp0);
gWs = cell(R,1);  gSs = cell(R,1);  gTs = cell(R,1);  gBs = cell(R,1);
for r = 1:R
    gWs{r} = ap_grid_case(C, D, P, S, A, r, t, w, 'event',  ctx);
    gSs{r} = ap_grid_case(C, D, P, S, A, r, t, w, 'summer', ctx);
    gTs{r} = ap_grid_case(C, D, P, S, A, r, t, w, 'typ',    ctx);
    tf = ap_wm_typfeat(gTs{r});
    gWs{r}.typFeat = tf;  gSs{r}.typFeat = tf;
    if S.bindEv(r) == 2; gBs{r} = gSs{r}; else; gBs{r} = gWs{r}; end
end
WM = [];  if isfield(opt, 'WM'); WM = opt.WM; end
[shipCap, impCap, cinfo] = ap_coord_backup(C, D, P, gBs, spareAll, Z, opt.coord, opt.guar, WM);
for r = 1:R
    ratio = min(shipCap(r)/max(gBs{r}.shipRaw, 1e-9), 1);
    if S.bindEv(r) == 2
        gSs{r}.shipCap = shipCap(r);  gWs{r}.shipCap = ratio*gWs{r}.shipRaw;
    else
        gWs{r}.shipCap = shipCap(r);  gSs{r}.shipCap = ratio*gSs{r}.shipRaw;
    end
    gWs{r}.impCap = impCap(r);  gSs{r}.impCap = impCap(r);
end
Gs = cell(R,1);
if strcmp(opt.guar, 'exact')
    if C.useParallel
        parfor r = 1:R
            Gs{r} = ap_guarantee(C, P, gWs{r}, gTs{r}, gSs{r});
        end
    else
        for r = 1:R
            Gs{r} = ap_guarantee(C, P, gWs{r}, gTs{r}, gSs{r});
        end
    end
else
    for r = 1:R
        Gs{r} = ap_wm_guarantee(WM, P, gWs{r}, gTs{r}, gSs{r});
    end
end

deficit = zeros(R,1);  Freq = zeros(R,1);  strandF = zeros(R,1);  infeas = zeros(R,1);
for r = 1:R
    Freq(r) = Gs{r}.F;
    if isnan(Freq(r))
        infeas(r) = 1;  Freq(r) = max(S.firm(r), S.Fprev(r));
        fprintf('    Infeasible: %s weather year %d: winter F=%g, summer F=%g, non-finite load %d, min wind-solar bound %.3g, inflow energy %.3g\n', ...
            D.name{r}, w, ap_gf(Gs{r}, 'Fw'), ap_gf(Gs{r}, 'Fs'), sum(~isfinite(gWs{r}.load)), ...
            min(gWs{r}.cfw*gWs{r}.Kw + gWs{r}.cfs*gWs{r}.Ksol), gWs{r}.hydroE);
        Gs{r}.F = Freq(r);  Gs{r}.F0 = Freq(r);  Gs{r}.Fnb = Freq(r);
        Gs{r}.dF = 0;  Gs{r}.dFnb = 0;  Gs{r}.Cme = 0;  Gs{r}.sigma = 0;  Gs{r}.sigShip = 0;
        Gs{r}.Bp = 0;  Gs{r}.Bi = 0;  Gs{r}.Bs = 0;  Gs{r}.Bo = 0;  Gs{r}.sigImp = 0;
    end
    if t == 1 && isfield(C, 'calibFirm0') && C.calibFirm0 && Freq(r) > S.firm(r)
        S.firmCalib(r) = Freq(r) - S.firm(r);  S.firm(r) = Freq(r);
    end
    deficit(r) = max(0, Freq(r) - S.firm(r));
    strandF(r) = max(0, S.firm(r) - Freq(r)*(1 + P.grid.planMargin));
    pipe   = S.firm(r) + sum(S.firmQueue(r,:));
    fc     = Freq(r) + P.grid.fcBias*max(Freq(r) - S.Fprev(r), 0)*P.grid.firmLag/2;
    target = fc*(1 + P.grid.planMargin)*(1 + P.grid.loadGrowth(cn(r)))^P.grid.firmLag;
    S.firmQueue(r,end) = S.firmQueue(r,end) + max(0, target - pipe);
    if SC.capFee > 0 && qs(r) > 0
        nr = 0;  if isfield(Gs{r}, 'nodeReinf') && isfinite(Gs{r}.nodeReinf); nr = Gs{r}.nodeReinf; end
        S.capCharge(r) = (SC.capFee*Gs{r}.dF + nr*1000*P.node.cReinf*P.node.crf)/(qs(r)*1000);
    else
        S.capCharge(r) = 0;
    end
    tight = max(0, (Freq(r) - S.firm(r))/max(S.firm(r), 1));
    S.elecIdx(r) = min(P.price.capY, 1 + P.price.tightK*tight);
end
S.Fprev = S.lastF;  S.lastF = Freq;
S.bindEv = cellfun(@(g) g.bind, Gs);

S = ap_art_invest(S, D, P, SC, t, yr, cFull, dem, A, act, pS);
util = qs./max(S.Ks, 1e-9);
idle = S.Ks > 1e-6 & util < P.art.strandUtil;
S.artIdleCnt = (S.artIdleCnt + 1).*idle;
ret = (S.artIdleCnt >= P.art.strandYears).*P.art.strandRate.*S.Ks;
S.Ks = S.Ks - ret;  S.artStrand = S.artStrand + ret;

addS = P.grid.reAddMult*D.grid.solarAdd;
S.Kw   = S.Kw + P.grid.reAddMult*D.grid.windAdd;
S.Ksol = S.Ksol + addS;
S.storMW  = S.storMW + P.grid.storPerRE*P.grid.reAddMult*(D.grid.windAdd + D.grid.solarAdd);
S.storMWh = 4*S.storMW;
S.firm = S.firm.*(1 - min(P.grid.retireMult*D.grid.firmRetire, 0.2));
cf = col(P.land.cropFrac(cn));
cf(cn == 1 & protectOn) = cf(cn == 1 & protectOn)*P.land.protectCut;
landLoss = (addS + arrS).*P.land.haPerMW/1000.*cf*(1 - P.land.agriPV);
landLoss(D.demandOnly) = 0;
S.cropland = max(S.cropland - landLoss, 0.5*D.cropland);

shk = squeeze(SC.priceShock(min(t, size(SC.priceShock,1)),:,:));
pNow = zeros(R,4);
pNow(:,1) = pcR;
pNow(:,2) = col(D.price0.soy(cn)).*col(shk(cn,1));
pNow(:,3) = col(D.price0.wheat(cn)).*col(shk(cn,2));
pNow(:,4) = col(D.price0.cashRev(cn)).*col(shk(cn,3));
rev = pNow.*yAct - pr.cost;
aw = P.beh.revVarW;
S.revVar  = (1 - aw)*S.revVar + aw*(rev - S.revMean).^2;
S.revMean = (1 - aw)*S.revMean + aw*rev;
S.pCropLag = pNow;
S.pCropLR  = 0.8*S.pCropLR + 0.2*pNow;
for r = 1:R
    wv = S.prodW(r,:);
    if cn(r) == 1 && wv(2) > 0
        m = P.beh.agingCN*wv(2);  wv(2) = wv(2) - m;  wv(3) = wv(3) + 0.7*m;  wv(1) = wv(1) + 0.3*m;
    elseif cn(r) == 2 && wv(5) > 0
        m = P.beh.consolUS*wv(5);  wv(5) = wv(5) - m;  wv(4) = wv(4) + m;
    end
    S.prodW(r,:) = wv;
end
S.qaLag = qa;  S.qsLag = qs;
S.utilLag = qs./max(S.Ks, 1e-9);  S.utilLag(S.Ks <= 1e-9) = 0;
S.lastDF  = cellfun(@(g) g.dF,  Gs);
S.lastCme = cellfun(@(g) g.Cme, Gs);
S.lastPeak = cellfun(@(g) g.peak, gWs);

income = zeros(1,2);
for c = 1:2
    ic = cn == c;
    income(c) = sum(sum(S.area(ic,:).*(rev(ic,:) + pr.sub(ic,:))));
end

ex = struct('idleCost', idleCost, 'strandF', strandF, 'income', income, 'water', Wb, ...
            'src', src, 'landLoss', landLoss, 'cflow', cflow, 'procure', procure, 'impCap', impCap, ...
            'drought', drought, 'cFullMean', mean(cFull - cVar), 'infeas', infeas, 'spare', spareAll);
if any(infeas); fprintf('    Note: %d, %d regions (%s) infeasible for required firm capacity; recorded as infeas\n', C.years(t), sum(infeas), strjoin(D.name(infeas > 0)', '、')); end

Y = ap_year_output(C, D, P, S, A, t, Gs, gWs, qa, qs, pS, pCorn, margin, outKt, dem, demNet, ...
                   mandDual, unserved, shareNow, cVar, cFull, src.fFerm, deficit, supportCost, ...
                   irrMWh, cflow, cinfo, shipCap, ex);

subC = [sum(max(mandDual(1),0)*sum(qs(cn==1))) sum(max(mandDual(2),0)*sum(qs(cn==2)))]*1000/1e8;
S = ap_policy_response(S, P, Y.foodSelf, income, subC);
S.foodSelfLag = Y.foodSelf(:)';  S.subsidyLag = subC;
end

function v = ap_gf(g, f)
v = NaN;
if isstruct(g) && isfield(g, f); v = g.(f); end
end

function sup = ap_target_support(D, P, S)
%AP_TARGET_SUPPORT Targeted retention subsidy for processing within the takeover radius of electro-agriculture capacity
R = D.R;  cn = D.country;  sup = zeros(R,1);
hasK = (S.Ks + sum(S.artQueue, 2)) > 1e-6;
for c = 1:2
    ic = find(cn == c & ~D.demandOnly);
    src = find(cn == c & hasK);
    if isempty(src) || isempty(ic); continue; end
    near = any(D.dist(ic, src) <= P.pol.targetKm, 2);
    tg = ic(near);
    if isempty(tg); continue; end
    capAll = sum(S.procActive(ic) + S.procIdle(ic));
    capTg  = max(sum(S.procActive(tg) + S.procIdle(tg)), 1e-9);
    sup(tg) = P.pol.supportFixed*min(capAll/capTg, P.pol.targetMaxMult);
end
end
