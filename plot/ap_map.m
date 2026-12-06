function cb = ap_map(ax, G, D, val, cmap, cl, o)
%AP_MAP Choropleth map of regions on the common China–US canvas
st = ap_style();
if nargin < 7; o = struct(); end
axis(ax, 'equal');  axis(ax, 'off');  hold(ax, 'on');
for k = 1:numel(G.ctx)
    v = G.ctx{k};
    patch(ax, v(:,1), v(:,2), st.grey, 'EdgeColor', 'w', 'LineWidth', 0.25);
end
n = 256;  lo = cl(1);  hi = cl(2);
for r = 1:G.R
    if isfield(o, 'rgb')
        c = o.rgb(r,:);
        if any(isnan(c)); c = [0.90 0.90 0.91]; end
    elseif isnan(val(r))
        c = [0.90 0.90 0.91];
    else
        k = 1 + round((n - 1)*min(max((val(r) - lo)/max(hi - lo, eps), 0), 1));
        c = cmap(k,:);
    end
    a = 1;  if isfield(o, 'alpha') && ~isnan(o.alpha(r)); a = o.alpha(r); end
    for k = 1:numel(G.reg{r})
        v = G.reg{r}{k};
        patch(ax, v(:,1), v(:,2), c, 'FaceAlpha', a, 'EdgeColor', 'w', 'LineWidth', 0.4);
    end
end
if isfield(G, 'mainLines')
    for k = 1:numel(G.mainLines)
        v = G.mainLines{k};
        plot(ax, v(:,1), v(:,2), '-', 'Color', [0.55 0.56 0.58], 'LineWidth', 0.4);
    end
end
for r = 1:G.R
    for k = 1:numel(G.reg{r})
        v = G.reg{r}{k};
        plot(ax, [v(:,1); v(1,1)], [v(:,2); v(1,2)], '-', 'Color', [1 1 1], 'LineWidth', 0.6);
    end
end
if isfield(o, 'bubble')
    b = o.bubble(:);  ref = o.bubbleRef;  smax = 260;
    for r = 1:G.R
        if ~(b(r) > 0); continue; end
        rad = smax*sqrt(b(r)/ref);
        t = linspace(0, 2*pi, 60);
        patch(ax, G.cent(r,1) + rad*cos(t), G.cent(r,2) + rad*sin(t), 'w', 'FaceAlpha', 0.0, ...
              'EdgeColor', st.ink, 'LineWidth', 0.6);
    end
    x0 = G.bbox(1) + 150;  y0 = G.bbox(3) - 60 - 0.62*ap_room(o);
    for q = 1:numel(o.bubbleLab)
        rad = smax*sqrt(o.bubbleVals(q)/ref);
        t = linspace(0, 2*pi, 60);
        plot(ax, x0 + smax + rad*cos(t), y0 + rad*sin(t), '-', 'Color', st.ink, 'LineWidth', 0.6);
        text(ax, x0 + 2*smax + 100, y0, o.bubbleLab{q}, 'FontName', st.font, 'FontWeight', 'bold', ...
             'FontSize', st.fsS, 'Color', st.ink, 'VerticalAlignment', 'middle');
        x0 = x0 + 2*smax + 100 + 120*numel(regexprep(o.bubbleLab{q}, '[\^{}]', '')) + 200;
    end
