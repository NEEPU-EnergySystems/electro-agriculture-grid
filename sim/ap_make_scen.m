function SC = ap_make_scen(C, D, name, desc, varargin)
%AP_MAKE_SCEN Build a scenario (unspecified dimensions take base values)
%        demand low/mid/high；tech pess/base/opt；carbon 0/1/2；tradeOpen；
p = inputParser;
p.addParameter('path', 'fast');      p.addParameter('target', 0.15);
p.addParameter('protect', 1);        p.addParameter('cluster', 'both');
p.addParameter('demand', 'mid');     p.addParameter('tech', 'base');
p.addParameter('carbon', 0);         p.addParameter('tradeOpen', true);
p.addParameter('gridPath', 'base');  p.addParameter('eventScale', 1.0);
p.addParameter('summerScale', 1.0);  p.addParameter('climate', 'warm');
p.addParameter('waterCap', 1.0);     p.addParameter('polResp', true);
p.addParameter('techRisk', true);    p.addParameter('behavior', true);
p.addParameter('energyIdx', 1.0);
p.addParameter('weatherShift', 0);   p.addParameter('capFee', 0);
p.addParameter('override', struct());
p.addParameter('reachYear', 2034);  p.addParameter('retreatTo', 0.2);
p.addParameter('protectMode', 'uniform');
p.parse(varargin{:});
o = p.Results;
SC.name = name;  SC.desc = desc;
SC.path = o.path;  SC.target = o.target;  SC.protect = o.protect;  SC.cluster = o.cluster;
SC.demand = o.demand;  SC.tech = o.tech;  SC.carbon = o.carbon;  SC.tradeOpen = o.tradeOpen;
SC.gridPath = o.gridPath;  SC.eventScale = o.eventScale;  SC.capFee = o.capFee;
SC.summerScale = o.summerScale;  SC.climate = o.climate;  SC.waterCap = o.waterCap;
SC.polResp = o.polResp;  SC.techRisk = o.techRisk;  SC.behavior = o.behavior;
SC.energyIdx = o.energyIdx;  SC.weatherShift = o.weatherShift;
SC.override = o.override;
SC.reachYear = o.reachYear;  SC.retreatTo = o.retreatTo;  SC.protectMode = o.protectMode;
s = o.target;
switch o.path
    case 'gradual'; kCN = [2026 2028 2050; 0 0.003 s];
    case 'fast'
        ry = min(max(o.reachYear, 2029), 2050);
        if ry >= 2050; kCN = [2026 2028 2050; 0 0.003 s];
        else;          kCN = [2026 2028 ry 2050; 0 0.003 s s]; end
    case 'pulse'
        ry = min(max(o.reachYear, 2029), 2042);
        kCN = [2026 2028 ry ry+2 ry+6 2050; 0 0.003 s s o.retreatTo*s o.retreatTo*s];
    otherwise;      kCN = [2026 2050; 0 0];
end
SC.knots = {kCN, [kCN(1,:) + 4; kCN(2,:)]};
SC = ap_scen_random(C, D, SC);
end

function SC = ap_scen_random(C, D, SC)
m  = SC.weatherShift;
rs = RandStream('mt19937ar', 'Seed', C.seed + 11 + 97*m);
SC.priceShock = exp(0.08*randn(rs, C.T, 2, 3));
SC.weatherSeq = mod((0:C.T-1)' + 3 + m, D.Wy) + 1;
SC.rnd.info   = randn(rs, C.T, D.R, 5);
SC.rnd.outage = randn(rs, C.T, D.R);
SC.rnd.delay  = rand(rs, C.T, D.R);
SC.rnd.hogPh  = 2*pi*rand(rs);
end
