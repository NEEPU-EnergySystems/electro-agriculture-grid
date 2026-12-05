function [f, ax] = ap_fig(wcm, hcm)
%AP_FIG New single-axes figure (size in cm)
st = ap_style();
if nargin < 1; wcm = st.wSingle; end
if nargin < 2; hcm = 0.72*wcm; end
f = figure('Color', 'w', 'Units', 'centimeters', 'Position', [2 2 wcm hcm], ...
           'PaperUnits', 'centimeters', 'PaperSize', [wcm hcm], 'Renderer', 'painters');
ax = axes(f, 'Units', 'normalized', 'Position', [0.14 0.16 0.80 0.78]);
set(ax, 'FontName', st.font, 'FontSize', st.fs, 'LineWidth', st.axLw, 'Box', 'off', ...
        'TickDir', 'out', 'TickLength', [0.012 0.012], 'XColor', st.ink, 'YColor', st.ink, ...
        'Layer', 'top', 'Color', 'none');
hold(ax, 'on');
end