end
if isfield(o, 'label') && o.label
    for r = 1:G.R
        if isfield(o, 'labelMask') && ~o.labelMask(r); continue; end
        text(ax, G.cent(r,1), G.cent(r,2), D.abbr{r}, 'FontName', st.font, 'FontSize', st.fsS - 3, 'FontWeight', 'bold', ...
             'Color', [0.10 0.10 0.12], 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
    end
end
xU = G.cent(D.country == 2, 1);  xC = G.cent(D.country == 1, 1);
text(ax, mean([min(xU) max(xU)]), G.bbox(4) + 150, 'United States', 'FontName', st.font, 'FontSize', st.fs, ...
     'FontWeight', 'bold', 'Color', st.ink, 'HorizontalAlignment', 'center');
text(ax, mean([min(xC) max(xC)]), G.bbox(4) + 150, 'China', 'FontName', st.font, 'FontSize', st.fs, ...
     'FontWeight', 'bold', 'Color', st.ink, 'HorizontalAlignment', 'center');
x0 = max(G.cent(D.country == 2, 1)) + 300;  y0 = G.bbox(3) + 80;
plot(ax, [x0 x0 + 1000], [y0 y0], '-', 'Color', st.ink, 'LineWidth', 1.0);
text(ax, x0 + 500, y0 + 70, '1,000 km', 'FontName', st.font, 'FontSize', st.fsS, 'Color', st.ink, ...
     'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');      % label above the bar
hasInset = isfield(G, 'inset') && ~isempty(G.inset.win);
xr = G.bbox(1:2) + [-60 60];
cbRoom = ap_room(o);
yl = [G.bbox(3) - 60 - cbRoom, G.bbox(4) + 240];
xlim(ax, xr);  ylim(ax, yl);
if hasInset; ap_inset(ax, G, st); end
cb = [];
if ~isfield(o, 'noCb') || ~o.noCb
    colormap(ax, cmap);  caxis(ax, cl);
    p0 = ax.Position;  cb = colorbar(ax, 'southoutside');  ax.Position = p0;
    b = ap_drawn_box(ax, xr, yl);
    fg = ancestor(ax, 'figure');  fu = fg.Units;  fg.Units = 'centimeters';  hb = 0.22/fg.Position(4);  fg.Units = fu;
    xc = 0.42;  if isfield(o, 'bubble'); xc = 0.60; end                % shift colorbar right of the bubble key
    cb.Position = [b(1) + xc*b(3), b(2) + (0.72*cbRoom/diff(yl))*b(4), 0.28*b(3), hb];
    cb.FontName = st.font;  cb.FontSize = st.fsS;  cb.TickDirection = 'out';  cb.Box = 'off';
    cb.Color = st.ink;  cb.LineWidth = 0.4;
    if isfield(o, 'cbLabel'); cb.Label.String = o.cbLabel; cb.Label.FontSize = st.fsS; cb.Label.FontWeight = 'bold'; end
    if isfield(o, 'cbTicks'); cb.Ticks = o.cbTicks; end
    if isfield(o, 'cbTickLabels'); cb.TickLabels = o.cbTickLabels; end
    try cb.Ruler.TickLabelRotation = 0; catch; end                    % horizontal tick labels
end
end

function r = ap_room(o)
%AP_ROOM Height of the bottom strip under a map (map units) for colour bar, bubble key or category key
r = 0;
if ~isfield(o, 'noCb') || ~o.noCb || isfield(o, 'bubble'); r = 1150; end
if isfield(o, 'room'); r = o.room; end
end

function b = ap_drawn_box(ax, xr, yl)
%AP_DRAWN_BOX Actual plot box of an equal-aspect axes in the figure [x y w h] (normalized)
u = get(ax, 'Units');  set(ax, 'Units', 'normalized');  p = ax.Position;  set(ax, 'Units', u);
f = ancestor(ax, 'figure');  fu = f.Units;  f.Units = 'centimeters';  F = f.Position;  f.Units = fu;
W = p(3)*F(3);  H = p(4)*F(4);  ar = diff(xr)/diff(yl);
if W/H > ar; w = H*ar; b = [p(1) + (W - w)/2/F(3), p(2), w/F(3), p(4)];
else; h = W/ar; b = [p(1), p(2) + (H - h)/2/F(4), p(3), h/F(4)]; end
end

function ap_inset(ax, G, st)
%AP_INSET South China Sea islands inset (same projection, boundaries drawn as in the standard map)
W = G.inset.win;  xr = xlim(ax);
wd = 850;  ht = wd*(W(4) - W(3))/(W(2) - W(1));
x0 = xr(2) - wd - 20;  y0 = G.bbox(3) + 20;
s = wd/(W(2) - W(1));
tf = @(v) [x0 + (v(:,1) - W(1))*s, y0 + (v(:,2) - W(3))*s];
patch(ax, [x0 x0+wd x0+wd x0], [y0 y0 y0+ht y0+ht], 'w', 'EdgeColor', st.ink, 'LineWidth', 0.6);
for k = 1:numel(G.inset.rings)
    v = tf(G.inset.rings{k});
    v(:,1) = min(max(v(:,1), x0), x0 + wd);  v(:,2) = min(max(v(:,2), y0), y0 + ht);
    patch(ax, v(:,1), v(:,2), st.grey, 'EdgeColor', [0.6 0.6 0.62], 'LineWidth', 0.25);
end
for k = 1:numel(G.inset.lines)
    v = tf(G.inset.lines{k});
    plot(ax, v(:,1), v(:,2), '-', 'Color', st.ink, 'LineWidth', 0.6);
end
if isfield(G, 'approval') && ~isempty(G.approval)
    text(ax, x0 + wd, y0 - 40, ['Approval No. ' G.approval], 'FontName', st.font, 'FontSize', 7, ...
         'Color', st.greyD, 'HorizontalAlignment', 'right', 'VerticalAlignment', 'top');
end
end
