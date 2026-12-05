function P = ap_params(C, D)
%AP_PARAMS Parameter library
%  Sources are given next to each parameter
P.rDisc = C.rDisc;
P.fx    = C.fx;

%% ================= Electro-agriculture (CO2 – methanol – multi-enzyme – starch) =================
A.mMeOH       = 6*32.042/162.141;   % t methanol per t starch: alcohol-oxidase route 6CH3OH -> C6H10O5
A.mCO2perMeOH = 44.010/32.042;   % t CO2 per t methanol: CO2 + 3H2 -> CH3OH + H2O
A.mH2perMeOH  = 3*2.016/32.042;   % t H2 per t methanol
A.Y           = 0.90;   % Carbon yield from methanol to starch (scanned 0.70–0.95)
A.eH2         = 52.8;   % MWh per t H2; 2026 DC consumption 4.4 kWh/Nm3 x 1.08
A.eH2_2028    = 50.4;   % Mass-produced equipment below 4.2 kWh/Nm3 DC by 2028
A.eH2Decl     = 0.15;   % Annual decline after 2028
A.eH2Floor    = 47.0;   % Lower bound
A.eCO2        = 0.12;   % MWh per t CO2, capture and compression from concentrated sources
A.eMeOHsyn    = 0.20;   % MWh per t methanol, compression of the synthesis loop
A.eBio        = 0.50;   % MWh per t starch, mixing and temperature control of the biological stage
A.eSep        = 0.80;   % MWh per t starch, electricity equivalent of separation and drying
A.uNormal     = 0.85;   % Normal load ratio of the biological stage
A.uMaxAnnual  = 0.95;   % Maximum annual availability
A.uEly        = 0.60;   % Electrolysis oversized at 0.6 utilization, giving flexibility together with the methanol buffer
A.minLoad     = 0.40;   % Minimum load of the biological stage (scanned 0.2–0.7)
A.bioOver     = 1.10;   % Short-term overload ratio of the biological stage
A.tankH       = 72;   % Methanol tank capacity (hours of full biological-stage feed)
A.storeDays   = 11;   % Days of finished-starch stock: weekly finished stocks of starch producers 1.05–1.34 Mt (2025, Ruida Futures corn industry daily),
%   2024 maize starch output 37.99 Mt (China Starch Industry Association), i.e. 10–13 days; electro-agriculture follows the same practice
A.capexEly0   = 5.8e6;   % CNY per MW; alkaline electrolysis systems in China about 0.8–1.0 million USD per MW
A.elyDecline  = 0.05;   % Annual decline
A.capexElyFloor = 3.0e6;   % CNY per MW
A.capexMeOH   = 4000;   % CNY per (t methanol per year), CO2 hydrogenation unit
A.omFrac      = 0.03;   % Annual O&M as a share of investment
A.life        = 20;   % Lifetime (years)
A.buildLag    = 2;   % Construction lag (years)
A.co2Ferm     = 150;   % CNY per t, concentrated CO2 from ethanol fermentation
A.co2Flue     = 350;   % CNY per t, CO2 captured from flue gas
A.pilotTotal  = 25000;   % CNY per t, pilot cost 20–30 CNY per kg
A.pilotE      = 20;   % MWh per t, pilot electricity use
A.pilotPrice  = 0.75;   % CNY per kWh, pilot electricity price
A.pilotUtil   = 0.70;   % Pilot load ratio
A.pilotCum    = 0.1;   % kt, cumulative pilot scale
A.cum0        = 1.0;   % kt, cumulative capacity in 2026
A.LRbio       = 0.18;   % Learning rate of the biological stage (scanned 0.10–0.25)
A.bBio        = -log2(1 - A.LRbio);
A.residFloor  = 600;   % CNY per t, floor of the biological-stage cost
A.residFixShare = 0.6;   % Fixed share of the biological-stage cost spread over the load ratio
A.dedRE       = 0.70;   % Share of electricity from dedicated renewables (Kangping: 300 MW wind and 100 MW solar)
A.processWater = 5;   % m3 per t starch, process and cooling make-up water
A.co2DAC      = 1500;   % CNY per t, direct air capture when concentrated and flue-gas sources are short
A.topK        = 3;   % Number of regions per country receiving new electro-agriculture capacity
A.kappa       = 8;   % Amplification of cost differences in siting concentration
A.residPilot  = 0;
% Biological-stage cost (enzymes, cofactors, equipment and O&M) derived from the pilot total cost
o = struct('price', A.pilotPrice, 'util', A.pilotUtil, 'cum', A.pilotCum, 'year', 2026, ...
           'co2', A.co2Flue, 'capCharge', 0, 'eUnit', A.pilotE);
