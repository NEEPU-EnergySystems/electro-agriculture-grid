function ax = ap_p_parcoord(f, rect, lab, mean_, thin, names, metNames, hi, note)
%AP_P_PARCOORD Template 7: parallel coordinates (thin lines per scheme and year, band for 25–75%, thick line for the mean)
st = ap_style();
ax = ap_pax(f, rect, lab, false);
set(ax, 'Color', st.sand);
nM = size(mean_,2);  xk = 1:nM;
for x = xk; plot(ax, [x x], [0 1.05], '-', 'Color', 'w', 'LineWidth', 1.6); end
for y = 0:0.1:1; plot(ax, [0.8 nM + 0.2], [y y], '-', 'Color', 'w', 'LineWidth', 0.6); end
mk = {'o','o','s','^','v','d','p','h'};  ls = {'-','-','--','-','--','-',':','-.'};
for i = 1:size(mean_,1)
    c = [0.33 0.33 0.33];  if i == hi; c = st.org; end
    T = thin{i};
    for r = 1:size(T,1); plot(ax, xk, T(r,:), '-', 'Color', [c 0.22], 'LineWidth', 0.4); end
    if (i == hi || i == 2) && size(T,1) > 3
        q1 = zeros(1,nM);  q3 = q1;
        for j = 1:nM; s = sort(T(:,j)); q1(j) = s(max(1, round(0.25*numel(s)))); q3(j) = s(max(1, round(0.75*numel(s)))); end
        fill(ax, [xk fliplr(xk)], [q1 fliplr(q3)], c, 'FaceAlpha', 0.16, 'EdgeColor', 'none');
    end
end
h = gobjects(size(mean_,1),1);
for i = 1:size(mean_,1)
    if i == hi
        h(i) = plot(ax, xk, mean_(i,:), '-o', 'Color', st.org, 'LineWidth', 2.4, 'MarkerSize', 6, ...
                    'MarkerFaceColor', st.org, 'MarkerEdgeColor', 'w');
    else
        h(i) = plot(ax, xk, mean_(i,:), ls{1 + mod(i-1, numel(ls))}, 'Color', [0.07 0.07 0.07], 'LineWidth', 1.1, ...
                    'Marker', mk{1 + mod(i-1, numel(mk))}, 'MarkerSize', 5, 'MarkerFaceColor', 'w');
    end
end
set(ax, 'XTick', xk, 'XTickLabel', metNames, 'XLim', [0.8 nM + 0.2], 'YLim', [0 1.05], 'FontSize', st.fsS, 'XTickLabelRotation', 20);
ylabel(ax, 'Normalised score (best = 1)');
lg = legend(ax, h, names, 'Orientation', 'horizontal', 'Box', 'off', 'FontSize', st.fsS, 'FontName', st.font);
lg.Units = 'normalized';  lg.Position(1:2) = [rect(1), rect(2) + rect(4) + 0.004];
if ~isempty(note); ap_note_red(f, rect, note); end
end
