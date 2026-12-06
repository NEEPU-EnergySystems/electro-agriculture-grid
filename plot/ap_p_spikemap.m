function ax = ap_p_spikemap(f, rect, lab, G, D, v1, v2, mem1, routes, arcShare, note, opt)
%  opt (optional): .regRGB Rx3 region fill (NaN for default); .lab1/.lab2 spike labels; .noArc hides the share arc
st = ap_style();
if nargin < 12; opt = struct(); end
if ~isfield(opt, 'regRGB'); opt.regRGB = nan(G.R, 3); end
if ~isfield(opt, 'lab1'); opt.lab1 = 'Firm-capacity duty'; end
if ~isfield(opt, 'lab2'); opt.lab2 = 'Grid reinforcement'; end
if ~isfield(opt, 'keyRGB'); opt.keyRGB = zeros(0,3); opt.keyLab = {}; end
if ~isfield(opt, 'keyTitle'); opt.keyTitle = ''; end
if ~isfield(opt, 'noArc'); opt.noArc = false; end
ax = ap_pax(f, rect, lab, false);  axis(ax, 'off');  axis(ax, 'equal');
sk = tand(14);  sy = 0.52;
T = @(v) [v(:,1) - sk*v(:,2), sy*v(:,2)];
sh = [60 -140];
allR = [G.ctx, G.reg{:}];
for k = 1:numel(allR)
    v = T(allR{k});  patch(ax, v(:,1) + sh(1), v(:,2) + sh(2)*sy, [0.80 0.85 0.90], 'EdgeColor', 'none');
end
for k = 1:numel(G.ctx)
    v = T(G.ctx{k});  patch(ax, v(:,1), v(:,2), [0.90 0.89 0.87], 'EdgeColor', [0.80 0.76 0.70], 'LineWidth', 0.3);
end
for r = 1:G.R
    for k = 1:numel(G.reg{r})
        fc = [0.945 0.937 0.918];  if all(isfinite(opt.regRGB(r,:))); fc = opt.regRGB(r,:); end
        v = T(G.reg{r}{k});  patch(ax, v(:,1), v(:,2), fc, 'EdgeColor', [0.80 0.76 0.70], 'LineWidth', 0.4);
    end
end
Hs = 900/max([v1(:); v2(:); eps]);  C = T(G.cent);
for k = 1:size(routes,1)
    p1 = C(routes(k,1),:);  p2 = C(routes(k,2),:);  m = (p1 + p2)/2 + [0 380];
    t = linspace(0, 1, 50)';  P = (1 - t).^2.*p1 + 2*(1 - t).*t.*m + t.^2.*p2;
    plot(ax, P(:,1), P(:,2), '--', 'Color', [0.47 0.47 0.47], 'LineWidth', 1.0);
end
spk = @(x, y, h, c, w, a, e) patch(ax, [x - w, x + w, x], [y, y, y + h], c, 'FaceAlpha', a, 'EdgeColor', e, 'LineWidth', 0.5);
for r = 1:G.R
    x = C(r,1);  y = C(r,2);
    if v1(r) > 0
        for e = 1:size(mem1,2)
            dx = 45*cos(2*pi*e/size(mem1,2));  dy = 18*sin(2*pi*e/size(mem1,2));
            spk(x - 30 + dx, y + dy, Hs*mem1(r,e), st.org, 16, 0.45, 'none');
        end
        spk(x - 30, y, Hs*v1(r), st.org, 38, 1, [0.23 0.16 0.13]);
    end
    if v2(r) > 0; spk(x + 30, y, Hs*v2(r), st.blue, 38, 1, [0.23 0.16 0.13]); end
    plot(ax, x, y, 'o', 'MarkerSize', 2.5, 'MarkerFaceColor', [0.13 0.13 0.13], 'MarkerEdgeColor', 'none');