c0 = ap_art_cost(A, P.rDisc, o);
fac = A.residFixShare*A.uNormal/A.pilotUtil + (1 - A.residFixShare);
A.residPilot = max((A.pilotTotal - (c0.total - c0.resid))/fac, A.residFloor);
P.art = A;

%% ================= Photosynthetic agriculture =================
% Farm operators: state farms, family farms, cooperatives, large commercial farms, small farms
P.agri.typeName  = {'State farms','Family farms','Cooperatives','Large commercial farms','Small farms'};
P.agri.lambda    = [0.15 0.45 0.35 0.55 0.40];   % Speed of planting adjustment (replaced by panel-data learning)
P.agri.phi       = [0.30 0.80 0.60 0.40 0.70];   % Dependence on last-year prices (adaptive expectations)
P.agri.theta     = [0.6 1.0 0.8 1.2 0.9]*1e-4;   % Profit sensitivity (per CNY per ha)
P.agri.rotInertia = 0.5;   % Inertia of rotation and specialization
P.agri.yieldTrend = 0.008;   % Yield trend (per year)
P.agri.eps       = 0.35;   % Absolute price elasticity of maize demand
P.agri.cornPriceBounds = [0.6 1.8];   % Bounds relative to the base price
P.agri.cornDemGrowth = [0.012 0.005];   % Annual growth of non-processing maize demand
P.agri.subCornNE = 1500;   % CNY per ha, maize producer subsidy in northeast China
P.agri.subSoyNE  = 3750;   % CNY per ha, soybean producer subsidy in northeast China
P.agri.wheatMSP  = 2380;   % CNY per t, minimum purchase price of wheat
P.agri.plcRef    = [4.10/0.0254 10.00/0.0272 6.35/0.0272]*C.fx;   % US PLC reference price converted to CNY per t
P.agri.plcShare  = 0.85;   % PLC paid on 85% of base acres
P.agri.priceSd   = 0.08;   % Price disturbances of soybean, wheat and cash crops
% Base non-processing maize demand (base-year market clears at the base price)
for c = 1:2
    idx = D.country == c;
    sup0 = sum(D.area0(idx,1).*D.yield0(idx,1));
    proc0 = sum(D.procCap0(idx).*D.procUtil0(idx));
    P.agri.cornNonProc0(c) = max(sup0 - proc0, 0.2*sup0);
end

%% ================= Starch processing (wet milling) =================
P.proc.yS  = 0.65;   % t commercial starch per t maize (31.5 lb dry starch per bushel at 14% moisture)
P.proc.yCo = [0.223 0.0446 0.0286];   % Gluten feed, gluten meal and corn oil, t per t maize
P.proc.coprodCredit = P.proc.yCo(1)*D.price0.glutenFeed + P.proc.yCo(2)*D.price0.glutenMeal ...
                    + P.proc.yCo(3)*D.price0.cornOil;   % CNY per t maize
