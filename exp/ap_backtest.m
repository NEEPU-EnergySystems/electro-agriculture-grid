function [P, BT] = ap_backtest(C, D, P)
%AP_BACKTEST Historical back-test (2010–2024): calibration and out-of-sample test of the planting–maize market model
BT = struct('done', false);
if ~isfield(D, 'hist'); fprintf('  data/hist.mat not provided; back-test skipped\n'); return; end
H = D.hist;  yrs = H.years(:)';  Y = numel(yrs);
if H.synthetic
    fprintf('  Note: test data; back-test targets are synthetic\n');
    Pt = P;  Pt.agri.lambdaMult = 1.2;  Pt.beh.herd = 1.3*P.beh.herd;  Pt.beh.risk = P.beh.risk;
    [aT, pT] = ap_bt_sim(D, Pt, H, D.area0);
    rs = RandStream('mt19937ar', 'Seed', C.seed + 909);
    H.area = aT.*(1 + 0.02*randn(rs, size(aT)));
    H.cornPriceIdx = pT.*(1 + 0.03*randn(rs, size(pT)));
end
A0 = H.area(:,:,1);
iCal = yrs <= 2019;  iVal = yrs >= 2020;
gl = [0.6 0.8 1.0 1.2 1.5];  gh = [0 0.5 1 1.5];  gr = [0 1 2];
best = inf;  bp = [1 1 1];
for a = gl
    for h = gh
        for k = gr
            Pm = ap_bt_param(P, a, h, k);
            [aS, pS] = ap_bt_sim(D, Pm, H, A0);
            e = ap_bt_err(D, aS, pS, H, iCal);
            if e.obj < best; best = e.obj; bp = [a h k]; end
        end
    end
end
Pc = ap_bt_param(P, bp(1), bp(2), bp(3));
[aC, pC] = ap_bt_sim(D, Pc, H, A0);
Pr = Pc;  Pr.beh.on = false;
[aR, pR] = ap_bt_sim(D, Pr, H, A0);
BT.done = true;  BT.years = yrs;  BT.param = bp;  BT.synthetic = H.synthetic;
BT.cal  = ap_bt_err(D, aC, pC, H, iCal);   BT.val  = ap_bt_err(D, aC, pC, H, iVal);
BT.calR = ap_bt_err(D, aR, pR, H, iCal);   BT.valR = ap_bt_err(D, aR, pR, H, iVal);
BT.priceObs = H.cornPriceIdx;  BT.priceSim = pC;  BT.priceRat = pR;
BT.cornObs = squeeze(sum(H.area(:,1,:), 1))';  BT.cornSim = squeeze(sum(aC(:,1,:), 1))';
BT.cornRat = squeeze(sum(aR(:,1,:), 1))';
BT.areaErr = 100*squeeze((aC(:,1,:) - H.area(:,1,:))./max(H.area(:,1,:), 1));
BT.areaErr(D.demandOnly,:) = NaN;
for c = 1:2
    ic = D.country == c;
    BT.cornObsC(c,:) = squeeze(sum(H.area(ic,1,:), 1))';
    BT.cornSimC(c,:) = squeeze(sum(aC(ic,1,:), 1))';
    BT.cornRatC(c,:) = squeeze(sum(aR(ic,1,:), 1))';
end
fprintf('  Calibrated: speed multiplier %.1f, conformity %.1f, risk aversion %.1f\n', bp);
fprintf('  Calibration 2010-2019: maize area error %.2f%%, price error %.2f%%, direction agreement %.0f%% (rational reference %.2f%% / %.2f%% / %.0f%%)\n', ...
    100*BT.cal.area, 100*BT.cal.price, 100*BT.cal.dir, 100*BT.calR.area, 100*BT.calR.price, 100*BT.calR.dir);
fprintf('  Test 2020-2024: maize area error %.2f%%, price error %.2f%%, direction agreement %.0f%% (rational reference %.2f%% / %.2f%% / %.0f%%)\n', ...
    100*BT.val.area, 100*BT.val.price, 100*BT.val.dir, 100*BT.valR.area, 100*BT.valR.price, 100*BT.valR.dir);
P.agri.lambdaMult = Pc.agri.lambdaMult;  P.beh.herd = Pc.beh.herd;  P.beh.risk = Pc.beh.risk;
T = table(yrs', BT.cornObs', BT.cornSim', BT.cornRat', BT.priceObs(1,:)', BT.priceSim(1,:)', BT.priceRat(1,:)', ...
    BT.priceObs(2,:)', BT.priceSim(2,:)', BT.priceRat(2,:)', 'VariableNames', {'year','cornAreaObs','cornAreaSim', ...
    'cornAreaRational','priceCNobs','priceCNsim','priceCNrational','priceUSobs','priceUSsim','priceUSrational'});
writetable(T, fullfile(C.outDir, 'backtest.csv'), 'Encoding', 'UTF-8');
end

