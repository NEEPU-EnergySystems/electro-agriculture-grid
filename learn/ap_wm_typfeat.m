function tf = ap_wm_typfeat(gT)
%AP_WM_TYPFEAT Features of the typical (growing-season) week
pk = gT.peak;
netT = gT.load - gT.cfw*gT.Kw - gT.cfs*gT.Ksol;
tf = [mean(gT.load)/pk, mean(gT.cfw), mean(gT.cfs), max(netT)/pk, gT.Ffix/pk];
end
