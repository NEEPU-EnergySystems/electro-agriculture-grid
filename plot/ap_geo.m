function G = ap_geo(C, D)
%AP_GEO Regional geometry of China and the US on one canvas (Albers equal-area, US left, China right, same scale)
fc = fullfile(C.outDir, sprintf('geo_cache_R%d.mat', D.R));
if exist(fc, 'file'); L = load(fc); G = L.G; return; end
fCN = fullfile(C.dataDir, 'geo', 'china_standard.geojson');
isStd = exist(fCN, 'file') == 2;
if ~isStd; fCN = fullfile(C.dataDir, 'geo', 'china.json'); end
fUS = fullfile(C.dataDir, 'geo', 'us.json');
G.R = D.R;  G.reg = cell(D.R,1);  G.ctx = {};  G.cent = zeros(D.R,2);
if exist(fCN, 'file') && exist(fUS, 'file')
    G.mode = 'polygon';
    [fCNpoly, nmCN, lnCN] = ap_read_geojson(fCN);
    [fUSpoly, nmUS] = ap_read_geojson(fUS);
    rawCN = fCNpoly;
    for i = 1:numel(fCNpoly)
        keep = cellfun(@(q) max(q(:,2)) >= 18.0, fCNpoly{i});
        fCNpoly{i} = fCNpoly{i}(keep);
    end
    dropUS = {'Alaska','Hawaii','Puerto Rico'};
    keepU = ~ismember(nmUS, dropUS);  fUSpoly = fUSpoly(keepU);  nmUS = nmUS(keepU);
    [xU, yU] = ap_project_all(fUSpoly, 2);
    [xC, yC] = ap_project_all(fCNpoly, 1);
    off = ap_offset(xU, xC);
    offY = ap_midy(yU) - ap_midy(yC);
    for i = 1:numel(xC); for k = 1:numel(xC{i}); xC{i}{k} = xC{i}{k} + off; yC{i}{k} = yC{i}{k} + offY; end; end
    featR = [ap_pack(xU, yU); ap_pack(xC, yC)];
    G.ctx = [featR{:}];
    G.mainLines = {};  G.inset = struct('rings', {{}}, 'lines', {{}}, 'win', []);
    for k = 1:numel(lnCN)
        q = lnCN{k};
        [x, y] = ap_albers(q(:,1), q(:,2), 1);
        if max(q(:,2)) < 24.5 && min(q(:,1)) > 104 && (min(q(:,2)) < 18 || max(q(:,1)) > 116.5 && min(q(:,2)) < 21.6)
            G.inset.lines{end+1} = [x(:) y(:)];
        elseif min(q(:,2)) >= 18
            G.mainLines{end+1} = [x(:) + off, y(:) + offY];
        end
    end
    lonW = [105.5 124.5];  latW = [3.0 24.8];
    for i = 1:numel(rawCN)
        for k = 1:numel(rawCN{i})
            q = rawCN{i}{k};
            if max(q(:,1)) < lonW(1) || min(q(:,1)) > lonW(2) || max(q(:,2)) < latW(1) || min(q(:,2)) > latW(2); continue; end
            [x, y] = ap_albers(q(:,1), q(:,2), 1);
            G.inset.rings{end+1} = [x(:) y(:)];
        end
    end
    [wx, wy] = ap_albers([lonW(1) lonW(2) lonW(2) lonW(1)], [latW(1) latW(1) latW(2) latW(2)], 1);
    G.inset.win = [min(wx) max(wx) min(wy) max(wy)];
    G.approval = '';
    if isStd; G.approval = 'GS(2024)0650'; end
    nmAll = [ap_norm(nmUS); ap_norm(nmCN)];
    for r = 1:D.R
        keys = ap_norm(D.geoKeys{r});
        id = find(ismember(nmAll, keys));
        G.reg{r} = [featR{id}];
        if isempty(G.reg{r})
            warning('No boundary found for region %s (geo_keys)', D.name{r});
            [px, py] = ap_albers(D.lon(r), D.lat(r), D.country(r));
            if D.country(r) == 1; px = px + off; py = py + offY; end
            G.reg{r} = {ap_hexagon(px, py, 150)};
        end
        G.cent(r,:) = ap_centroid(G.reg{r});
    end
