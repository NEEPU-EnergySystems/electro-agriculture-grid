function [cVar, cFull, src] = ap_art_region_cost(S, D, P, yr, co2Avail, t)
%AP_ART_REGION_COST Regional unit cost of electro-agriculture (variable cost for clearing, full cost for siting)
R = D.R;  A = P.art;
cVar = zeros(R,1);  cFull = zeros(R,1);
src.fFerm = zeros(R,1);  src.fFlue = zeros(R,1);  src.fDAC = zeros(R,1);  src.pe = zeros(R,1);
Ay = ap_art_energy(A, yr);
wUse = A.mMeOH/A.Y*A.mH2perMeOH*P.water.h2o + A.processWater;
flue = D.flueCO2.*min(S.firm./max(D.grid.firm, 1), 1.5);
for r = 1:R
    c = D.country(r);
    util = S.utilLag(r);
    if util <= 0; util = A.uNormal; end
    ded = A.dedRE*(~D.demandOnly(r));
    peRE = D.elecPriceRE(r)*(1 - P.price.reDecl)^(t-1);
    peG  = D.elecPrice(r)*S.elecIdx(r);
    pe = ded*peRE + (1 - ded)*peG;
    src.pe(r) = pe;
    qRef = max(S.qsLag(r), S.Ks(r)*A.uNormal);
    need = qRef*A.mMeOH/A.Y*A.mCO2perMeOH;
    if need > 1e-9
        f1 = min(1, co2Avail(r)/need);
        f2 = min(1 - f1, flue(r)/need);
    else
        f1 = double(co2Avail(r) > 0);  f2 = (1 - f1)*double(flue(r) > 0);
    end
    f3 = max(0, 1 - f1 - f2);
    src.fFerm(r) = f1;  src.fFlue(r) = f2;  src.fDAC(r) = f3;
    co2 = f1*A.co2Ferm + f2*A.co2Flue + f3*A.co2DAC;
    ef  = P.grid.ef0(c)*(1 - P.grid.efDecl)^(t-1);
    cp  = ap_carbon_price(P, c, yr);
    carb = P.pol.carbonMult*cp*Ay.eUnit*(1 - ded)*ef;
    wp = P.water.price(c)*(1 + (P.water.stressMult - 1)*isfinite(D.waterCap(r)));
    o = struct('price', pe, 'util', util, 'cum', S.cum, 'year', yr, 'co2', co2, ...
               'capCharge', S.capCharge(r), 'eUnit', [], 'carbon', carb, 'water', wUse*wp);
    c1 = ap_art_cost(A, P.rDisc, o);
    cVar(r) = c1.variable;
    o.util = A.uNormal;
    c2 = ap_art_cost(A, P.rDisc, o);
    cFull(r) = c2.total;
end
end
