function f = ap_plot_terrain(C, D, SC, RES, Mf, kF)
%AP_PLOT_TERRAIN Fig. 2: terrain of China with takeover links, enlarged park cluster and US inset,
f = [];
fCN = fullfile(C.dataDir, 'geo', 'etopo_cn.nc');  fUS = fullfile(C.dataDir, 'geo', 'etopo_us.nc');
if ~exist(fCN, 'file') || ~exist(fUS, 'file') || isempty(kF)
    fprintf('  data/geo/etopo_cn.nc or etopo_us.nc missing; terrain figure skipped\n');  return;
end
st = ap_style();
X = RES{kF};  yrs = C.years;  T = numel(yrs);  j40 = find(yrs >= min(2040, yrs(end)));
cTeal = st.teal;  cOrg = [0.851 0.510 0.169];  cNavy = [0.141 0.278 0.420];  cGrey = [0.54 0.56 0.59];
cPlum = [0.482 0.353 0.651];  cSide = [0.549 0.482 0.400];  cSea = [0.86 0.91 0.95];
cmLand = ap_cm([0.843 0.898 0.788; 0.725 0.820 0.643; 0.847 0.812 0.620; 0.761 0.655 0.490; 0.612 0.510 0.408; 0.925 0.910 0.886], 256);
cmCard = ap_cm([0.000 0.135 0.304; 0.255 0.302 0.443; 0.490 0.486 0.471; 0.749 0.690 0.447; 0.996 0.910 0.208], 256);

[laC, loC, zC] = ap_dem(fCN);  [laU, loU, zU] = ap_dem(fUS);
if mean(loC) < 0 && mean(loU) > 0
    t1 = laC;  t2 = loC;  t3 = zC;
    laC = laU;  loC = loU;  zC = zU;
    laU = t1;   loU = t2;   zU = t3;
    fprintf('  Elevation files swapped; identified by longitude\n');
end
[pCN, nCN, lnCN] = ap_gj(fullfile(C.dataDir, 'geo', 'china_standard.geojson'));
if isempty(pCN); [pCN, nCN, lnCN] = ap_gj(fullfile(C.dataDir, 'geo', 'china.json')); end
[pUS, nUS] = ap_gj(fullfile(C.dataDir, 'geo', 'us.json'));

winC = [80 92 40 48];  winU = [-106 -92 30 38];
S0 = struct('park', zeros(0,2), 'parkLab', {{}}, 'parkReg', [], 'proc', zeros(0,2), 'procS', [], 'procLab', {{}}, ...
            'procReg', [], 'firm', zeros(0,2), 'node', zeros(0,2), 'flow', false);
S1 = S0;  S2 = S0;  cU = [-100 33];  cPu = [-93 42];
evD = nan(D.R, 1);  evMax = 14;
cmEv = ap_cm([0.965 0.925 0.820; 0.906 0.722 0.459; 0.741 0.427 0.290; 0.471 0.231 0.255], 256);
evCol = @(v) cmEv(1 + round(min(max(v, 0), evMax)/evMax*255), :);
try
evD = nan(D.R, 1);
fE = fullfile(C.outDir, 'event_durations.csv');
if exist(fE, 'file')
    E = readtable(fE, 'TextType', 'string');
    E = E(abs(E.threshold - 0.5) < 1e-9, :);
    eventIndex = ap_region_indices(D, E.region);
    for r = 1:D.R
        k = find(eventIndex == r, 1);
        if ~isempty(k); evD(r) = E.maxDurMedian(k); end
    end
else
    fprintf('  %s not found; terrain regions not coloured\n', fE);
end
evMax = 14;  cmEv = ap_cm([0.965 0.925 0.820; 0.906 0.722 0.459; 0.741 0.427 0.290; 0.471 0.231 0.255], 256);
evCol = @(v) cmEv(1 + round(min(max(v, 0), evMax)/evMax*255), :);

CT = ap_cities();
ic = D.country == 1;  iu = D.country == 2;
[~, rC] = max(X.Ks(:,T).*ic);  [~, rU] = max(X.Ks(:,T).*iu);
proc = X.procActive(:,T) + X.procIdle(:,T);
[~, pU] = max(proc.*iu.*~D.demandOnly);
cityOf = @(r) ap_region_cities(D, CT, r);
cC = cityOf(rC);  cU = cityOf(rU);  cPu = cityOf(pU);
winC = ap_window([cC; ap_near_cities(D, CT, rC, proc, 3)], 1.2, [10 5]);
winU = ap_window([cU; cPu], 1.5, [14 8]);
S1 = ap_sites(D, CT, X, T, winC, rC, 1, 0, proc);
S2 = ap_sites(D, CT, X, T, winU, rU, numel(S1.park)+1, numel(S1.proc), proc);
catch err
    ap_tw('sites', err);
