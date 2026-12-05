function T = ap_base_year(dataDir, outDir)
%AP_BASE_YEAR Base-year consistency: first simulated year of S00 against the 2024 statistics (Supplementary Table 10)
%  Usage after main: T = ap_base_year('data', 'results');
if nargin < 1; dataDir = 'data'; end
if nargin < 2; outDir = 'results'; end
R  = readtable(fullfile(dataDir, 'regions.csv'), 'TextType', 'string', 'Encoding', 'UTF-8');
Cr = readtable(fullfile(dataDir, 'crops.csv'),   'TextType', 'string', 'Encoding', 'UTF-8');
Pr = readtable(fullfile(dataDir, 'prices.csv'),  'TextType', 'string', 'Encoding', 'UTF-8');
S  = readtable(fullfile(outDir, 'series_S00.csv'), 'TextType', 'string', 'Encoding', 'UTF-8');
maize = string(char([29577 31859]));   % maize, as named in crops.csv
ctry  = ["CN", "US"];  cname = ["China", "United States"];
qty   = ["Maize area (kha)"; "Maize price (CNY per t)"; "Starch supply relative to demand"];
stat  = zeros(3, 2);  model = zeros(3, 2);
for c = 1:2
    reg = R.name(R.country == ctry(c));
    stat(1, c) = sum(Cr.area_kha(ismember(Cr.name, reg) & Cr.crop == maize));
    stat(2, c) = Pr.value(Pr.country == ctry(c) & Pr.item == "corn");
    stat(3, c) = 1;
    row = S(S.country == cname(c) & S.year == min(S.year), :);
    model(:, c) = [row.areaCorn(1); row.pCorn(1); row.foodSelf(1)];
end
dev = 100*(model./stat - 1);
T = table(qty, stat(:,1), model(:,1), dev(:,1), stat(:,2), model(:,2), dev(:,2), ...
    'VariableNames', {'quantity', 'CN_statistics', 'CN_model', 'CN_deviation_pct', ...
                      'US_statistics', 'US_model', 'US_deviation_pct'});
writetable(T, fullfile(outDir, 'base_year.csv'));
disp(T);
end
