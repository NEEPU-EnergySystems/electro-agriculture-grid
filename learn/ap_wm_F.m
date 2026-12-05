function [F, sShip, sImp] = ap_wm_F(WM, P, gE)
%AP_WM_F Required firm capacity under the world model and its slopes to shipments (MW per t) and imports (MW per MW)
x = ap_wm_features(gE, []);
y = ap_wm_predict(WM, x);
F = (max(y(1),0) + max(y(2),0)*(gE.Ks > 1e-9))*gE.peak;
[~, sP, sI] = ap_wm_slopes(WM, x);
sShip = max(-sP, 0)*gE.A.eUnit/gE.H;
sImp  = max(-sI, 0);
end
