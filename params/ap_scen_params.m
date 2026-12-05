function P = ap_scen_params(P, SC)
%AP_SCEN_PARAMS Scenario adjustments of parameters (technology, demand, carbon price, trade, grid transition, event severity, sensitivity)
% Technology level
k = find(strcmp(P.techLevels.name, SC.tech), 1);
if isempty(k); k = 2; end
P.art.Y       = P.techLevels.Y(k);
P.art.minLoad = P.techLevels.minLoad(k);
P.art.tankH   = P.techLevels.tankH(k);
P.art.LRbio   = P.techLevels.LRbio(k);
P.art.bBio    = -log2(1 - P.art.LRbio);
P.art.elyDecline = P.techLevels.elyDecl(k);
% Social demand
switch SC.demand
    case 'low';  P.soc.demandMult = 0.5;
    case 'high'; P.soc.demandMult = 1.5;
    otherwise;   P.soc.demandMult = 1.0;
end
P.mkt.growth = (P.soc.popGrowth + P.soc.elast.*P.soc.gdpGrowth)*P.soc.demandMult;
% Carbon price and trade
P.pol.carbonMult = SC.carbon;
P.pol.tradeOpen  = SC.tradeOpen;
% Grid transition
if strcmp(SC.gridPath, 'fastRE')
    P.grid.reAddMult = 2.0;  P.grid.retireMult = 2.0;
end
P.grid.eventCFscale = SC.eventScale;
% Climate trend
kc = find(strcmp(P.clim.levels.name, SC.climate), 1);
if isempty(kc); kc = 1; end
P.clim.droughtAmp = P.clim.levels.amp(kc);
P.clim.heatLoad   = P.clim.levels.heat(kc);
P.clim.hydroDecl  = P.clim.levels.hydro(kc);
% Summer events, water, institutional response, technology risk, planting behaviour
P.summer.cfScale = SC.summerScale;
P.water.capMult  = SC.waterCap;
P.polr.on = SC.polResp;
P.risk.on = SC.techRisk;
P.beh.on  = SC.behavior;
P.beh.energyIdx = SC.energyIdx;
% Global sensitivity perturbations (field.subfield = value)
if isfield(SC, 'override') && ~isempty(SC.override)
    f = fieldnames(SC.override);
    for i = 1:numel(f)
        parts = strsplit(f{i}, '__');
        P.(parts{1}).(parts{2}) = SC.override.(f{i});
    end
    if isfield(SC.override, 'art__LRbio'); P.art.bBio = -log2(1 - P.art.LRbio); end
    P.mkt.growth = (P.soc.popGrowth + P.soc.elast.*P.soc.gdpGrowth)*P.soc.demandMult;
end
end