end

f = figure('Color', 'w', 'Units', 'centimeters', 'Position', [1 1 18.3 17.8], 'PaperUnits', 'centimeters', ...
           'PaperSize', [18.3 17.8], 'Renderer', 'opengl', 'InvertHardcopy', 'off', 'UserData', 'raster');

try
axA = axes(f, 'Position', [0.06 0.44 0.635 0.545]);  hold(axA, 'on');
[la, lo, z] = ap_crop(laC, loC, zC, [72 136 16 54.5], 2);
image(axA, lo, la, ap_shade(z, cmLand, 5000, 0.06, cSea));
for i = 1:numel(pCN)
    k = ap_reg_of(D, nCN{i}, 1);
    for q = 1:numel(pCN{i})
        P = pCN{i}{q};
        if max(P(:,2)) < 18; continue; end
        if k > 0 && isfinite(evD(k))
            patch(axA, P(:,1), P(:,2), evCol(evD(k)), 'EdgeColor', 'none', 'FaceAlpha', 0.55);
        end
        plot(axA, P(:,1), P(:,2), 'Color', [1 1 1], 'LineWidth', 0.35);
    end
end
for i = 1:numel(lnCN)
    L = lnCN{i};  if min(L(:,2)) < 18; continue; end
    plot(axA, L(:,1), L(:,2), 'Color', [0.27 0.27 0.27], 'LineWidth', 0.4);
end
rectangle(axA, 'Position', [winC(1) winC(3) winC(2)-winC(1) winC(4)-winC(3)], 'EdgeColor', cNavy, 'LineWidth', 0.9);
for i = 1:40
    patch(axA, 74.2 + 0.25*(i-1) + [0 0.25 0.25 0], 21.6 + [0 0 1.1 1.1], evCol((i-0.5)/40*evMax), 'EdgeColor', 'none', 'FaceAlpha', 0.8);
end
for v = [0 7 14]
    text(axA, 74.2 + v/evMax*10, 21.1, sprintf('%d', v), 'FontName', st.font, 'FontSize', 10, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'top');
end
text(axA, 74.2, 23.3, 'Longest low wind–solar spell (d)', 'FontName', st.font, 'FontWeight', 'bold', 'FontSize', 10, 'VerticalAlignment', 'bottom');
text(axA, 103, 31.5, 'CHINA', 'FontName', st.font, 'FontWeight', 'bold', 'FontSize', 12, 'Color', [0.23 0.23 0.23], ...
     'HorizontalAlignment', 'center');
text(axA, 134.4, 17.4, 'GS(2024)0650', 'FontName', st.font, 'FontSize', 7, 'Color', cGrey, ...
     'HorizontalAlignment', 'right', 'VerticalAlignment', 'bottom');
ap_geoax(axA, [73 135 17 54], 1.18, [80 100 120], [20 30 40 50], st);
ap_letter(f, [0.008 0.978], 'a', st);
catch err
    ap_tw('a', err);
end
try
axS = axes(f, 'Position', [0.578 0.44 0.105 0.14]);  hold(axS, 'on');
set(axS, 'Color', cSea, 'XTick', [], 'YTick', [], 'Box', 'on', 'LineWidth', 0.5);
for i = 1:numel(pCN)
    for q = 1:numel(pCN{i})
        P = pCN{i}{q};
        if max(P(:,1)) > 105 && min(P(:,2)) < 26
            patch(axS, P(:,1), P(:,2), [0.91 0.886 0.839], 'EdgeColor', [1 1 1], 'LineWidth', 0.2);
        end
    end
end
for i = 1:numel(lnCN)
    L = lnCN{i};  plot(axS, L(:,1), L(:,2), 'Color', [0.27 0.27 0.27], 'LineWidth', 0.35);
end
axis(axS, [106 123 2 24]);  daspect(axS, [1 1 1]);  set(axS, 'YDir', 'normal');
catch err
    ap_tw('South China Sea inset', err);
end
try
axZ = axes(f, 'Position', [0.62 0.70 0.37 0.29]);  hold(axZ, 'on');
[la, lo, z] = ap_crop(laC, loC, zC, winC, 1);
image(axZ, lo, la, ap_shade(z, cmLand, 4500, 0.12, cSea));
ap_flows2d(axZ, S1, cNavy);
for i = 1:size(S1.proc, 1)
    scatter(axZ, S1.proc(i,1), S1.proc(i,2), S1.procS(i)*2.6, cOrg, 'filled', 'MarkerEdgeColor', 'w', 'LineWidth', 0.5);
