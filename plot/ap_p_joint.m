function ax = ap_p_joint(f, rect, lab, groups, xr, yr, xlab, ylab, zone, zlab, note)
%AP_P_JOINT Template 6: scatter with 2D kernel density contours, marginal densities and shaded zone
st = ap_style();
w = rect(3);  h = rect(4);
ax  = ap_pax(f, [rect(1), rect(2), 0.86*w, 0.80*h], '');
if ~isempty(lab)
    annotation(f, 'textbox', [max(rect(1) - 0.075, 0.002), rect(2) + h - 0.01, 0.03, 0.03], 'String', lab, 'FontName', st.font, ...
        'FontWeight', 'bold', 'FontSize', 16, 'EdgeColor', 'none', 'VerticalAlignment', 'bottom', 'Margin', 0);
end
axT = axes(f, 'Units', 'normalized', 'Position', [rect(1), rect(2) + 0.81*h, 0.86*w, 0.17*h], 'Visible', 'off');  hold(axT, 'on');
axR = axes(f, 'Units', 'normalized', 'Position', [rect(1) + 0.87*w, rect(2), 0.10*w, 0.80*h], 'Visible', 'off');  hold(axR, 'on');
set(axT, 'Units', 'normalized');  set(axR, 'Units', 'normalized');
if ~isempty(zone)
    fill(ax, [zone(1) zone(2) zone(2) zone(1)], [yr(1) yr(1) yr(2) yr(2)], [0.937 0.886 0.839], 'EdgeColor', 'none');
end
gx = linspace(xr(1), xr(2), 200);  gy = linspace(yr(1), yr(2), 200);
hs = gobjects(numel(groups),1);
for k = 1:numel(groups)
    g = groups(k);  c = g.color;
    hs(k) = scatter(ax, g.x, g.y, 4, c, 'filled', 'MarkerFaceAlpha', 0.22, 'MarkerEdgeColor', 'none');
    [Z, zx, zy] = ap_kde2(g.x, g.y, xr, yr, 90);
    v = sort(Z(Z > 0.02*max(Z(:))));
    if numel(v) > 10
        lev = v(max(1, round([0.30 0.55 0.75 0.90]*numel(v))));
        lw = [0.8 1.1 1.4 1.8];
        for q = 1:4
            contour(ax, zx, zy, Z, lev(q)*[1 1], 'LineColor', c, 'LineWidth', lw(q));
        end
    end
    dx = ap_kde1(g.x, gx);  dy = ap_kde1(g.y, gy);
    fill(axT, [gx fliplr(gx)], [dx zeros(size(dx))], c, 'FaceAlpha', 0.18, 'EdgeColor', 'none');
    plot(axT, gx, dx, '-', 'Color', c, 'LineWidth', 1.2);
    fill(axR, [dy zeros(size(dy))], [gy fliplr(gy)], c, 'FaceAlpha', 0.18, 'EdgeColor', 'none');
    plot(axR, dy, gy, '-', 'Color', c, 'LineWidth', 1.2);
end
xlim(ax, xr);  ylim(ax, yr);  xlim(axT, xr);  ylim(axR, yr);
grid(ax, 'on');  ax.GridColor = [0.85 0.85 0.85];  ax.GridAlpha = 0.6;
xlabel(ax, xlab);  ylabel(ax, ylab);
lg = legend(ax, hs, {groups.name}, 'Location', 'best', 'Box', 'off', 'FontSize', st.fsS, 'FontName', st.font);
lg.ItemTokenSize = [8 8];
if ~isempty(note); ap_note_red(f, rect, note); end
end
