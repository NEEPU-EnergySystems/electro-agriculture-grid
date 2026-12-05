function [F, sShip, sImp] = ap_eval_F(C, P, gE, ship, imp, guarMode, WM)
%AP_EVAL_F Required firm capacity and its slopes for given shipment takeover (t) and import capacity (MW)
gE.shipCap = ship;  gE.impCap = imp;
if strcmp(guarMode, 'exact')
    r = ap_grid_lp(C, P, gE, 'minF');
    F = r.F;  sShip = r.sigShip;  sImp = r.sigImp;
else
    [F, sShip, sImp] = ap_wm_F(WM, P, gE);
end
end
