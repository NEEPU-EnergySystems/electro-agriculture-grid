function T = ap_event_duration_stats(rawFile, regFile, outFile)
%AP_EVENT_DURATION_STATS Durations of long low wind–solar spells from hourly data (standalone)
if nargin < 3; outFile = 'event_durations.csv'; end
S = load(rawFile);
[R, ~, W] = size(S.windH);
names = arrayfun(@(r) sprintf('R%02d', r), (1:R)', 'UniformOutput', false);  cty = nan(R,1);
if nargin >= 2 && ~isempty(regFile) && exist(regFile, 'file')
    G = readtable(regFile, 'TextType', 'string');
    if any(strcmp(G.Properties.VariableNames, 'name')); names = cellstr(G.name(1:R)); end
    if any(strcmp(G.Properties.VariableNames, 'country')); cty = double(G.country(1:R) == "US") + 1; end
end
fs = [0.4 0.5 0.6];  Ls = [7 10 14 21 28];
rows = {};
for r = 1:R
    cf = zeros(365, W);
    for w = 1:W
        x = 0.5*squeeze(S.windH(r,:,w)) + 0.5*squeeze(S.solarH(r,:,w));
        cf(:,w) = mean(reshape(x(1:8760), 24, 365), 1)';
    end
    mu = mean(cf(:));
    for f = fs
        mx = zeros(W,1);
        for w = 1:W
            mx(w) = ap_longest(cf(:,w) < f*mu);
        end
        rows(end+1,:) = [{names{r}, cty(r), f, median(mx), max(mx)}, num2cell(arrayfun(@(L) mean(mx > L), Ls))];   %#ok<AGROW>
    end
end
T = cell2table(rows, 'VariableNames', [{'region','country','threshold','maxDurMedian','maxDurMax'}, ...
    arrayfun(@(L) sprintf('pYearsOver%02dd', L), Ls, 'UniformOutput', false)]);
writetable(T, outFile, 'Encoding', 'UTF-8');
q = T(T.threshold == 0.5, :);
fprintf('Threshold 0.5: median longest low wind-solar spell %.1f d; share of weather years longer than 10/14/21/28 d (regional median) %.0f%% / %.0f%% / %.0f%% / %.0f%%\n', ...
    median(q.maxDurMedian), 100*median(q.pYearsOver10d), 100*median(q.pYearsOver14d), 100*median(q.pYearsOver21d), 100*median(q.pYearsOver28d));
end

function L = ap_longest(b)
%AP_LONGEST Longest run of true values (runs separated by up to one day are merged)
b = b(:)';
for i = 2:numel(b) - 1
    if ~b(i) && b(i-1) && b(i+1); b(i) = true; end
end
d = diff([0 b 0]);  s = find(d == 1);  e = find(d == -1);
if isempty(s); L = 0; else; L = max(e - s); end
end
