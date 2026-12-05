function A1 = ap_agri_plant(S, D, P, pr, protectOn)
%AP_AGRI_PLANT Planting adjustment of heterogeneous farm operators
R  = D.R;  A0 = S.area;  A1 = A0;  Pa = P.agri;  B = P.beh;
if isfield(S, 'areaPrev'); Aold = S.areaPrev; else; Aold = A0; end
if isfield(S, 'cropland'); Lall = S.cropland; else; Lall = D.cropland; end
if isfield(S, 'prodW');    W = S.prodW;       else; W = D.prodW; end
if ~isfield(pr, 'cost');  pr.cost = D.cost0; end
if ~isfield(pr, 'revSd'); pr.revSd = zeros(R,4); end
if ~isfield(pr, 'antic'); pr.antic = zeros(R,1); end
if ~isfield(pr, 'info');  pr.info = zeros(R,5); end
if ~isfield(pr, 'floorMult'); pr.floorMult = [1 1]; end
if ~isfield(pr, 'asc'); pr.asc = zeros(R,4,5); end
if B.on
    herd = min(B.herd*B.herdMult, 0.9);  risk = B.risk*B.riskMult;  infoSd = B.infoSd;  antic = B.antic;
else
    herd = zeros(1,5);  risk = zeros(1,5);  infoSd = zeros(1,5);  antic = 0.5*ones(1,5);
end
for r = 1:R
    if D.demandOnly(r) || Lall(r) <= 0; continue; end
    L = Lall(r);
    Aprev = A0(r,:);
    sPrev = Aprev/max(sum(Aprev), 1e-9);
    sOld  = Aold(r,:)/max(sum(Aold(r,:)), 1e-9);
    sMom  = max(sPrev + (sPrev - sOld), 0);  sMom = sMom/max(sum(sMom), 1e-9);
    dA = zeros(1,4);
    for k = 1:5
        w = W(r,k);
        if w <= 0; continue; end
        pe = Pa.phi(k)*pr.pLag(r,:) + (1 - Pa.phi(k))*pr.pLR(r,:);
        pe(1) = pe(1)*(1 + infoSd(k)*pr.info(r,k))*(1 + antic(k)*pr.antic(r));
        ER = pe.*pr.yExp(r,:) + pr.sub(r,:) - pr.cost(r,:) - risk(k)*pr.revSd(r,:);
        ER = ER + pr.asc(r,:,k);
        z  = Pa.theta(k)*(ER - max(ER));
        s  = exp(z)/sum(exp(z));
        sT = (1 - herd(k))*s + herd(k)*sMom;
        sStar = (1 - Pa.rotInertia)*sT + Pa.rotInertia*sPrev;   % Inertia of rotation and specialization
        dA = dA + w*min(Pa.lambda(k)*Pa.lambdaMult, 1)*(sStar*L - Aprev);
    end
    Anew = max(Aprev + dA, 0);
    Anew = Anew/max(sum(Anew), 1e-9)*L;
    if isfinite(D.cornAreaCap(r)) && Anew(1) > D.cornAreaCap(r)
        ex = Anew(1) - D.cornAreaCap(r);
        Anew(1) = D.cornAreaCap(r);
        Anew([2 4]) = Anew([2 4]) + ex*[0.5 0.5];
    end
    fl = D.grainFloor(r)*pr.floorMult(D.country(r));
    if protectOn && D.country(r) == 1 && fl > 0
        g = sum(Anew(1:3));
        if g < fl
            add = min(fl - g, Anew(4));
            Anew(4) = Anew(4) - add;
            base = Aprev(1:3)/max(sum(Aprev(1:3)), 1e-9);
            Anew(1:3) = Anew(1:3) + add*base;
        end
    end
    A1(r,:) = Anew;
end
end
