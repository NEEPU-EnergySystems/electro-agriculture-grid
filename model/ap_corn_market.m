function [pCorn, S, flow] = ap_corn_market(S, D, P, SC, outCorn, t, protectOn)
%AP_CORN_MARKET Maize prices in China and the US: isoelastic demand, feed demand, farm hoarding, state reserve and tariff-rate quota
cn = D.country;  yS = P.proc.yS;
pCorn = zeros(1,2);
flow = struct('imp', 0, 'buy', 0, 'sell', 0, 'hold', zeros(1,2), 'release', zeros(1,2), 'nonProc', zeros(1,2));
holdR = zeros(D.R,1);
order = [2 1];
for c = order
    ic = cn == c;
    out = sum(outCorn(ic));
    rel = sum(S.farmStock(ic))*(1 - P.beh.storeLoss);
    nonProc = ap_nonproc_demand(P, SC, c, t);
    dem = nonProc + sum(S.qaLag(ic))/yS;
    p0  = D.price0.corn(c);
    epsD = P.agri.eps;
    if c == 2; epsD = P.pol.epsUS; end
    price = @(s) min(max(p0*(max(s,1e-6)/max(dem,1e-6))^(-1/epsD), ...
                 P.agri.cornPriceBounds(1)*p0), P.agri.cornPriceBounds(2)*p0);
    h = 0;
    if P.beh.on
        pHarv = price(out + rel);
        pExp  = mean(S.pCropLR(ic,1));
        h = P.beh.storeMax(c)*min(1, P.beh.storeK*max(0, pExp/pHarv - 1));
    end
    sup = out*(1 - h) + rel;
    holdR(ic) = outCorn(ic)*h;
    flow.hold(c) = out*h;  flow.release(c) = rel;  flow.nonProc(c) = nonProc;
    praw = price(sup);
    adj = 0;
    if c == 1
        if protectOn && P.pol.rsvOn(c)
            if praw < P.pol.rsvBuyTrig*p0
                q = min(P.pol.rsvRate*sup, max(P.pol.rsvMax*sup - S.rsv, 0));
                S.rsv = S.rsv + q;  adj = adj - q;  flow.buy = q;
            elseif praw > P.pol.rsvSellTrig*p0
                q = min(P.pol.rsvRate*sup, S.rsv);
                S.rsv = S.rsv - q;  adj = adj + q;  flow.sell = q;
            end
        end
        parity = pCorn(2) + P.pol.freight;
        p1 = price(sup + adj);
        if P.pol.tradeOpen && p1 > parity
            sStar = dem*(parity/p0)^(-epsD);
            q = min(P.pol.trq(1), max(sStar - sup - adj, 0));
            adj = adj + q;  flow.imp = q;
        end
    end
    pCorn(c) = price(sup + adj);
end
S.farmStock = holdR;
end

function d = ap_nonproc_demand(P, SC, c, t)
%AP_NONPROC_DEMAND Non-processing maize demand: feed use driven by population, income and meat saturation, with the hog cycle
fs = P.feed.share(c);
gPop = P.soc.popGrowth(c);  gGdp = P.soc.gdpGrowth(c);
idx = 1;
for k = 1:t-1
    idx = idx*(1 + gPop + P.feed.meatElast(c)*gGdp*exp(-(k-1)/P.feed.satYears(c)));
end
hog = 1 + P.feed.hogCycle(c)*sin(2*pi*t/P.feed.hogPeriod + SC.rnd.hogPh);
other = (1 + P.agri.cornDemGrowth(c))^(t-1);
d = P.agri.cornNonProc0(c)*(fs*idx*hog + (1 - fs)*other);
end