else
    G.mode = 'hex';
    [px, py] = deal(zeros(D.R,1));
    for r = 1:D.R; [px(r), py(r)] = ap_albers(D.lon(r), D.lat(r), D.country(r)); end
    s = 330;
    off = max(px(D.country==2)) - min(px(D.country==1)) + 6*s;
    px(D.country==1) = px(D.country==1) + off;
    iC = D.country == 1;  iU = D.country == 2;
    py(iC) = py(iC) + (mean([min(py(iU)) max(py(iU))]) - mean([min(py(iC)) max(py(iC))]));
    [hx, hy] = ap_hex_assign(px, py, s);
    for r = 1:D.R
        G.reg{r} = {ap_hexagon(hx(r), hy(r), 0.96*s)};
        G.cent(r,:) = [hx(r) hy(r)];
    end
end
allXY = [G.reg{:}, G.ctx];
xs = cellfun(@(v) [min(v(:,1)) max(v(:,1))], allXY, 'UniformOutput', false);  xs = vertcat(xs{:});
ys = cellfun(@(v) [min(v(:,2)) max(v(:,2))], allXY, 'UniformOutput', false);  ys = vertcat(ys{:});
G.bbox = [min(xs(:,1)) max(xs(:,2)) min(ys(:,1)) max(ys(:,2))];
save(fc, 'G');
end

function [polys, names, lines] = ap_read_geojson(f)
%  Polygons are returned as ring lists by province or state; boundary lines separately
lines = {};
txt = fileread(f);
J = jsondecode(txt);
F = J.features;
if ~iscell(F); F = num2cell(F); end
polys = cell(numel(F),1);  names = cell(numel(F),1);
for i = 1:numel(F)
    pr = F{i}.properties;
    if isfield(pr, 'name'); names{i} = char(pr.name);
    elseif isfield(pr, 'NAME'); names{i} = char(pr.NAME);
    elseif isfield(pr, 'name_zh'); names{i} = char(pr.name_zh);
    else; names{i} = ''; end
    g = F{i}.geometry;
    if isempty(g) || ~isfield(g, 'coordinates'); polys{i} = {}; continue; end
    if any(strcmp(g.type, {'LineString','MultiLineString'}))
        lines = [lines, ap_rings(g.coordinates)];   %#ok<AGROW>
        polys{i} = {};  names{i} = '';
        continue;
    end
    polys{i} = ap_rings(g.coordinates);
end
end

function R = ap_rings(c)
%AP_RINGS Outer and inner rings from Polygon/MultiPolygon coordinates
R = {};
if iscell(c)
    for k = 1:numel(c); R = [R, ap_rings(c{k})]; end   %#ok<AGROW>
    return;
end
if isempty(c); return; end
sz = size(c);
if numel(sz) == 2 && sz(2) == 2
    R = {c};
elseif numel(sz) == 3 && sz(3) == 2
    for i = 1:sz(1); R{end+1} = reshape(c(i,:,:), [], 2); end   %#ok<AGROW>
elseif numel(sz) == 4 && sz(4) == 2
    for i = 1:sz(1)
        for j = 1:sz(2); R{end+1} = reshape(c(i,j,:,:), [], 2); end   %#ok<AGROW>
    end
end
end

function [X, Y] = ap_project_all(polys, cty)
X = cell(size(polys));  Y = X;
for i = 1:numel(polys)
    X{i} = cell(size(polys{i}));  Y{i} = X{i};
    for k = 1:numel(polys{i})
        q = polys{i}{k};
        [X{i}{k}, Y{i}{k}] = ap_albers(q(:,1), q(:,2), cty);
    end
end
end

function P = ap_pack(X, Y)
P = cell(numel(X),1);
for i = 1:numel(X)
    P{i} = cell(1, numel(X{i}));
    for k = 1:numel(X{i}); P{i}{k} = [X{i}{k}(:) Y{i}{k}(:)]; end