function Pm = ap_bt_param(P, a, h, k)
Pm = P;  Pm.agri.lambdaMult = a;  Pm.beh.herd = min(P.beh.herd*h, 0.9);  Pm.beh.risk = P.beh.risk*k;
end

function [Aall, pIdx] = ap_bt_sim(D, P, H, A0)
%AP_BT_SIM Planting–price recursion under historical institutions (no electro-agriculture)
yrs = H.years(:)';  Y = numel(yrs);  R = D.R;  cn = D.country;
Aall = zeros(R,4,Y);  pIdx = ones(2,Y);
Aall(:,:,1) = A0;  pIdx(:,1) = H.cornPriceIdx(:,1);
St.area = A0;  St.areaPrev = A0;  St.cropland = sum(A0,2);  St.prodW = D.prodW;
pLag = [D.price0.corn(cn)'.*pIdx(cn,1), D.price0.soy(cn)', D.price0.wheat(cn)', D.price0.cashRev(cn)'];
pLR = pLag;  revVar = (0.12*pLag.*D.yield0).^2;  revMean = pLag.*D.yield0 - D.cost0;
sup1 = zeros(1,2);  demB = zeros(1,2);
for c = 1:2
    ic = cn == c;
    sup1(c) = sum(A0(ic,1).*D.yield0(ic,1).*H.yieldAnom(ic,1,1));
    eps = P.agri.eps;  if c == 2; eps = P.pol.epsUS; end
    demB(c) = sup1(c)*pIdx(c,1)^eps;
end
for y = 2:Y
    yr = yrs(y);
    pr.pLag = pLag;  pr.pLR = pLR;  pr.yExp = D.yield0;  pr.sub = zeros(R,4);
    pr.cost = D.cost0;  pr.revSd = sqrt(revVar);  pr.antic = zeros(R,1);  pr.info = zeros(R,5);
    isNE = cn == 1 & D.neSubsidy;
    if yr <= 2015
        tp = 2240/2330;
        pr.pLag(isNE,1) = max(pr.pLag(isNE,1), tp*D.price0.corn(1));
        pr.pLR(isNE,1)  = max(pr.pLR(isNE,1),  tp*D.price0.corn(1));
    else
        pr.sub(isNE,1) = P.agri.subCornNE;  pr.sub(isNE,2) = P.agri.subSoyNE;
    end
    if yr >= 2014
        isUS = cn == 2;
        for k = 1:3
            pay = max(0, P.agri.plcRef(k) - pr.pLag(isUS,k));
            pr.sub(isUS,k) = P.agri.plcShare*pay.*pr.yExp(isUS,k);
        end
    end
    An = ap_agri_plant(St, D, P, pr, true);
    St.areaPrev = St.area;  St.area = An;
    yAct = D.yield0.*H.yieldAnom(:,:,y);
    for c = 1:2
        ic = cn == c;
        sup = sum(An(ic,1).*yAct(ic,1));
        eps = P.agri.eps;  if c == 2; eps = P.pol.epsUS; end
        dem = demB(c)*(1 + P.agri.cornDemGrowth(c))^(y-1);
        p = (sup/dem)^(-1/eps);
        if c == 1 && yr <= 2015; p = max(p, 2240/2330); end
        pIdx(c,y) = min(max(p, 0.5), 2.0);
    end
    pNow = zeros(R,4);
    pNow(:,1) = D.price0.corn(cn)'.*pIdx(cn,y);
    oi = H.otherPriceIdx(:,:,min(y, size(H.otherPriceIdx,3)));
    pNow(:,2) = D.price0.soy(cn)'.*oi(cn,1);
    pNow(:,3) = D.price0.wheat(cn)'.*oi(cn,2);
    pNow(:,4) = D.price0.cashRev(cn)'.*oi(cn,3);
    rev = pNow.*yAct - D.cost0;
    revVar = 0.7*revVar + 0.3*(rev - revMean).^2;  revMean = 0.7*revMean + 0.3*rev;
    pLag = pNow;  pLR = 0.8*pLR + 0.2*pNow;
    Aall(:,:,y) = An;
end
end

function e = ap_bt_err(D, aS, pS, H, iy)
ok = ~D.demandOnly;
ao = squeeze(H.area(ok,1,iy));  as = squeeze(aS(ok,1,iy));
e.area  = sum(abs(as(:) - ao(:)))/max(sum(ao(:)), 1);
po = H.cornPriceIdx(:,iy);  ps = pS(:,iy);
e.price = mean(abs(ps(:) - po(:))./max(po(:), 1e-6));
dO = diff(H.cornPriceIdx, 1, 2);  dS = diff(pS, 1, 2);
jy = find(iy);  jy = jy(jy > 1) - 1;
e.dir = mean(sign(dO(:,jy)) == sign(dS(:,jy)), 'all');
e.obj = e.area + e.price;
end
