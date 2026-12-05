function v = ap_wm_eval(WM, SM, iv)
%AP_WM_EVAL Validation errors of the world model: firm capacity, takeover capacity and dual slopes
X = SM.X(iv,:);  Yt = SM.Y(iv,:);  Dt = SM.D(iv,:);
Yp = ap_wm_predict(WM, X);
v.maeF   = mean(abs((Yp(:,1) + Yp(:,2)) - (Yt(:,1) + Yt(:,2))));
v.maeCme = mean(abs(Yp(:,3) - Yt(:,3)));
k = WM.featIdx.spare;  dl = 1e-2;
Xp = X;  Xp(:,k) = Xp(:,k) + dl*WM.sx(k);
Yq = ap_wm_predict(WM, Xp);
slope = ((Yq(:,1) + Yq(:,2)) - (Yp(:,1) + Yp(:,2)))/(dl*WM.sx(k));
eU = X(:,end)*15;
sigHat = -slope*1000.*eU/8760;  sigTrue = -Dt(:,1)*1000.*eU/8760;
v.maeSigma = mean(abs(sigHat - sigTrue));
v.Fpred = (Yp(:,1) + Yp(:,2)).*SM.raw(iv,8);
v.Ftrue = SM.raw(iv,1);
v.sigPred = sigHat;  v.sigTrue = sigTrue;
end