end
for i = 1:size(S1.park, 1)
    scatter(axZ, S1.park(i,1), S1.park(i,2), 70, cTeal, 'h', 'filled', 'MarkerEdgeColor', 'w', 'LineWidth', 0.6);
    text(axZ, S1.park(i,1) + 0.18, S1.park(i,2) + 0.2, S1.parkLab{i}, 'FontName', st.font, 'FontWeight', 'bold', ...
         'FontSize', 10, 'Color', cTeal);
end
ap_geoax(axZ, winC, 1.0, ap_ticks(winC(1:2), 4), ap_ticks(winC(3:4), 2), st);
set(axZ, 'XColor', cNavy, 'YColor', cNavy, 'LineWidth', 0.9);
catch err
    ap_tw('cluster', err);
end
try
axU = axes(f, 'Position', [0.70 0.445 0.29 0.235]);  hold(axU, 'on');
[la, lo, z] = ap_crop(laU, loU, zU, [-125 -66 24 50], 2);
image(axU, lo, la, ap_shade(z, cmLand, 3500, 0.05, cSea));
for i = 1:numel(pUS)
    k = ap_reg_of(D, nUS{i}, 2);
    for q = 1:numel(pUS{i})
        P = pUS{i}{q};
        if k > 0 && isfinite(evD(k))
            patch(axU, P(:,1), P(:,2), evCol(evD(k)), 'EdgeColor', 'none', 'FaceAlpha', 0.55);
        end
        plot(axU, P(:,1), P(:,2), 'Color', [1 1 1], 'LineWidth', 0.25);
    end
end
a1 = mean(cU(:,1:2), 1);  a2 = mean(cPu(:,1:2), 1);
ap_carrow(axU, a2, a1, cNavy, 1.4, true);
rectangle(axU, 'Position', [winU(1) winU(3) winU(2)-winU(1) winU(4)-winU(3)], 'EdgeColor', cNavy, 'LineWidth', 0.8, 'LineStyle', '--');
text(axU, -116, 48.4, 'UNITED STATES', 'FontName', st.font, 'FontWeight', 'bold', 'FontSize', 9, ...
     'Color', [0.23 0.23 0.23], 'HorizontalAlignment', 'center');
axis(axU, [-125 -66 24 50]);  daspect(axU, [1.25 1 1]);  set(axU, 'YDir', 'normal');  set(axU, 'XTick', [], 'YTick', [], 'Box', 'on', 'LineWidth', 0.6, 'Layer', 'top');
catch err
    ap_tw('United States', err);
end
try
[la, lo, z] = ap_crop(laC, loC, zC, winC, 5);
ap_block(f, [-0.07 0.095 0.66 0.50], la, lo, z, 0.00055, S1, cmLand, [cTeal; cOrg; cNavy; cGrey; cSide], st, 30);
catch err
    ap_tw('b', err);
end
try
[la, lo, z] = ap_crop(laU, loU, zU, winU, 6);
ap_block(f, [0.37 0.045 0.67 0.48], la, lo, z, 0.0009, S2, cmLand, [cTeal; cOrg; cNavy; cGrey; cSide], st, 35);
ap_letter(f, [0.008 0.405], 'b', st);  ap_label(f, [0.040 0.405], 'China', st);
ap_letter(f, [0.505 0.405], 'c', st);  ap_label(f, [0.537 0.405], 'United States', st);
catch err
    ap_tw('c', err);
end
try
cards = {S1, 'park', [0.03 0.22 0.12 0.065]; S1, 'proc', [0.36 0.29 0.12 0.065]; ...
         S2, 'park', [0.53 0.15 0.12 0.065]; S2, 'proc', [0.865 0.31 0.12 0.065]};
for i = 1:size(cards, 1)
    S = cards{i,1};
    if strcmp(cards{i,2}, 'park')
        if isempty(S.park); continue; end
        r = S.parkReg(1);  M = ap_member_mat(Mf, X, 'dFr', r);  bl = S.parkLab{1};  bc = cTeal;
    else
        if isempty(S.proc); continue; end
        [~, j] = max(S.procS);  r = S.procReg(j);  M = ap_member_mat(Mf, X, 'retR', r);  bl = S.procLab{j};  bc = cOrg;
    end
    if isempty(M) || max(M(:)) - min(M(:)) < 1e-6; continue; end
    ap_card(f, cards{i,3}, M, cmCard, bl, bc, st);
end
catch err
    ap_tw('data panels', err);
