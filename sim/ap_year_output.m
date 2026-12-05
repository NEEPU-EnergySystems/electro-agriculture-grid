function Y = ap_year_output(C, D, P, S, A, t, Gs, gEs, qa, qs, pS, pCorn, margin, outKt, dem, demNet, ...
                            mandDual, unserved, shareNow, cVar, cFull, fFerm, deficit, supportCost, ...
                            irrMWh, cflow, cinfo, shipCap, ex)
R = D.R;  cn = D.country;
if nargin < 29; ex = struct(); end
Y.areaCorn  = S.area(:,1);   Y.areaGrain = sum(S.area(:,1:3), 2);  Y.cornOut = outKt(:,1);
Y.qa = qa;  Y.qs = qs;  Y.pS = pS;  Y.margin = margin;
Y.procActive = S.procActive;  Y.procIdle = S.procIdle;  Y.procDism = S.procDism;
Y.Ks = S.Ks;  Y.firm = S.firm;  Y.Kw = S.Kw;  Y.Ksol = S.Ksol;
Y.capCharge = S.capCharge;  Y.cVar = cVar;  Y.cFull = cFull;  Y.fFerm = fFerm;
Y.dem = dem;  Y.demNet = demNet;  Y.deficit = deficit;  Y.shipCap = shipCap;
fl = {'F','F0','Fnb','dF','dFnb','Cme','Cem','sigma','sigShip','Bp','Bi','Bs','Bo','Fw','Fs','bind','sigImp', ...
      'nodePk0','nodePkEv','nodePkEvNb','nodePkTyp','nodeReinf','nodeReinfNb','nodeArt'};
for i = 1:numel(fl)
    Y.(fl{i}) = cellfun(@(g) ap_getf(g, fl{i}), Gs);
end
Y.peak = cellfun(@(g) g.peak, gEs);
Y.mutual = Y.Cme./max(Y.dFnb, 1e-6).*(Y.dFnb > 1);
Y.cover  = min(Y.Cem./max(0.25*qa*1000, 1), 1).*(qs > 0);
F0s = Y.F0;  F0s(~isfinite(F0s)) = 0;  CmeS = Y.Cme;  CmeS(~isfinite(CmeS)) = 0;
Y.jointE = CmeS./max(F0s, 1);
Y.jointM = min(Y.Cem./max(dem*1000/4, 1), 1);
Y.jointIdx = Y.jointE + Y.jointM;
Y.matBuffer = ap_exv(ex, 'spare', R) + max(S.Ks*P.art.uMaxAnnual.*S.artAvail - qs, 0);
Y.firmCalib = zeros(R,1);  if isfield(S, 'firmCalib'); Y.firmCalib = S.firmCalib; end
if isfield(S, 'procFlow')
    Y.procBuild = S.procFlow(:,1);  Y.procToIdle = S.procFlow(:,2);  Y.procRestart = S.procFlow(:,3);
else
    Y.procBuild = zeros(R,1);  Y.procToIdle = zeros(R,1);  Y.procRestart = zeros(R,1);
end
Y.capPaid = S.capCharge.*qs*1000/1e8;
ef = P.grid.ef0(cn)'.*(1 - P.grid.efDecl).^(t-1);
ded = P.art.dedRE*(~D.demandOnly);
Y.elecArt  = qs*1000*A.eUnit;   % MWh
Y.co2Use   = qs*A.mMeOH/A.Y*A.mCO2perMeOH;
Y.emisArt  = Y.elecArt.*(1 - ded).*ef(:)/1000;
wUse = A.mMeOH/A.Y*A.mH2perMeOH*P.water.h2o + P.art.processWater;
Y.waterArt = qs*wUse/1000;
Y.irrMWh   = irrMWh;
Y.waterIrr = ap_exf(ex, 'water', 'irr', R);  Y.waterCut = ap_exf(ex, 'water', 'cut', R);
Y.artAvail = S.artAvail;  Y.artStrand = S.artStrand;
Y.strandF  = ap_exv(ex, 'strandF', R);
Y.fFlue = ap_exf(ex, 'src', 'fFlue', R);  Y.fDAC = ap_exf(ex, 'src', 'fDAC', R);  Y.peArt = ap_exf(ex, 'src', 'pe', R);
Y.cropland = S.cropland;  Y.landLoss = ap_exv(ex, 'landLoss', R);
Y.hhShare = S.prodW(:,2) + S.prodW(:,5);
Y.farmStock = S.farmStock;  Y.procure = ap_exv(ex, 'procure', R);
Y.impCap = ap_exv(ex, 'impCap', R);  Y.drought = ap_exv(ex, 'drought', R);
Y.pCorn = pCorn(:);  Y.mandDual = mandDual(:);  Y.unserved = unserved(:);
Y.share = shareNow(:);  Y.cum = S.cum;  Y.rsv = S.rsv;  Y.cornImp = cflow.imp;
inc = [0 0];  if isfield(ex, 'income'); inc = ex.income; end
Y.income = inc(:)/1e5;
Y.subMult = S.pol.subMult(:);  Y.shareAdj = S.pol.shareAdj(:);  Y.floorMult = S.pol.floorMult(:);
Y.cornHold = cflow.hold(:);  Y.nonProc = cflow.nonProc(:);
Y.foodSelf = zeros(2,1);  Y.energyGap = zeros(2,1);
for c = 1:2
    ic = cn == c;
    Y.foodSelf(c)  = (sum(qa(ic)) + sum(qs(ic)) + sum(dem(ic) - demNet(ic)))/max(sum(dem(ic)), 1e-9);
    Y.energyGap(c) = sum(deficit(ic))/max(sum(Y.peak(ic)), 1);
end
cF = P.grid.cF(cn)';  cF = cF(:);
Y.costFirm    = sum(cF.*Y.F)/1e8;
Y.costDeficit = P.grid.deficitPenalty*sum(cF.*deficit)/1e8;
qsC = [sum(qs(cn==1)) sum(qs(cn==2))];
Y.costSubsidy = sum(max(mandDual(:),0).*qsC(:))*1000/1e8;
Y.costSupport = supportCost/1e8;
Y.costUnserved = sum(unserved)*1000*P.soc.starchValue/1e8;
Y.costIdle    = ap_exs(ex, 'idleCost')/1e8;
Y.costStrandF = P.grid.strandCost*sum(cF.*Y.strandF)/1e8;
Y.costStrandArt = sum(S.artStrand)*1000*ap_exs(ex, 'cFullMean')*P.art.uNormal/1e8;
Y.cost = Y.costFirm + Y.costDeficit + Y.costSubsidy + Y.costSupport + Y.costUnserved + ...
         Y.costIdle + Y.costStrandF + Y.costStrandArt;
Y.infeas = ap_exv(ex, 'infeas', numel(Y.F));
Y.coordIter = cinfo.iter(:);  Y.coordGap = cinfo.gap(:);
Y.coordLB = cinfo.LB;  Y.coordUB = cinfo.UB;
end

function v = ap_getf(g, f)
if isfield(g, f) && ~isempty(g.(f)); v = g.(f); else; v = NaN; end
end
function v = ap_exv(ex, f, R)
if isfield(ex, f); v = ex.(f)(:); else; v = zeros(R,1); end
end
function v = ap_exf(ex, f, g, R)
if isfield(ex, f) && isfield(ex.(f), g); v = ex.(f).(g)(:); else; v = zeros(R,1); end
end
function v = ap_exs(ex, f)
if isfield(ex, f); v = ex.(f); else; v = 0; end
end
