function [sSpare, sShip, sImp] = ap_wm_slopes(WM, x)
%AP_WM_SLOPES Finite-difference slopes of required firm capacity to takeover, shipment and import features
k = [WM.featIdx.spare, WM.featIdx.ship, WM.featIdx.imp];  dl = 1e-2;
X = repmat(x, 4, 1);
for q = 1:3; X(q+1,k(q)) = X(q+1,k(q)) + dl*WM.sx(k(q)); end
Y = ap_wm_predict(WM, X);
F = Y(:,1) + Y(:,2);
s = (F(2:4) - F(1))'./(dl*WM.sx(k));
sSpare = s(1);  sShip = s(2);  sImp = s(3);
end
