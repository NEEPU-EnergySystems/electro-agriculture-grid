function Yp = ap_wm_predict(WM, X)
%AP_WM_PREDICT World-model prediction (X: n x nx physical features; Yp: n x 4 normalized outputs)
Xs = ((X - WM.mx)./WM.sx)';
if strcmp(WM.type, 'linear')
    Ys = ([ones(size(X,1),1), Xs'])*WM.Wlin;
else
    Ys = ap_mlp('forward', WM.net, Xs)';
end
Yp = Ys.*WM.sy + WM.my;
end