end
end

function off = ap_offset(xU, xC)
mx = -inf;  mn = inf;
for i = 1:numel(xU); for k = 1:numel(xU{i}); mx = max(mx, max(xU{i}{k})); end; end
for i = 1:numel(xC); for k = 1:numel(xC{i}); mn = min(mn, min(xC{i}{k})); end; end
off = mx - mn + 900;
end

function n = ap_norm(n)
if ischar(n); n = {n}; end
sfx = {char([29305 21035 34892 25919 21306]),char([32500 21566 23572 33258 27835 21306]),char([22766 26063 33258 27835 21306]),char([22238 26063 33258 27835 21306]),char([33258 27835 21306]),char([30465]),char([24066])};
for i = 1:numel(n)
    s = strtrim(n{i});
    for k = 1:numel(sfx)
        if endsWith(s, sfx{k}) && numel(s) > numel(sfx{k}); s = s(1:end-numel(sfx{k})); break; end
    end
    n{i} = lower(s);
end
n = n(:);
end

function [x, y] = ap_albers(lon, lat, cty)
%AP_ALBERS Albers equal-area conic projection (km)
if cty == 1
    p1 = 25; p2 = 47; l0 = 105; f0 = 0;
else
    p1 = 29.5; p2 = 45.5; l0 = -96; f0 = 23;
end
d = pi/180;  Re = 6371;
n  = (sin(p1*d) + sin(p2*d))/2;
Cc = cos(p1*d)^2 + 2*n*sin(p1*d);
r0 = sqrt(Cc - 2*n*sin(f0*d))/n;
rr = sqrt(Cc - 2*n*sin(lat*d))/n;
th = n*(lon - l0)*d;
x = Re*rr.*sin(th);
y = Re*(r0 - rr.*cos(th));
end

function m = ap_midy(Y)
lo = inf;  hi = -inf;
for i = 1:numel(Y); for k = 1:numel(Y{i}); lo = min(lo, min(Y{i}{k})); hi = max(hi, max(Y{i}{k})); end; end
m = (lo + hi)/2;
end

function v = ap_hexagon(cx, cy, s)
a = (0:5)'*pi/3 + pi/6;
v = [cx + s*cos(a), cy + s*sin(a)];
end

function [hx, hy] = ap_hex_assign(px, py, s)
%AP_HEX_ASSIGN Snap representative points to a hexagonal grid, resolving conflicts by the nearest free cell
w = sqrt(3)*s;  h = 1.5*s;
n = numel(px);  hx = zeros(n,1);  hy = zeros(n,1);
used = zeros(0,2);
[~, ord] = sort(py, 'descend');
for q = ord'
    best = inf;
    for dj = -4:4
        for di = -4:4
            j = round(py(q)/h) + dj;
            i = round((px(q) - mod(j,2)*w/2)/w) + di;
            cx = i*w + mod(j,2)*w/2;  cy = j*h;
            if ~isempty(used) && any(all(abs(used - [i j]) < 0.5, 2)); continue; end
            dd = hypot(cx - px(q), cy - py(q));
            if dd < best; best = dd; bi = i; bj = j; bx = cx; by = cy; end
        end
    end
    used(end+1,:) = [bi bj];   %#ok<AGROW>
    hx(q) = bx;  hy(q) = by;
end
end

function c = ap_centroid(polys)
A = 0;  cx = 0;  cy = 0;
for k = 1:numel(polys)
    v = polys{k};  x = v(:,1);  y = v(:,2);
    x2 = circshift(x, -1);  y2 = circshift(y, -1);
    a = x.*y2 - x2.*y;
    Ak = sum(a)/2;
    if abs(Ak) < 1e-9; continue; end
    A = A + abs(Ak);
    cx = cx + abs(Ak)*sum((x + x2).*a)/(6*Ak);
    cy = cy + abs(Ak)*sum((y + y2).*a)/(6*Ak);
end
if A > 0; c = [cx cy]/A; else; v = vertcat(polys{:}); c = mean(v, 1); end
end