P.proc.uMax         = 0.95;
P.proc.lossYears    = 2;   % Consecutive loss years that trigger idling
P.proc.idleRate     = 0.15;   % Annual share moved to idle
P.proc.restartRate  = 0.5;   % Share of idle capacity restarted when profitable
P.proc.dismantleYears = 3;   % Mean years from idling to dismantling
P.proc.gainYears    = 2;   % Consecutive profitable years that trigger rebuilding
P.proc.rebuildTrigger = 80;   % CNY per t maize
P.proc.rebuildRate  = 0.10;   % Annual share of the rebuilding gap
P.proc.rebuildLag   = 3;   % Rebuilding lag (years)
P.proc.invDays      = 11;   % Days of starch stock held by processors (same industry statistic as A.storeDays)
P.proc.ethSens      = 0.8;   % Sensitivity of ethanol utilization to the maize price

%% ================= Starch market =================
P.mkt.U        = 5;
P.mkt.segName  = {'Starch sugar','Paper and textiles','Food','Pharmaceuticals and chemicals','Other'};
P.mkt.share    = [0.45 0.15 0.20 0.10 0.10;   % China
                  0.55 0.20 0.15 0.05 0.05];   % United States
P.mkt.wtpFactor = [1.00 1.02 1.05 1.40 0.95];   % Willingness to pay relative to the base price
P.mkt.tier2Frac = 0.15;  P.mkt.tier2WTP = 0.80;
P.mkt.tier1WTP = 1.50;   % Reservation price multiple of essential demand (prices rise rather than demand collapsing in shortage)
P.mkt.fpIter   = 4;   % Fixed-point iterations of the joint maize–starch market
% Park (prefectural) node grid
P.node.parkMaxKt = 1000;   % kt starch per year, capacity limit of a single park
P.node.tieMult  = 1.30;   % Node tie-line and transformer capacity relative to node base peak (about 30% margin under N-1)
P.node.cReinf   = 800;   % CNY per kW, unit investment of 220 kV transformer and line reinforcement
P.node.crf      = 0.0888;   % Capital recovery factor (8%, 30 years)
% Targeted protection
P.pol.targetKm  = 1000;   % Takeover radius of electro-agriculture clusters (km); plants within it receive targeted protection
P.pol.targetMaxMult = 4;   % Maximum multiple of the targeted subsidy rate over the uniform rate (same total budget)
P.mkt.openYear = [2030 2028 2032 2026 2030;   % Years in which electro-agriculture starch enters each use (China)
                  2032 2030 2034 2026 2032];   % United States
P.mkt.shipFix  = [30 25];   % CNY per t
P.mkt.shipVar  = [0.15 0.12];   % CNY per (t km)
P.mkt.growth   = [0.025 0.010];   % Annual growth of starch demand
P.mkt.mandPenalty = 1e5;   % CNY per t, penalty for unmet responsibility

%% ================= Power grid =================
P.grid.avF      = 0.92;   % Availability of firm capacity
P.grid.cF       = [6.0e5 9.0e5];   % CNY per (MW year), annualized cost of firm capacity
P.grid.cImp     = 500;   % CNY per MWh, cost of imports
P.grid.cGen     = 1;   % CNY per MWh, small weight against degenerate solutions
P.grid.cBp      = 50;   % CNY per t, processing takeover
P.grid.cBi      = 20;   % CNY per t, stock release
P.grid.cBs      = 300;   % CNY per t, cross-regional shipment
P.grid.stockUse = 0.5;   % Share of finished stock above minimum working stock usable in long events (scanned 0.25–1.0; seasonal swing of industry stocks about 25% in 2025)
P.grid.etaC     = 0.95;  P.grid.etaD = 0.95;
P.grid.socEndFrac = 0.3;
P.grid.loadGrowth = [0.030 0.015];
P.grid.firmLag  = 3;
P.grid.planMargin = 0.05;
P.grid.storPerRE = 0.10;   % Storage ratio of new renewables (MW per MW)
P.grid.leadDays = 1;   % Days to prepare shipments
P.grid.railKmDay = 700;   % Daily rail distance
P.grid.reachKm  = 1500;   % Decay distance of cross-regional shipments
P.grid.shipShare = 0.5;   % Allocable share of spare processing in other regions
P.grid.ef0      = [0.55 0.37];   % Grid emission factor (tCO2 per MWh)
P.grid.efDecl   = 0.03;
P.grid.railKtYr = [20000 30000];   % kt per year, rail capacity available for emergency grain shipment
P.grid.eventCFscale = 1.0;   % Wind–solar scaling in long events (scenario)
P.grid.reAddMult = 1.0;   % Multiplier of annual renewable additions (grid transition scenario)
P.grid.retireMult = 1.0;   % Multiplier of firm-capacity retirement
P.grid.deficitPenalty = 3;   % Penalty on firm-capacity shortfall as a multiple of its annualized cost
P.grid.irrSeasonH = 2000;   % Hours of irrigation pumping

