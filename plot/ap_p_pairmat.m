function ap_p_pairmat(f, rect, lab, X, names, grp, gName)
%AP_P_PAIRMAT Template 5: pair matrix (densities, scatter, correlation tiles) with a dendrogram
st = ap_style();
k = size(X,2);
ok = all(isfinite(X), 2);  X = X(ok,:);  grp = grp(ok);
if size(X,1) > 1500; id = round(linspace(1, size(X,1), 1500)); X = X(id,:); grp = grp(id); end
[order, segs] = ap_dendro(X);
Cr = corrcoef(X);  Cr(~isfinite(Cr)) = 0;
hT = 0.13*rect(4);  W = rect(3)/k;  H = (rect(4) - hT)/k;
axD = axes(f, 'Units', 'normalized', 'Position', [rect(1), rect(2) + k*H, rect(3), hT], 'Visible', 'off');  hold(axD, 'on');
for s = 1:size(segs,1)
    plot(axD, segs(s,[1 3]), segs(s,[2 4]), '-', 'Color', st.teal, 'LineWidth', 1.6);
end
xlim(axD, [0.5 k + 0.5]);  ylim(axD, [0, max(segs(:,4))*1.05 + eps]);
annotation(f, 'textbox', [rect(1) - 0.045, rect(2) + rect(4) - 0.005, 0.03, 0.03], 'String', lab, 'FontName', st.font, ...
    'FontWeight', 'bold', 'FontSize', 16, 'EdgeColor', 'none', 'VerticalAlignment', 'bottom', 'Margin', 0);
cols = [st.navy; st.org];
for i = 1:k
    for j = 1:k
        a = order(i);  b = order(j);
        ax = axes(f, 'Units', 'normalized', 'Position', [rect(1) + (j-1)*W + 0.002, rect(2) + (k-i)*H + 0.002, W - 0.004, H - 0.004]);
        hold(ax, 'on');  set(ax, 'XTick', [], 'YTick', [], 'Box', 'off', 'XColor', 'none', 'YColor', 'none');
        if i == j
            set(ax, 'Color', [0.94 0.94 0.94]);
            g = linspace(min(X(:,a)), max(X(:,a)) + eps, 120);
            for q = 0:1
                d = ap_kde1(X(grp == q, a), g);
                fill(ax, [g fliplr(g)], [d zeros(size(d))], [0.72 0.61 0.58], 'FaceAlpha', 0.4, 'EdgeColor', 'none');
                plot(ax, g, d, '-', 'Color', cols(q+1,:), 'LineWidth', 1.1);
            end
            xlim(ax, [g(1) g(end)]);
        elseif i > j
            set(ax, 'Color', [0.94 0.94 0.94]);
            for q = 0:1
                m = grp == q;
                scatter(ax, X(m,b), X(m,a), 3, cols(q+1,:), 'filled', 'MarkerFaceAlpha', 0.45, 'MarkerEdgeColor', 'none');
            end
            axis(ax, 'tight');
        else
            r = Cr(a,b);
            c = st.cmDiv(1 + round(255*(r + 1)/2), :);
            set(ax, 'Color', c, 'XLim', [0 1], 'YLim', [0 1]);
            tc = [0.13 0.13 0.13];  if abs(r) > 0.6; tc = [1 1 1]; end
            text(ax, 0.5, 0.5, sprintf('%.2f', r), 'HorizontalAlignment', 'center', 'FontName', st.font, ...
                 'FontWeight', 'bold', 'FontSize', 9, 'Color', tc);
        end
        if j == 1
            text(ax, -0.06, 0.5, names{a}, 'Units', 'normalized', 'HorizontalAlignment', 'right', 'FontName', st.font, ...
                 'FontWeight', 'bold', 'FontSize', 10, 'Color', [0.13 0.13 0.13]);
        end
        if i == k
            text(ax, 0.5, -0.08, names{b}, 'Units', 'normalized', 'HorizontalAlignment', 'right', 'Rotation', 35, ...
                 'FontName', st.font, 'FontWeight', 'bold', 'FontSize', 10, 'Color', [0.13 0.13 0.13]);
        end
    end
end
yA = min(max(rect(2) + rect(4) + 0.005, 0.005), 0.975);
for q = 1:2
    annotation(f, 'textbox', [rect(1) + (q - 1)*0.5*rect(3), yA + 0.012, 0.5*rect(3), 0.02], 'String', [char(9679) ' ' gName{q}], ...
        'FontName', st.font, 'FontWeight', 'bold', 'FontSize', st.fsS, 'Color', cols(q,:), 'EdgeColor', 'none', ...
        'Interpreter', 'none', 'Margin', 0, 'FitBoxToText', 'off', 'VerticalAlignment', 'bottom');
end
end
