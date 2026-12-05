function GSA = ap_exp_gsa(C, D, P, WM)
%AP_EXP_GSA Global sensitivity analysis (Latin hypercube and standardized regression coefficients) and regimes
par = {
 'art__Y',               0.70,  0.95,  'methanol carbon yield'
 'art__minLoad',         0.20,  0.70,  'biological-stage minimum load'
 'art__tankH',           24,    168,   'methanol tank hours'
 'art__LRbio',           0.10,  0.25,  'biological-stage learning rate'
 'art__co2Flue',         200,   600,   'flue-gas CO2 price'
 'art__dedRE',           0.40,  0.90,  'dedicated renewable energy share'
 'grid__eventCFscale',   0.60,  1.20,  'wind-solar scaling in long events'
 'grid__storPerRE',      0.05,  0.30,  'storage ratio of new renewables'
 'grid__shipShare',      0.20,  0.80,  'allocable share of external takeover'
 'proc__idleRate',       0.05,  0.30,  'loss-driven idling share'
 'proc__dismantleYears', 2,     6,     'years from idling to dismantling'
 'proc__rebuildLag',     2,     5,     'processing rebuild lag'
 'agri__lambdaMult',     0.5,   1.5,   'planting adjustment speed multiplier'
 'soc__demandMult',      0.5,   1.5,   'demand growth multiplier'
 'summer__cfScale',      0.60,  1.20,  'wind-solar scaling in summer events'
 'hydro__droughtSens',   0.50,  1.00,  'hydropower drought sensitivity'
 'water__capMult',       0.70,  1.20,  'water cap multiplier'
 'clim__droughtAmp',     0,     0.03,  'annual increase in yield-loss magnitude'
 'risk__delayProb',      0,     0.60,  'scale-up project delay probability'
 'risk__outMean',        0.02,  0.10,  'unplanned outage share'
 'price__tightK',        0,     1.50,  'capacity scarcity price pass-through'
 'trans__interZone',     0,     0.08,  'inter-zone support share'
 'grid__fcBias',         0,     1.00,  'grid planning extrapolation strength'
 'art__herd',            0,     0.70,  'capital herding strength'
 'proc__peerW',          0,     0.80,  'herding siting weight'
 'beh__herdMult',        0,     2.00,  'planting conformity multiplier'
 'beh__riskMult',        0,     2.00,  'risk aversion multiplier'
 'beh__storeK',          0,     4.00,  'hoarding response strength'
 'target',               0.05,  0.30,  '2050 electro-agriculture responsibility share'
};
np = size(par,1);  N = C.exp.gsaN;
rng(C.seed + 505);
U = zeros(N, np);
for j = 1:np; U(:,j) = (randperm(N)' - rand(N,1))/N; end
Xp = zeros(N, np);
for j = 1:np; Xp(:,j) = par{j,2} + (par{j,3} - par{j,2})*U(:,j); end
for j = find(ismember(par(:,1), {'proc__dismantleYears','proc__rebuildLag'}))'; Xp(:,j) = round(Xp(:,j)); end
planOpt = struct('guar', 'wm', 'coord', 'coordinated', 'WM', WM);
Cq = C;  Cq.verbose = false;
out = zeros(N, 8);  reg = cell(N,1);  tt = tic;
for i = 1:N
    ov = struct();
    for j = 1:np-1
        ov.(par{j,1}) = Xp(i,j);
    end
    paths = {'gradual','fast','pulse'};
    SC = ap_make_scen(C, D, sprintf('G%04d', i), 'sensitivity', 'path', paths{mod(i-1,3)+1}, ...
        'target', Xp(i,np), 'override', ov);
    X = ap_run_trajectory(Cq, D, P, SC, planOpt, struct('type','rule'), []);
    m = ap_traj_metrics(C, D, X);
    out(i,:) = [m.dFloc(1), m.dFnat(1), m.mutual(1), m.cover(1), m.retain(1), m.totalCost, m.summerBind(1), m.areaVol(1)];
    reg{i} = m.regime{1};
    if mod(i, 20) == 0; fprintf('  Sensitivity sample %d/%d, %.1f min elapsed\n', i, N, toc(tt)/60); end
end
oName = {'local firm-capacity duty','national firm-capacity duty','agricultural takeover share','electro-agriculture cover share','processing retention ratio','total system cost','share of binding summer events','planted area volatility'};
Z = (Xp - mean(Xp,1))./max(std(Xp,0,1), 1e-9);
GSA.par = par;  GSA.X = Xp;  GSA.out = out;  GSA.outName = oName;  GSA.regime = reg;
GSA.SRC = ap_src(Z, out);
T = array2table(GSA.SRC, 'VariableNames', {'dFloc','dFnat','mutual','cover','retain','cost','summerBind','areaVol'}, ...
                'RowNames', par(:,4));
writetable(T, fullfile(C.outDir, 'gsa_src.csv'), 'WriteRowNames', true, 'Encoding', 'UTF-8');
fprintf('  Sensitivity done: regime shares ');
ug = unique(reg);
for k = 1:numel(ug); fprintf('%s %.0f%%  ', ug{k}, 100*mean(strcmp(reg, ug{k}))); end
fprintf('\n');
end

function S = ap_src(Z, out)
%AP_SRC Standardized regression coefficients
[N, np] = size(Z);
S = zeros(np, size(out,2));
for k = 1:size(out,2)
    yk = (out(:,k) - mean(out(:,k)))/max(std(out(:,k)), 1e-9);
    b = [ones(N,1) Z]\yk;
    S(:,k) = b(2:end);
end
end