%% ================= Social demand (population and consumption) =================
P.soc.popGrowth  = [-0.002 0.004];   % Annual population growth (China, US)
P.soc.gdpGrowth  = [0.045 0.018];   % Annual growth of income per capita
P.soc.elast      = [0.6 0.3];   % Income elasticity of starch consumption
P.soc.demandMult = 1.0;   % Demand growth multiplier (scenario: low 0.5, medium 1, high 1.5)
P.soc.otherGrowth = 0.01;   % Annual growth of non-maize starch supply
P.soc.starchValue = 3000;   % CNY per t, social loss of unmet starch demand (food-security penalty)
P.mkt.growth = (P.soc.popGrowth + P.soc.elast.*P.soc.gdpGrowth)*P.soc.demandMult;

%% ================= Institutions =================
P.pol.rsvOn       = [true false];   % State maize reserve (China)
P.pol.rsvBuyTrig  = 0.92;   % Purchase when the price falls below this share of the base price
P.pol.rsvSellTrig = 1.12;   % Release when the price exceeds this share of the base price
P.pol.rsvRate     = 0.05;   % Maximum annual purchase or release as a share of output
P.pol.rsvMax      = 0.40;   % Reserve ceiling as a share of annual output
P.pol.rsv0        = 0.20;   % Initial reserve as a share of annual output
P.pol.trq         = [7200 0];   % kt, China maize import tariff-rate quota
P.pol.freight     = 400;   % CNY per t, freight and charges from the US to China
P.pol.epsUS       = 0.6;   % Elasticity of US maize demand (including exports)
P.pol.carbonPath  = {[2026 2035 2050; 80 200 400], [2026 2050; 0 0]};   % CNY per tCO2
P.pol.carbonMult  = 0;   % Carbon price applied to indirect emissions of grid purchases (scenario: 0, 1, 2)
P.pol.tradeOpen   = true;   % Whether import quotas are open (scenario)
P.pol.supportFixed = 150;   % CNY per t maize, processing retention subsidy under strong protection

% China imports at the quota in the base year; base non-processing demand includes quota imports so the base year clears at the base price
P.agri.cornNonProc0(1) = P.agri.cornNonProc0(1) + P.pol.trq(1);

%% ================= Resource limits and other starch =================
P.agri.irrSurge  = 2.0;   % Multiplier of irrigation electricity in shortfall years
P.agri.lambdaMult = 1.0;   % Multiplier of planting adjustment speed (sensitivity)

%% ================= Climate change (scenario climate: hist/warm/hot) =================
P.clim.droughtAmp = 0;   % Annual increase in yield-loss magnitude (hist 0, warm 0.015, hot 0.03)
P.clim.heatLoad   = 0;   % Annual increase of summer event load (share of peak; warm 0.002, hot 0.004)
P.clim.hydroDecl  = 0;   % Annual decline of inflow (warm 0.002, hot 0.004)
P.clim.levels.name = {'hist','warm','hot'};
P.clim.levels.amp  = [0 0.015 0.030];
P.clim.levels.heat = [0 0.002 0.004];
P.clim.levels.hydro = [0 0.002 0.004];

