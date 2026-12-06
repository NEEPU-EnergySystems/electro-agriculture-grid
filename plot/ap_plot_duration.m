function f = ap_plot_duration(C, P, DU, D, G)   %#ok<INUSL>
%AP_PLOT_DURATION Fig. 3: tilted spike map of China and the US
st = ap_style();
f = figure('Color', 'w', 'Units', 'centimeters', 'Position', [1 1 18.3 11.5], 'PaperUnits', 'centimeters', 'PaperSize', [18.3 11.5]);
DU.inc  = DU.Fall - DU.F0;  DU.bare = DU.Fbare - DU.F0;
dd = unique(DU.days)';
Tc = nan(1,2);
for c = 1:2
    [kn, kp] = ap_kink(DU(DU.country == c, :));
    if isfinite(kn); Tc(c) = kp; else; Tc(c) = max(dd); end
end
rgb = nan(D.R, 3);  ratio = nan(D.R, 1);
fE = fullfile(C.outDir, 'event_durations.csv');
cls = [0 0.5; 0.5 0.75; 0.75 1; 1 Inf];  cCls = [0.937 0.937 0.910; 0.800 0.871 0.867; 0.557 0.725 0.737; 0.906 0.722 0.459];
clsLab = {'< 0.5', '0.5–0.75', '0.75–1', '\geq 1'};  used = false(1, 4);
if exist(fE, 'file')
    E = readtable(fE, 'TextType', 'string');  E = E(abs(E.threshold - 0.5) < 1e-9, :);
    eventIndex = ap_region_indices(D, E.region);
    for r = 1:D.R
        k = find(eventIndex == r, 1);
        if isempty(k); continue; end
        ratio(r) = E.maxDurMax(k)/Tc(D.country(r));
        q = find(ratio(r) >= cls(:,1) & ratio(r) < cls(:,2), 1);  rgb(r,:) = cCls(q,:);  used(q) = true;
    end
end
b = DU(strcmp(DU.variant, 'base') & DU.days == 14, :);
v1 = zeros(D.R, 1);  v2 = zeros(D.R, 1);
nW = numel(unique(b.window));  mem = zeros(D.R, nW);
regionIndex = ap_region_indices(D, b.region);
for k = unique(regionIndex(regionIndex > 0))'
    z = sortrows(b(regionIndex == k, :), 'window');
    pk = max(median(z.F0), 1);
    v1(k) = median(z.inc)/pk;  v2(k) = median(z.bare)/pk;  mem(k, 1:height(z)) = z.inc'/pk;
