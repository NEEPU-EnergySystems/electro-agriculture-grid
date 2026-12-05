function G = ap_wm_guarantee(WM, P, gW, gT, gS)
%AP_WM_GUARANTEE Two-way security indicators computed with the world model (same outputs as ap_guarantee)
if nargin < 5; gS = []; end
G = ap_wm_event(WM, gW, gT);
G.Fw = G.F;  G.Fs = NaN;  G.bind = 1;
if ~isempty(gS)
    G2 = ap_wm_event(WM, gS, gT);
    Fw = G.F;  Fs = G2.F;
    F0 = max(G.F0, G2.F0);  Fnb = max(G.Fnb, G2.Fnb);
    if Fs > Fw; G = G2; G.bind = 2; else; G.bind = 1; end
    G.Fw = Fw;  G.Fs = Fs;
    G.F0 = F0;  G.Fnb = max(Fnb, G.F);
    G.dF = max(G.F - G.F0, 0);  G.dFnb = max(G.Fnb - G.F0, 0);  G.Cme = max(G.Fnb - G.F, 0);
end
end

function G = ap_wm_event(WM, gE, gT)
x  = ap_wm_features(gE, gT);
y  = ap_wm_predict(WM, x);
pk = gE.peak;  eU = gE.A.eUnit;  H = gE.H;
G.flag = 1;
G.F0  = max(y(1), 0)*pk;
G.dF  = max(y(2), 0)*pk*(gE.Ks > 1e-9);
G.F   = G.F0 + G.dF;
G.Cme = max(y(3), 0)*pk*(gE.Ks > 1e-9);
G.Fnb = G.F + G.Cme;
G.dFnb = G.dF + G.Cme;
G.Cem = max(y(4), 0)*gE.Ks*1000/4;
[sS, sP, sI] = ap_wm_slopes(WM, x);
G.sigma    = max(-sS, 0)*1000*eU/8760;
G.sigShip  = max(-sP, 0)*1000*eU/8760;
G.sigShipT = max(-sP, 0)*eU/H;
G.sigImp   = max(-sI, 0);
G.sigInv = NaN;  G.Bp = NaN;  G.Bi = NaN;  G.Bs = NaN;  G.Bo = NaN;
end
