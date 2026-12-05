function tab = ap_cost_check(C, P)
%AP_COST_CHECK Cost decomposition of electro-agriculture: pilot calibration and scale-up cases
A = P.art;
blendNW   = A.dedRE*0.15 + (1-A.dedRE)*0.30;
blendFarm = A.dedRE*0.20 + (1-A.dedRE)*0.42;
cases = {
  'Pilot (calibration)',          2026, A.pilotCum, A.pilotPrice, A.pilotUtil, A.co2Flue, A.pilotE
  'Kiloton demonstration',            2028, 5,          0.40,         0.85,        A.co2Flue, []
  '10 kt, within crop belt',       2030, 100,        blendFarm,    0.85,        A.co2Ferm, []
  '10 kt, northwestern renewables',       2030, 100,        blendNW,      0.85,        A.co2Flue, []
  'Commercial, within crop belt',       2040, 5000,       blendFarm,    0.85,        A.co2Ferm, []
  'Commercial, northwestern renewables',       2040, 5000,       blendNW,      0.85,        A.co2Flue, []
  'Commercial, load factor 0.6',      2040, 5000,       blendNW,      0.60,        A.co2Flue, []
  'Commercial, load factor 0.4',      2040, 5000,       blendNW,      0.40,        A.co2Flue, []
};
n = size(cases,1);
names = cases(:,1);
vals = zeros(n,8);
fprintf('  %-16s %6s %7s %7s %7s %6s %7s %8s\n', 'case', 'electricity_MWh_t', 'electricity', 'electrolysis', 'methanol', 'carbon', 'biological', 'total_CNY_t');
for i = 1:n
    o = struct('year', cases{i,2}, 'cum', cases{i,3}, 'price', cases{i,4}, 'util', cases{i,5}, ...
               'co2', cases{i,6}, 'capCharge', 0, 'eUnit', cases{i,7});
    c = ap_art_cost(A, P.rDisc, o);
    vals(i,:) = [c.eUnit c.energy c.ely c.meoh c.co2 c.resid c.total c.energy/c.total];
    fprintf('  %-16s %6.2f %7.0f %7.0f %7.0f %6.0f %7.0f %8.0f\n', names{i}, c.eUnit, ...
        c.energy, c.ely, c.meoh, c.co2, c.resid, c.total);
end
fprintf('  Reference: maize starch in Shandong about 2925 CNY/t in 2026; pilot energy share %.0f%% (reported 60%%-70%%)\n', 100*vals(1,8));
tab = array2table(vals, 'VariableNames', {'eUnit','energy','ely','meoh','co2','resid','total','energyShare'}, ...
    'RowNames', names);
writetable(tab, fullfile(C.outDir, 'artificial_cost_breakdown.csv'), 'WriteRowNames', true, 'Encoding', 'UTF-8');
end