end
try
axK = axes(f, 'Position', [0.02 0.06 0.22 0.11], 'Visible', 'off');  hold(axK, 'on');
mk = {'h', cTeal, 'Electro-agriculture'; 'o', cOrg, 'Agri. processing'; '^', cNavy, 'Firm capacity'; 's', cGrey, 'Prefecture grid'};
for i = 1:4
    plot(axK, 0.05, 1 - 0.25*i, mk{i,1}, 'MarkerSize', 8, 'MarkerFaceColor', mk{i,2}, 'MarkerEdgeColor', 'w', 'LineWidth', 0.5);
    text(axK, 0.13, 1 - 0.25*i, mk{i,3}, 'FontName', st.font, 'FontWeight', 'bold', 'FontSize', 11, 'VerticalAlignment', 'middle');
end
axis(axK, [0 1 0 1]);
catch err
    ap_tw('symbols', err);
end
end

function [la, lo, z] = ap_dem(f)
info = ncinfo(f);  vn = {info.Variables.Name};
nLa = vn{find(ismember(lower(vn), {'latitude','lat','y'}), 1)};
nLo = vn{find(ismember(lower(vn), {'longitude','lon','x'}), 1)};
nZ  = vn{find(ismember(lower(vn), {'z','elevation','altitude','band1'}), 1)};
la = double(ncread(f, nLa));  lo = double(ncread(f, nLo));  z = double(squeeze(ncread(f, nZ)));
la = la(:);  lo = lo(:);
if size(z,1) == numel(lo) && size(z,2) == numel(la); z = z.'; end
lo(lo > 180) = lo(lo > 180) - 360;
z(~isfinite(z) | z < -20000) = 0;
fprintf('  Elevation %s: lat %.2f-%.2f (%d), lon %.2f-%.2f (%d), grid %dx%d\n', f, min(la), max(la), numel(la), ...
        min(lo), max(lo), numel(lo), size(z,1), size(z,2));
end

function [la, lo, z] = ap_crop(LA, LO, Z, w, k)
%AP_CROP Resample elevation within a lon–lat window (spacing k times the source resolution)
LA = LA(:);  LO = LO(:);
if size(Z,1) ~= numel(LA) && size(Z,2) == numel(LA); Z = Z.'; end
if LA(end) < LA(1); LA = flipud(LA);  Z = flipud(Z); end
if LO(end) < LO(1); LO = flipud(LO);  Z = fliplr(Z); end
d  = abs(LA(2) - LA(1))*k;
la = (w(3):d:w(4))';  lo = (w(1):d:w(2))';
F  = griddedInterpolant({LA, LO}, Z, 'linear', 'nearest');
z  = F({la, lo});
z(~isfinite(z)) = 0;
end

function rgb = ap_shade(z, cm, zmax, ve, cSea)
%AP_SHADE Hillshade: elevation colours x illumination (azimuth 315, altitude 45), uniform sea colour
zz = min(max(z, 0), zmax);
[gx, gy] = gradient(zz*ve);
az = deg2rad(315);  el = deg2rad(45);
nrm = sqrt(gx.^2 + gy.^2 + 1);
I = (-gx*cos(el)*sin(az) - gy*cos(el)*cos(az) + sin(el))./nrm;
I = min(max((I - min(I(:)))/max(max(I(:)) - min(I(:)), eps), 0), 1);
idx = 1 + round(zz/zmax*(size(cm,1) - 1));
rgb = zeros([size(z) 3]);
for c = 1:3
    base = reshape(cm(idx, c), size(z));
    rgb(:,:,c) = base.*(0.62 + 0.45*I);
end
rgb = min(rgb, 1);
sea = z < 0;
for c = 1:3; t = rgb(:,:,c); t(sea) = cSea(c); rgb(:,:,c) = t; end
end

function [polys, names, lines] = ap_gj(f)
polys = {};  names = {};  lines = {};
if ~exist(f, 'file'); return; end
J = jsondecode(fileread(f));  F = J.features;  if ~iscell(F); F = num2cell(F); end
for i = 1:numel(F)
    g = F{i}.geometry;  if isempty(g) || ~isfield(g, 'coordinates'); continue; end
    if any(strcmp(g.type, {'LineString','MultiLineString'}))
        lines = [lines, ap_rings(g.coordinates)];   %#ok<AGROW>
        continue;
    end
    pr = F{i}.properties;  nm = '';
    if isfield(pr, 'name'); nm = char(pr.name); elseif isfield(pr, 'NAME'); nm = char(pr.NAME); end
    polys{end+1} = ap_rings(g.coordinates);   %#ok<AGROW>
    names{end+1} = nm;   %#ok<AGROW>
