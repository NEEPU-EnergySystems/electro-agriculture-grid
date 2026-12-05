function x = ap_wm_features(gE, gT)
%AP_WM_FEATURES Input features of the regional world model (normalized by regional peak)
A = gE.A;  pk = gE.peak;  H = gE.H;  eU = A.eUnit;
Ks = gE.Ks;
util = 0;
if Ks > 1e-9; util = min(A.uNormal, gE.qsRate/Ks); end
netE = gE.load - gE.cfw*gE.Kw - gE.cfs*gE.Ksol;
if isempty(gT)
    tf = gE.typFeat;
else
    tf = ap_wm_typfeat(gT);
end
hMW = 0;  hE = 0;
if isfield(gE, 'hydroMW'); hMW = gE.hydroMW; hE = gE.hydroE; end
isS = double(isfield(gE, 'kind') && strcmp(gE.kind, 'summer'));
x = [Ks*1000*eU/8760/pk, util, gE.spareP/H*eU/pk, gE.inv/H*eU/pk, gE.shipCap/H*eU/pk, ...
     gE.Kw/pk, gE.Ksol/pk, gE.storMW/pk, gE.storMWh/pk/24, gE.impCap/pk, ...
     mean(gE.load)/pk, min(gE.load)/pk, mean(gE.cfw), mean(gE.cfs), mean(netE)/pk, max(netE)/pk, ...
     tf, hMW/pk, hE/H/pk, isS, A.minLoad, A.tankH/168, A.Y, eU/15];
end