end
[~, top] = sort(max(v1, v2), 'descend');  top = top(max(v1(top), v2(top)) > 0);  top = top(1:min(6, numel(top)));
bx = zeros(0, 4);                                   % extents of placed labels; a new label that overlaps moves down
for r = top(:)'
    cr = top(D.country(top) == D.country(r));  [~, w] = min(C(cr,1));
    yt = C(r,2) + Hs*max(v1(r), v2(r));
    lf = cr(w) == r && numel(cr) > 1;  wd = 150*numel(D.nameEn{r});
    if lf; xb = C(r,1) - 90 - [wd 0]; else; xb = C(r,1) + 90 + [0 wd]; end
    for it = 1:8
        hit = bx(:,1) < xb(2) & bx(:,2) > xb(1) & bx(:,3) < yt + 330 & bx(:,4) > yt;
        if ~any(hit); break; end
        yt = min(bx(hit,3)) - 340;
    end
    bx(end+1, :) = [xb yt yt + 330]; %#ok<AGROW>
    if lf
        text(ax, C(r,1) - 90, yt, D.nameEn{r}, 'FontName', st.font, 'FontWeight', 'bold', 'FontSize', st.fsS, ...
             'Color', st.ink, 'HorizontalAlignment', 'right', 'VerticalAlignment', 'bottom');
    else
        text(ax, C(r,1) + 90, yt, D.nameEn{r}, 'FontName', st.font, 'FontWeight', 'bold', 'FontSize', st.fsS, ...
             'Color', st.ink, 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
    end
end
xs = [min(C(:,1)) max(C(:,1))];
if ~opt.noArc  W = diff(xs) + 3000;  cx = mean(xs);  R = 0.62*W;
mb = min(cellfun(@(v) min(v(:,2)), cellfun(@(q) T(q), allR, 'UniformOutput', false)));
cy = mb - 900 + R;
a0 = 238;  span = 64;  a1 = a0 + span*arcShare(1);
segA = {[a0 a1], [a1 + 0.5, a0 + span]};  cA = {st.org, st.blue};
txt = {sprintf('Away from crop belts %.0f%%', 100*arcShare(1)), sprintf('Within crop belts %.0f%%', 100*arcShare(2))};
for q = 1:2
    th = linspace(segA{q}(1), segA{q}(2), 60)*pi/180;
    xo = cx + R*cos(th);  yo = cy + R*sin(th);  xi = cx + (R - 300)*cos(th);  yi = cy + (R - 300)*sin(th);
    patch(ax, [xo fliplr(xi)], [yo fliplr(yi)], cA{q}, 'EdgeColor', 'none');
    tm = mean(segA{q})*pi/180;
    text(ax, cx + (R + 260)*cos(tm), cy + (R + 260)*sin(tm), txt{q}, 'Color', st.ink, 'FontName', st.font, 'FontWeight', 'bold', ...
         'FontSize', st.fsS, 'Rotation', mean(segA{q}) + 90, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
end
else
mb = min(cellfun(@(v) min(v(:,2)), cellfun(@(q) T(q), allR, 'UniformOutput', false)));
end
yT = max(C(:,2)) + 1500 + 450*(size(opt.keyRGB,1) > 0);  xk = xs(1);  xMax = xs(2);
kk = [{st.org; st.blue}; num2cell(opt.keyRGB, 2)];  kl = [{opt.lab1; opt.lab2}; opt.keyLab(:)];
for q = 1:numel(kl)
    if q == 3
        xk = xs(1);  yT = yT - 450;
        if ~isempty(opt.keyTitle)
            text(ax, xk, yT, opt.keyTitle, 'FontName', st.font, 'FontWeight', 'bold', 'FontSize', st.fsS, 'Color', st.ink, 'VerticalAlignment', 'middle');
            xk = xk + 150*numel(opt.keyTitle) + 350;
        end
    end
    if q <= 2; patch(ax, xk + [0 220 110], yT + [-130 -130 210], kk{q}, 'EdgeColor', 'none');
    else; patch(ax, xk + [0 240 240 0], yT + [-120 -120 120 120], kk{q}, 'EdgeColor', [0.80 0.76 0.70], 'LineWidth', 0.4); end
    text(ax, xk + 330, yT, kl{q}, 'FontName', st.font, 'FontWeight', 'bold', 'FontSize', st.fsS, 'Color', st.ink, 'VerticalAlignment', 'middle');
    xk = xk + 330 + 150*numel(kl{q}) + 450;  xMax = max(xMax, xk);
end
yT = max(C(:,2)) + 1500 + 450*(size(opt.keyRGB,1) > 0);
text(ax, mean(C(D.country == 2, 1)), max(C(:,2)) + 700, 'United States', 'FontName', st.font, 'FontWeight', 'bold', ...
     'FontSize', st.fs, 'HorizontalAlignment', 'center');
text(ax, mean(C(D.country == 1, 1)), max(C(:,2)) + 700, 'China', 'FontName', st.font, 'FontWeight', 'bold', ...
     'FontSize', st.fs, 'HorizontalAlignment', 'center');
if opt.noArc; yb = mb - 300; else; yb = cy - R - 800; end
xlim(ax, [xs(1) - 1500, max(xs(2) + 1500, xMax)]);  ylim(ax, [yb, yT + 400]);
if ~isempty(note); ap_note_red(f, rect, note); end
end
