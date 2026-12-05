function pr = ap_expect_prices(S, D, P, SC, t)
%AP_EXPECT_PRICES Expected prices, yields, subsidies, input costs and electro-agriculture expansion used in planting decisions
R  = D.R;  cn = D.country;  yr = 2025 + t;
pr.pLag = S.pCropLag;
pr.pLR  = S.pCropLR;
pr.yExp = D.yield0.*(1 + P.agri.yieldTrend).^(t-1);
pr.sub  = zeros(R,4);
pr.floorMult = S.pol.floorMult;
if SC.protect
    isCN = cn == 1;
    isNE = isCN & D.neSubsidy;
    m1 = S.pol.subMult(1);  m2 = S.pol.subMult(2);
    pr.sub(isNE,1) = m1*P.agri.subCornNE;
    pr.sub(isNE,2) = m1*P.agri.subSoyNE;
    pr.pLag(isCN,3) = max(pr.pLag(isCN,3), P.agri.wheatMSP);
    pr.pLR(isCN,3)  = max(pr.pLR(isCN,3),  P.agri.wheatMSP);
    isUS = cn == 2;
    for k = 1:3
        pay = max(0, P.agri.plcRef(k) - pr.pLag(isUS,k));
        pr.sub(isUS,k) = m2*P.agri.plcShare*pay.*pr.yExp(isUS,k);
    end
end
pr.cost = D.cost0;
for c = 1:2
    ic = cn == c;
    cp = P.pol.carbonMult*ap_carbon_price(P, c, yr);
    fIdx = P.beh.energyIdx + P.beh.fertCO2*cp;
    f = P.beh.fertShare(c);  u = P.beh.fuelShare(c);
    pr.cost(ic,:) = D.cost0(ic,:)*(1 - f - u + f*fIdx + u*P.beh.energyIdx);
end
dElec = D.irrShare.*D.irrKWhHa.*D.elecPrice.*(S.elecIdx - 1);
pr.cost(:,1) = pr.cost(:,1) + dElec;
pr.revSd = sqrt(max(S.revVar, 0));
pr.antic = zeros(R,1);
for c = 1:2
    ic = cn == c;
    ds = max(0, ap_share_path(SC, c, yr + 3) - ap_share_path(SC, c, yr))*S.pol.shareAdj(c);
    procCorn = sum(S.qaLag(ic))/P.proc.yS;
    totCorn  = P.agri.cornNonProc0(c) + procCorn;
    pr.antic(ic) = -ds*(procCorn/max(totCorn, 1))/P.agri.eps;
end
pr.info = squeeze(SC.rnd.info(min(t, size(SC.rnd.info,1)), :, :));
if size(pr.info, 1) ~= R; pr.info = pr.info'; end
end