%% ================= Summer heat and drought events =================
P.summer.irrPeak     = 1.6;   % Irrigation pumping load in events relative to the irrigation-season mean
P.summer.stockFactor = 0.5;   % Pre-harvest (summer) maize stocks of processors and farms relative to winter
P.summer.droughtSpare = 1.0;   % Reduction of takeover feedstock by yield loss
P.summer.cfScale     = 1.0;   % Wind–solar scaling in summer events (scenario)
P.winter.droughtSpare = 0.5;   % Reduction of winter takeover feedstock by yield loss

%% ================= Water =================
P.water.h2o      = 15;   % m3 per t H2, feed water, treatment and cooling losses of electrolysis
P.water.price    = [4.0 1.0];   % CNY per m3, industrial water cost (China includes water resource tax)
P.water.stressMult = 3.0;   % Cost multiple of industrial water obtained through water-right transfer in water-scarce regions
P.water.dryYield = 0.60;   % Rain-fed yield ratio after irrigation curtailment
P.water.droughtNeed = 0.6;   % Irrigation demand multiplier in drought years
P.water.capMult  = 1.0;   % Water cap multiplier (scenario)

%% ================= Hydropower =================
P.hydro.droughtSens = 0.9;   % Inflow sensitivity to drought (magnitude of the 2022 Sichuan–Chongqing heat and drought)
P.hydro.winterCF    = 0.30;   % Mean output factor in the dry season (default, replaced by data)
P.hydro.summerCF    = 0.60;   % Mean output factor in the wet season

%% ================= Inter-regional transmission =================
P.trans.interZone = 0.04;   % UHV support from outside the grid area as a share of its peak
P.trans.lineAv    = 0.90;   % Corridor availability

%% ================= State-dependent institutions =================
P.polr.on         = true;
P.polr.selfTrig   = 0.97;   % Tighten protection when starch self-sufficiency falls below this value
P.polr.incomeTrig = 0.90;   % Raise subsidies when planting income falls below this share of the base year
P.polr.subStep    = 0.15;   % Annual step of the subsidy multiplier
P.polr.subMax     = 2.0;
P.polr.subMin     = 1.0;
P.polr.relax      = 0.05;   % Relaxation of the subsidy multiplier when conditions improve
P.polr.burdenTrig = [300 300];   % 10^8 CNY per year; slow the electro-agriculture responsibility when the implicit subsidy exceeds this value
P.polr.shareStep  = 0.08;
P.polr.shareMin   = 0.5;
P.polr.floorStep  = 0.01;   % Raise of the grain-area floor when self-sufficiency is insufficient
P.polr.floorMax   = 1.0;   % The floor does not exceed the base grain area

%% ================= Technology risk of electro-agriculture =================
P.risk.on         = true;
P.risk.delayProb  = 0.35;   % Delay probability of first scale-up projects
P.risk.delayMax   = 2;   % Maximum delay (years)
P.risk.scaleCum   = 200;   % kt; scale-up phase while global cumulative capacity is below this value
P.risk.outMean    = 0.05;   % Mean annual share of unplanned outage
P.risk.outSd      = 0.04;
P.risk.enzymeDays = 90;   % Mean service life of enzymes (days)
P.risk.swapDays   = 2;   % Outage days per replacement
P.risk.enzymeCost = 400;   % CNY per t starch, enzyme replacement cost (included in the biological-stage cost; used for scans)

%% ================= Electricity price formation =================
P.price.tightK    = 0.8;   % Pass-through of firm-capacity scarcity to purchase prices
P.price.reDecl    = 0.015;   % Annual decline of dedicated renewable purchase price
P.price.capY      = 1.8;   % Price cap multiplier

%% ================= Land use of solar =================
P.land.haPerMW    = 1.6;   % ha per MW, ground-mounted PV
P.land.cropFrac   = [0.08 0.30];   % Share of new PV on cropland (permanent basic farmland excluded in China)
P.land.agriPV     = 0.80;   % Share still cultivated under agrivoltaics
P.land.protectCut = 0.5;   % Further reduction of cropland use in China under farm protection