end
o = struct('regRGB', rgb, 'lab1', 'With stocks', 'lab2', 'Without stocks', 'noArc', true, ...
           'keyRGB', cCls(used,:), 'keyLab', {clsLab(used)'}, 'keyTitle', 'Longest spell / critical duration');
ap_p_spikemap(f, [0.00 0.13 1.00 0.87], '', G, D, v1, v2, mem, zeros(0,2), [0 0], '', o);
qs = {DU(DU.country == 2 & ~startsWith(DU.variant, 'tech_'), :), DU(DU.country == 1 & ~startsWith(DU.variant, 'tech_'), :)};
rc = {[0.06 0.07 0.19 0.25], [0.76 0.07 0.19 0.25]};  lb = {'', ''};  tn = {'', ''};
zmax = max(cellfun(@(q) max(ap_grid(q, 'use', dd), [], 'all'), qs));
for i = 1:2
    if isempty(qs{i}); continue; end
    [M, yv] = ap_grid(qs{i}, 'use', dd);
    ap_surf(f, rc{i}, lb{i}, dd, yv, M, zmax, tn{i}, st);
end
end

function ap_surf(f, rect, lab, dd, yv, M, zmax, tn, st)
[Xg, Yg] = meshgrid(dd, yv);
xf = linspace(dd(1), dd(end), 60);  yf = linspace(yv(1), yv(end), 40);
[Xf, Yf] = meshgrid(xf, yf);
Mf = interp2(Xg, Yg, fillmissing(M, 'nearest', 2), Xf, Yf, 'linear');
ax = ap_pax(f, rect, lab);
surf(ax, Xf, Yf, Mf, 'EdgeColor', 'none');  colormap(ax, st.cmVir);  caxis(ax, [0 zmax]);  hold(ax, 'on');
plot3(ax, Xg(:), Yg(:), M(:) + 0.01*zmax, 'o', 'MarkerSize', 2.5, 'MarkerFaceColor', st.ink, 'MarkerEdgeColor', 'w', 'LineWidth', 0.3);
zt = ap_zt(zmax);
set(ax, 'XGrid', 'on', 'YGrid', 'on', 'ZGrid', 'on', 'GridColor', [0.85 0.85 0.85], 'Box', 'on', 'BoxStyle', 'full', ...
        'XTick', dd([1 3 end]), 'YTick', yv([1 end]), 'ZTick', zt, 'XLim', dd([1 end]), 'YLim', yv([1 end]), 'ZLim', [0 zt(end)], ...
        'FontSize', st.fsS, 'Color', 'w');
view(ax, [-38 24]);
xlabel(ax, 'Spell (d)');  ylabel(ax, 'Stock use');  zlabel(ax, 'MW');
if ~isempty(tn); title(ax, tn, 'FontName', st.font, 'FontWeight', 'bold', 'FontSize', st.fsS); end
end

function t = ap_zt(z)
%AP_ZT Three vertical ticks: 0, middle and upper limit
e = 10^floor(log10(max(z, eps)));  u = ceil(z/e)*e;  t = [0 u/2 u];
end

function [M, yv] = ap_grid(q, fld, dd)
yv = unique(q.(fld))';  M = nan(numel(yv), numel(dd));
for i = 1:numel(yv)
    for j = 1:numel(dd)
        z = q(abs(q.(fld) - yv(i)) < 1e-9 & q.days == dd(j), :);
        if ~isempty(z); M(i,j) = median(z.inc, 'omitnan'); end
    end
end
end

function ap_heat(ax, dd, yv, M, cm, vmax, st)
% Colour the duration axis at true spacing using midpoints between durations
xe = [dd(1) - (dd(2) - dd(1))/2, (dd(1:end-1) + dd(2:end))/2, dd(end) + (dd(end) - dd(end-1))/2];
ye = [yv(1) - (yv(2) - yv(1))/2, (yv(1:end-1) + yv(2:end))/2, yv(end) + (yv(end) - yv(end-1))/2];
hold(ax, 'on');
for i = 1:numel(yv)
    for j = 1:numel(dd)
        if isnan(M(i,j)); continue; end
        c = cm(1 + round(min(M(i,j), vmax)/vmax*(size(cm,1) - 1)), :);
        patch(ax, xe([j j+1 j+1 j]), ye([i i i+1 i+1]), c, 'EdgeColor', [1 1 1], 'LineWidth', 0.6);
        tc = st.ink;  if M(i,j) > 0.6*vmax; tc = [1 1 1]; end
        text(ax, dd(j), yv(i), sprintf('%.0f', M(i,j)), 'HorizontalAlignment', 'center', 'FontName', st.font, ...
             'FontWeight', 'bold', 'FontSize', st.fsS - 1, 'Color', tc);
    end
end
colormap(ax, cm);  caxis(ax, [0 vmax]);
set(ax, 'XLim', xe([1 end]), 'YLim', ye([1 end]), 'XTick', dd, 'YTick', yv, 'Layer', 'top');
end

function [kn, kp] = ap_kink(q)
%AP_KINK Model critical duration: first duration at which the firm-capacity increment exceeds the plateau by 20%
b = q(strcmp(q.variant, 'base'), :);  dd = unique(b.days)';
y = arrayfun(@(d) median(b.inc(b.days == d), 'omitnan'), dd);
j = find(y > 1.2*y(1), 1);
if isempty(j) || j == 1; kn = NaN; kp = NaN; else; kn = dd(j); kp = dd(j-1); end
end

function ap_tag(ax, s, st)
text(ax, 0.04, 0.96, s, 'Units', 'normalized', 'FontName', st.font, 'FontWeight', 'bold', 'FontSize', st.fsS, ...
     'Color', st.ink, 'VerticalAlignment', 'top');
end

function v = ap_q(x, p)
x = sort(x(isfinite(x)));
if isempty(x); v = 0; return; end
v = x(max(1, min(numel(x), round(p*numel(x)))));
end

function cm = ap_cm2(a, n)
x = linspace(0, 1, size(a,1));  xi = linspace(0, 1, n);
cm = [interp1(x, a(:,1), xi)', interp1(x, a(:,2), xi)', interp1(x, a(:,3), xi)'];
end
