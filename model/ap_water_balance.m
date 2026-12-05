function W = ap_water_balance(S, D, P, A, area, drought)
%AP_WATER_BALANCE Competition of irrigation and electrolysis water use under a common water cap
R = D.R;
wUse = A.mMeOH/A.Y*A.mH2perMeOH*P.water.h2o + P.art.processWater;
W.art  = S.Ks*P.art.uNormal*wUse/1000;
W.need = area(:,1).*D.irrShare.*D.irrM3Ha.*(1 + P.water.droughtNeed*drought)/1000;
cap = D.waterCap*P.water.capMult;
W.irr = W.need;
W.phi = ones(R,1);
lim = isfinite(cap);
W.irr(lim) = min(W.need(lim), max(cap(lim) - W.art(lim), 0));
ok = W.need > 1e-9;
W.phi(ok) = W.irr(ok)./W.need(ok);
W.cut = 1 - W.phi;
W.yieldF = 1 - D.irrShare.*W.cut*(1 - P.water.dryYield);
end