%% ================= Feed demand =================
P.feed.meatElast  = [0.45 0.10];   % Income elasticity of meat consumption
P.feed.satYears   = [15 60];   % Years over which the elasticity decays (consumption saturation)
P.feed.share      = [0.62 0.40];   % Feed share of non-processing maize demand
P.feed.hogCycle   = [0.03 0];   % Amplitude of the hog cycle on feed demand (about four years in China)
P.feed.hogPeriod  = 4;

%% ================= Planting behaviour (bounded rationality and heterogeneity) =================
% Operator order: state farms, family farms, cooperatives, large commercial farms, small farms
P.beh.on       = true;   % false gives the fully rational reference
P.beh.herd     = [0.05 0.40 0.25 0.10 0.35];   % Conformity: follows last-year planting changes in the same region
P.beh.risk     = [0.20 0.80 0.50 0.15 0.60];   % Risk aversion: deduction on the standard deviation of income
P.beh.infoSd   = [0.03 0.12 0.06 0.03 0.10];   % Information error of price expectations (relative)
P.beh.antic    = [0.30 0.10 0.25 0.60 0.10];   % Expectation of electro-agriculture expansion
P.beh.storeMax = [0.25 0.08];   % Farm hoarding: maximum share of current output retained (China, US)
P.beh.storeK   = 2.0;   % Hoarding response to prices below expectations
P.beh.storeLoss = 0.05;   % Storage loss of farms
P.beh.agingCN  = 0.012;   % Annual transfer of family-farm share in China (land transfer to cooperatives and state farms)
P.beh.consolUS = 0.004;   % Annual transfer of small-farm share in the US (to large commercial farms)
P.beh.fertShare = [0.30 0.25];   % Fertilizer share of planting cost
P.beh.fuelShare = [0.08 0.10];   % Diesel share
P.beh.fertCO2  = 0.0015;   % tCO2 per CNY of fertilizer (coal-based ammonia); carbon price passed to fertilizer cost
P.beh.energyIdx = 1.0;   % Energy price index (scenario; fertilizer and diesel follow it)
P.beh.revVarW  = 0.3;   % Smoothing weight of the income volatility index
P.beh.herdMult = 1.0;   % Conformity multiplier (sensitivity)
P.beh.riskMult = 1.0;   % Risk-aversion multiplier (sensitivity)

%% ================= Processing behaviour =================
P.proc.radiusKm  = 300;   % Feedstock sourcing radius (km)
P.proc.localMax  = 0.6;   % Maximum share of local maize available to processing
P.proc.idleCost  = 25;   % CNY per (t maize capacity per year), fixed cost of idle capacity
P.proc.idleCostCons = 150;   % CNY per t maize per year, strict holding cost of idle capacity (depreciation, labour, maintenance), for robustness checks
P.proc.peerW     = 0.5;   % Weight of the national average margin in rebuilding decisions (herding)
P.proc.anticExit = 0.5;   % Sensitivity of early exit after the electro-agriculture responsibility is announced

%% ================= Electro-agriculture investment behaviour =================
P.art.herd       = 0.35;   % Capital herding: weight of new capacity towards existing clusters
P.art.strandUtil = 0.30;   % Capacity below this load ratio counts as idle
P.art.strandYears = 3;
P.art.strandRate = 0.25;   % Annual exit share after consecutive idling (stranded assets)
P.art.siteDemand = true;   % Allow siting near consumption (close to demand, no dedicated renewables)

%% ================= Grid planning behaviour =================
P.grid.fcBias    = 0.5;   % Planning extrapolates recent growth of required capacity (source of expectation error)
P.grid.strandCost = 0.5;   % Share of annualized cost of firm capacity beyond requirement counted as stranded

%% ================= Technology levels =================
P.techLevels.name    = {'pess','base','opt'};
P.techLevels.Y       = [0.80 0.90 0.95];
P.techLevels.minLoad = [0.60 0.40 0.25];
P.techLevels.tankH   = [36 72 120];
P.techLevels.LRbio   = [0.12 0.18 0.22];
P.techLevels.elyDecl = [0.03 0.05 0.07];
end