end
end

function R = ap_rings(c)
R = {};
if iscell(c); for k = 1:numel(c); R = [R, ap_rings(c{k})]; end; return; end   %#ok<AGROW>
if isempty(c); return; end
sz = size(c);
if numel(sz) == 2 && sz(2) == 2
    R = {c};
elseif numel(sz) == 3 && sz(3) == 2
    for i = 1:sz(1); R{end+1} = reshape(c(i,:,:), [], 2); end   %#ok<AGROW>
elseif numel(sz) == 4 && sz(4) == 2
    for i = 1:sz(1); for j = 1:sz(2); R{end+1} = reshape(c(i,j,:,:), [], 2); end; end   %#ok<AGROW>
end
end

function k = ap_reg_of(D, nm, cty)
%AP_REG_OF Model region of a boundary feature name (0 if none)
k = 0;  s = ap_nrm(nm);
if isempty(s); return; end
for r = find(D.country(:)' == cty)
    keys = D.geoKeys{r};  if ~iscell(keys); keys = {keys}; end
    for q = 1:numel(keys)
        if strcmpi(ap_nrm(keys{q}), s); k = r; return; end
    end
end
end

function s = ap_nrm(s)
s = regexprep(char(s), char([40 30465 124 24066 124 33258 27835 21306 124 29305 21035 34892 25919 21306 124 32500 21566 23572 124 22238 26063 124 22766 26063 41]), '');
s = strtrim(s);
end

function ap_geoax(ax, w, asp, xt, yt, st)
axis(ax, w);  daspect(ax, [asp 1 1]);  set(ax, 'YDir', 'normal');
set(ax, 'XTick', xt, 'YTick', yt, 'XTickLabel', ap_tl(xt, 'E', 'W'), 'YTickLabel', ap_tl(yt, 'N', 'S'), ...
    'FontName', st.font, 'FontSize', 9, 'TickDir', 'in', 'TickLength', [0.008 0.008], 'Box', 'on', ...
    'LineWidth', 0.6, 'Layer', 'top', 'XColor', [0.2 0.2 0.2], 'YColor', [0.2 0.2 0.2]);
end

function L = ap_tl(v, pos, neg)
L = cell(numel(v), 1);
for i = 1:numel(v)
    if v(i) >= 0; L{i} = sprintf('%g°%s', v(i), pos); else; L{i} = sprintf('%g°%s', -v(i), neg); end
end
end

function t = ap_ticks(w, n)
s = (w(2) - w(1))/n;  s = max(1, round(s));
t = ceil(w(1)/s)*s : s : w(2);
end

function ap_letter(f, p, s, st)
annotation(f, 'textbox', [p(1) p(2) - 0.02 0.03 0.03], 'String', s, 'FontName', st.font, 'FontWeight', 'bold', ...
    'FontSize', 16, 'EdgeColor', 'none', 'Margin', 0, 'VerticalAlignment', 'bottom');
end

function ap_label(f, p, s, st)
annotation(f, 'textbox', [p(1) p(2) - 0.01 0.25 0.025], 'String', s, 'FontName', st.font, 'FontWeight', 'bold', ...
    'FontSize', 11, 'Color', [0.23 0.23 0.23], 'EdgeColor', 'none', 'Margin', 0, 'VerticalAlignment', 'bottom');
end

function CT = ap_cities()
%AP_CITIES Coordinates of main prefecture seats of each region, ordered by maize and processing scale
CT = { ...
 char([26032 30086]),   [87.31 44.01; 86.08 44.31; 84.90 44.43; 81.32 43.92; 82.98 46.75; 82.07 44.90; 87.62 43.83; 84.87 45.60; 89.19 42.95; 93.51 42.83];
 char([20869 33945 21476]), [122.24 43.65; 118.89 42.26; 107.39 40.74; 109.84 40.66; 111.75 40.84; 122.07 46.08; 119.77 49.21; 113.13 41.03];
 char([29976 32899]),   [100.45 38.93; 98.49 39.73; 102.64 37.93; 103.83 36.06; 104.14 36.55; 106.67 35.54; 107.64 35.71];
 char([23425 22799]),   [106.23 38.49; 106.20 37.99; 105.19 37.51; 106.38 39.02; 106.24 36.02];
 char([38738 28023]),   [101.78 36.62; 102.40 36.48; 97.37 37.37; 94.90 36.40; 100.62 36.28];
 char([40657 40857 27743]), [125.10 46.59; 126.53 45.80; 126.97 46.65; 123.92 47.35; 130.32 46.80; 129.63 44.55; 127.50 50.25];
 char([21513 26519]),   [125.32 43.82; 124.82 45.14; 124.35 43.17; 126.55 43.84; 122.84 45.62; 125.14 42.89];
 char([36797 23425]),   [123.43 41.80; 123.84 42.29; 121.13 41.10; 120.45 41.57; 121.65 42.01; 122.24 40.67];
 char([27827 21271]),   [114.51 38.04; 115.46 38.87; 116.84 38.30; 115.67 37.74; 118.18 39.63; 114.88 40.82];
 char([23665 19996]),   [119.16 36.71; 116.36 37.44; 115.99 36.46; 118.02 37.38; 117.12 36.65; 115.48 35.23];
 char([27827 21335]),   [114.70 33.63; 115.66 34.41; 114.02 32.98; 113.93 35.30; 113.63 34.75; 114.39 36.10];
 char([23665 35199]),   [112.43 39.33; 113.30 40.08; 112.73 38.42; 112.55 37.87; 111.00 35.03];
 char([38485 35199]),   [109.73 38.29; 109.49 36.59; 108.71 34.33; 109.51 34.50; 107.24 34.36];
 'Texas',      [-101.86 33.58; -101.83 35.22; -102.08 32.00; -99.73 32.45; -100.44 31.46; -96.80 32.78];
 'New Mexico', [-104.52 33.39; -103.20 34.40; -106.65 35.08; -106.76 32.32];
 'Arizona',    [-112.07 33.45; -110.97 32.22; -114.62 32.69];
 'Oklahoma',   [-99.39 36.43; -97.52 35.47; -95.99 36.15];
 'Iowa',       [-91.67 41.98; -96.40 42.50; -90.19 41.84; -92.63 41.16; -93.61 41.59; -94.17 42.50];
 'Nebraska',   [-96.13 41.54; -97.37 41.43; -96.68 40.81; -99.08 40.70; -97.59 40.87];
 'Illinois',   [-88.95 39.84; -89.59 40.69; -88.24 40.12; -87.63 41.88];
 'Minnesota',  [-95.79 44.45; -94.00 44.16; -93.27 44.98];
 'South Dakota', [-96.73 43.55; -98.21 44.36; -98.49 45.46];
 'Indiana',    [-86.88 40.42; -86.16 39.77; -85.14 41.08]};
end

function P = ap_region_cities(D, CT, r)
P = [];
nm = [D.name{r} ' ' D.nameEn{r}];
for k = 1:size(CT, 1)
    if contains(nm, CT{k,1}, 'IgnoreCase', true); P = CT{k,2}; break; end
end
if isempty(P); P = [D.lon(r) D.lat(r)]; end
end

function P = ap_near_cities(D, CT, r0, proc, n)
%AP_NEAR_CITIES Prefectures of the regions with the largest processing within 900 km, used to set the window
P = [];
cand = find(D.country == D.country(r0) & ~D.demandOnly);
d = arrayfun(@(r) ap_km([D.lon(r0) D.lat(r0)], [D.lon(r) D.lat(r)]), cand);
cand = cand(d < 900 & cand ~= r0);
[~, o] = sort(proc(cand), 'descend');
for r = cand(o(1:min(n, numel(o))))'
    Q = ap_region_cities(D, CT, r);  P = [P; Q(1:min(2, end), :)];   %#ok<AGROW>
end
end

function w = ap_window(P, pad, minWH)
w = [min(P(:,1)) - pad, max(P(:,1)) + pad, min(P(:,2)) - pad, max(P(:,2)) + pad];
cx = mean(w(1:2));  cy = mean(w(3:4));
W = max(w(2) - w(1), minWH(1));  H = max(w(4) - w(3), minWH(2));
H = max(H, W/2.1);  W = max(W, 2.1*H*0.8);
w = [cx - W/2, cx + W/2, cy - H/2, cy + H/2];
end

function S = ap_sites(D, CT, X, T, w, rTop, park0, proc0, proc)
%AP_SITES Sites in the window: electro-agriculture parks (largest cluster, each up to 1 Mt), regional processing (split by prefecture),
S.park = zeros(0,2);  S.parkLab = {};  S.parkReg = [];
S.proc = zeros(0,2);  S.procS = [];  S.procLab = {};  S.procReg = [];
S.firm = zeros(0,2);  S.node = zeros(0,2);
inW = @(p) p(:,1) >= w(1) & p(:,1) <= w(2) & p(:,2) >= w(3) & p(:,2) <= w(4);
Pt = ap_region_cities(D, CT, rTop);
np = min([max(1, ceil(X.Ks(rTop,T)/1000)), size(Pt,1), 4]);
for i = 1:np
    p = Pt(i,:) + [0.30 0.15];
    if ~inW(p); continue; end
    S.park(end+1,:) = p;  S.parkLab{end+1} = sprintf('%d', park0 + numel(S.parkLab));  S.parkReg(end+1) = rTop;
    S.node(end+1,:) = Pt(i,:) + [0.05 -0.25];
end
cand = find(D.country == D.country(rTop) & ~D.demandOnly & proc > 1);
[~, o] = sort(proc(cand), 'descend');  cand = cand(o);
pm = max(proc(cand));  q = proc0;
for r = cand(:)'
    if q - proc0 >= 8; break; end
    Q = ap_region_cities(D, CT, r);  Q = Q(1:min(3, end), :);
    Q = Q(inW(Q), :);
    for i = 1:size(Q,1)
        q = q + 1;
        S.proc(end+1,:) = Q(i,:);  S.procS(end+1) = 14 + 30*sqrt(proc(r)/pm)/sqrt(size(Q,1));
        S.procLab{end+1} = char('A' + q - 1);  S.procReg(end+1) = r;
    end
    if X.firm(r,T) > 0 && ~isempty(Q); S.firm(end+1,:) = Q(1,:) + [-0.35 0.25]; end
end
S.flow = X.Cme(rTop,T) > 1;
end

function ap_flows2d(ax, S, col)
if ~S.flow || isempty(S.proc); return; end
for i = 1:size(S.park, 1)
    d = sum((S.proc - S.park(i,:)).^2, 2);  [~, o] = sort(d);
    for j = o(1:min(2, end))'
        ap_carrow(ax, S.proc(j,:), S.park(i,:), col, 1.1, false);
    end
end
end

function ap_carrow(ax, p0, p1, col, lw, both)
%AP_CARROW Curved arrow (quadratic Bezier with triangular head)
t = linspace(0, 1, 40)';  v = p1 - p0;  nv = [-v(2) v(1)];  c = (p0 + p1)/2 + 0.22*nv;
B = (1 - t).^2*p0 + 2*(1 - t).*t*c + t.^2*p1;
plot(ax, B(:,1), B(:,2), 'Color', col, 'LineWidth', lw);
ap_head(ax, B(end-3,:), B(end,:), col, norm(v));
if both; ap_head(ax, B(4,:), B(1,:), col, norm(v)); end
end

function ap_head(ax, a, b, col, L)
u = (b - a)/max(norm(b - a), eps);  n = [-u(2) u(1)];  s = max(0.04*L, 0.15);
P = [b; b - s*u + 0.45*s*n; b - s*u - 0.45*s*n];
patch(ax, P(:,1), P(:,2), col, 'EdgeColor', 'none');
end

function d = ap_km(a, b)
R = 6371;  la1 = deg2rad(a(2));  la2 = deg2rad(b(2));  dl = deg2rad(b(1) - a(1));
d = 2*R*asin(sqrt(sin((la2 - la1)/2)^2 + cos(la1)*cos(la2)*sin(dl/2)^2));
end

function s = ap_round(km)
s = sprintf('%d', round(km/100)*100);
if km >= 1000; s = sprintf('%d,%03d', floor(round(km/100)*100/1000), mod(round(km/100)*100, 1000)); end
end

function ap_block(f, rect, la, lo, z, ve, S, cm, cols, st, az)
%AP_BLOCK 3D terrain block: shaded surface, south and east sections, pins and takeover flows
ax = axes(f, 'Position', rect, 'Color', 'none');  hold(ax, 'on');
z = max(z, 0);  [Lo, La] = meshgrid(lo, la);  Zs = z*ve;
rgb = ap_shade(z, cm, max(z(:))*1.05, 0.08, [0.86 0.91 0.95]);
surf(ax, Lo, La, Zs, rgb, 'EdgeColor', 'none', 'FaceColor', 'interp', 'FaceLighting', 'none');
base = min(Zs(:)) - 0.06*(max(Zs(:)) - min(Zs(:)) + 1);
fill3(ax, [Lo(1,:) fliplr(Lo(1,:))], [La(1,:) fliplr(La(1,:))], [Zs(1,:) base*ones(1, size(Zs,2))], cols(5,:), 'EdgeColor', 'none');
fill3(ax, [Lo(:,end)' fliplr(Lo(:,end)')], [La(:,end)' fliplr(La(:,end)')], [Zs(:,end)' base*ones(1, size(Zs,1))], cols(5,:), 'EdgeColor', 'none');
H = 0.35*(max(Zs(:)) - base);
zat = @(p) interp2(Lo, La, Zs, min(max(p(1), lo(1)), lo(end)), min(max(p(2), la(1)), la(end)), 'linear');
if S.flow
    for i = 1:size(S.park, 1)
        d = sum((S.proc - S.park(i,:)).^2, 2);  [~, o] = sort(d);
        for j = o(1:min(2, end))'
            t = linspace(0, 1, 50)';  P = S.proc(j,:) + t*(S.park(i,:) - S.proc(j,:));
            zz = arrayfun(@(k) zat(P(k,:)), 1:50)' + H*0.25*sin(pi*t) + H*0.05;
            plot3(ax, P(:,1), P(:,2), zz, 'Color', cols(3,:), 'LineWidth', 2.0);
        end
    end
end
ap_pins(ax, S.park, zat, H*0.90, cols(1,:), 'h', 11, S.parkLab, st);
for i = 1:size(S.proc, 1)
    ap_pins(ax, S.proc(i,:), zat, H*0.60, cols(2,:), 'o', 5 + 0.22*S.procS(i), S.procLab(i), st);
end
ap_pins(ax, S.firm, zat, H*0.75, cols(3,:), '^', 8, {}, st);
ap_pins(ax, S.node, zat, H*0.45, cols(4,:), 's', 7, {}, st);
axis(ax, 'off');  view(ax, az, 32);  set(ax, 'Projection', 'orthographic', 'Clipping', 'off');
pbaspect(ax, [1.6 1 0.32]);
xlim(ax, [lo(1) lo(end)]);  ylim(ax, [la(1) la(end)]);  zlim(ax, [base max(Zs(:))*1.25 + H]);
end

function ap_pins(ax, P, zat, h, col, mk, ms, lab, st)
for i = 1:size(P, 1)
    z0 = zat(P(i,:));
    plot3(ax, [P(i,1) P(i,1)], [P(i,2) P(i,2)], [z0 z0 + h], 'Color', col, 'LineWidth', 1.2);
    plot3(ax, P(i,1), P(i,2), z0 + h, mk, 'MarkerSize', ms, 'MarkerFaceColor', col, 'MarkerEdgeColor', 'w', 'LineWidth', 0.6);
    if ~isempty(lab)
        text(ax, P(i,1), P(i,2), z0 + h*1.45, lab{i}, 'FontName', st.font, 'FontWeight', 'bold', 'FontSize', 9, ...
             'Color', col, 'HorizontalAlignment', 'center');
    end
end
end

function M = ap_member_mat(Mf, X, fld, r)
%AP_MEMBER_MAT Weather member x year matrix; the core pathway when no ensemble exists
M = [];
for e = 1:numel(Mf)
    s = Mf{e};
    if isstruct(s) && isfield(s, fld); M(end+1,:) = s.(fld)(r,:); end   %#ok<AGROW>
end
if isempty(M)
    if strcmp(fld, 'dFr'); M = X.dF(r,:)./max(X.peak(r,:), 1);
    else; M = (X.procActive(r,:) + X.procIdle(r,:))/max(X.procActive(r,1), 1e-9); end
end
end

function ap_card(f, rect, M, cm, badge, bc, st)
ax = axes(f, 'Position', rect);
imagesc(ax, M);  colormap(ax, cm);  set(ax, 'YDir', 'normal', 'XTick', [], 'YTick', [], 'Box', 'on', ...
    'LineWidth', 0.6, 'XColor', [0.33 0.33 0.33], 'YColor', [0.33 0.33 0.33]);
if max(M(:)) > min(M(:)); caxis(ax, [min(M(:)) max(M(:))]); end
annotation(f, 'ellipse', [rect(1) - 0.002, rect(2) + rect(4) - 0.020, 0.024, 0.024], 'FaceColor', bc, 'Color', 'w', 'LineWidth', 0.6);
annotation(f, 'textbox', [rect(1) - 0.002, rect(2) + rect(4) - 0.020, 0.024, 0.024], 'String', badge, 'FontName', st.font, ...
    'FontWeight', 'bold', 'FontSize', 9, 'Color', 'w', 'EdgeColor', 'none', 'Margin', 0, ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
end

function m = ap_cm(anchor, n)
x = linspace(0, 1, size(anchor,1));  xi = linspace(0, 1, n);
m = [interp1(x, anchor(:,1), xi, 'pchip')', interp1(x, anchor(:,2), xi, 'pchip')', interp1(x, anchor(:,3), xi, 'pchip')'];
m = min(max(m, 0), 1);
end

function ap_tw(part, err)
fprintf('  Terrain figure part %s failed: %s (%s line %d)\n', part, err.message, err.stack(1).name, err.stack(1).line);
end
