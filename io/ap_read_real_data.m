function D = ap_read_real_data(C)
%AP_READ_REAL_DATA Read the input data (format in README.md)
dd = C.dataDir;
T  = readtable(fullfile(dd, 'regions.csv'), 'TextType', 'string', 'Encoding', 'UTF-8');
D.R          = height(T);
D.name       = cellstr(T.name);
if any(strcmp(T.Properties.VariableNames, 'name_en')); D.nameEn = cellstr(T.name_en); else; D.nameEn = D.name; end
if any(strcmp(T.Properties.VariableNames, 'abbr')); D.abbr = cellstr(T.abbr); else; D.abbr = D.nameEn; end
D.geoKeys = cell(D.R,1);
for i = 1:D.R
    if any(strcmp(T.Properties.VariableNames, 'geo_keys')) && strlength(T.geo_keys(i)) > 0
        D.geoKeys{i} = cellstr(strsplit(T.geo_keys(i), ';'));
    else
        D.geoKeys{i} = D.name(i);
    end
end
D.country    = double(T.country == "US") + 1;
D.lat        = T.lat;            D.lon = T.lon;
D.farmType   = T.farm_type;
D.demandOnly = logical(T.demand_only);
D.neSubsidy  = logical(T.ne_subsidy);
D.cropland   = T.cropland_kha;   D.grainFloor = T.grain_floor_kha;
D.prodW      = [T.w_state T.w_household T.w_coop T.w_largecom T.w_small];
D.prodW      = D.prodW ./ max(sum(D.prodW,2), 1e-9);
D.procCap0   = T.proc_cap_kt_corn;  D.procUtil0 = T.proc_util;
D.starchDem0 = T.starch_demand_kt;  D.ethCO2   = T.ethanol_co2_kt;
D.grid.firm  = T.firm_MW;   D.grid.wind  = T.wind_MW;   D.grid.solar = T.solar_MW;
D.grid.storMW = T.stor_MW;  D.grid.storMWh = T.stor_MWh; D.grid.peak = T.peak_MW;
if any(strcmp(T.Properties.VariableNames, 'node_share')); D.nodeShare = T.node_share; end
D.grid.impShare = T.imp_share;  D.grid.windAdd = T.wind_add_MW;
D.grid.solarAdd = T.solar_add_MW;  D.grid.firmRetire = T.firm_retire;
D.elecPrice  = T.elec_price;     D.elecPriceRE = T.elec_price_re;
D.otherStarch0 = ap_opt(T, 'other_starch_kt', 0);
D.irrShare     = ap_opt(T, 'irr_share', 0);
D.irrKWhHa     = ap_opt(T, 'irr_kwh_ha', 0);
D.cornAreaCap  = ap_opt(T, 'corn_area_cap_kha', inf);
D.irrM3Ha      = ap_opt(T, 'irr_m3_ha', 0);
D.waterCap     = ap_opt(T, 'water_cap_Mm3', inf);
D.zone         = ap_opt(T, 'zone', 0);
D.zone(D.zone == 0) = 100*D.country(D.zone == 0);
D.grid.hydro   = ap_opt(T, 'hydro_MW', 0);
D.grid.coalShare = ap_opt(T, 'coal_share', 0.5);
D.flueCO2      = ap_opt(T, 'flue_co2_kt', NaN);
nf = isnan(D.flueCO2);
D.flueCO2(nf)  = D.grid.coalShare(nf).*D.grid.firm(nf)*4500*0.85/1000*0.15;

D.crops = {char([29577 31859]),char([22823 35910]),char([23567 40614]),char([32463 27982 20316 29289])};
cropKey = string(D.crops);
Tc = readtable(fullfile(dd, 'crops.csv'), 'TextType', 'string', 'Encoding', 'UTF-8');
D.area0 = zeros(D.R,4); D.yield0 = zeros(D.R,4); D.cost0 = zeros(D.R,4);
for i = 1:height(Tc)
    r = find(strcmp(D.name, Tc.name(i)));
    c = find(cropKey == Tc.crop(i));
    if isempty(r) || isempty(c)
        warning('crops.csv row %d: region or crop not matched; skipped.', i); continue;
    end
    D.area0(r,c) = Tc.area_kha(i); D.yield0(r,c) = Tc.yield_t_ha(i); D.cost0(r,c) = Tc.cost_yuan_ha(i);
end

Tp = readtable(fullfile(dd, 'prices.csv'), 'TextType', 'string', 'Encoding', 'UTF-8');
items = ["corn","soy","wheat","cashRev","starch","glutenFeed","glutenMeal","cornOil","procCost"];
for k = 1:numel(items); D.price0.(char(items(k))) = nan(1,2); end
for i = 1:height(Tp)
    c = double(Tp.country(i) == "US") + 1;
    fld = char(Tp.item(i));
    D.price0.(fld)(c) = Tp.value(i);
end
for k = 1:numel(items)
    assert(all(~isnan(D.price0.(char(items(k))))), 'prices.csv lacks %s', char(items(k)));
end

S1 = load(fullfile(dd, 'profiles.mat'));
D.prof = S1;
S2 = load(fullfile(dd, 'yield_anomaly.mat'));
D.yieldAnom = S2.yieldAnom;
D.Wy = size(D.yieldAnom, 3);
assert(size(D.prof.eventLoad,3) == D.Wy, 'Weather years of profiles and yield anomalies must agree');
D.source = 'real';
fh = fullfile(dd, 'hist.mat');
if exist(fh, 'file'); D.hist = load(fh); D.hist.synthetic = false; end
fp = fullfile(dd, 'agri_panel.mat');
if exist(fp, 'file'); D.panel = load(fp); end
end

function v = ap_opt(T, name, def)
if any(strcmp(T.Properties.VariableNames, name))
    v = T.(name);
    v(isnan(v)) = def;
else
    v = def*ones(height(T),1);
end
end
