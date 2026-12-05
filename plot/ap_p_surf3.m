function ax = ap_p_surf3(f, rect, lab, X, Y, Z, xlab, ylab, zlab, zTickVals, zTickLab, vw)
%AP_P_SURF3 Template 1: 3D surface (viridis, fine white mesh) with colour bar
st = ap_style();
ax = ap_pax(f, rect, lab);
surf(ax, X, Y, Z, 'EdgeColor', [1 1 1], 'EdgeAlpha', 0.15, 'LineWidth', 0.2);
colormap(ax, st.cmVir);  shading(ax, 'interp');
set(ax, 'XGrid', 'on', 'YGrid', 'on', 'ZGrid', 'on', 'GridColor', [0.85 0.85 0.85], 'Box', 'on', 'BoxStyle', 'full');
view(ax, vw);
xlabel(ax, xlab);  ylabel(ax, ylab);  zlabel(ax, zlab);
if ~isempty(zTickVals); set(ax, 'ZTick', zTickVals, 'ZTickLabel', zTickLab); end
cb = colorbar(ax, 'eastoutside');  cb.FontName = st.font;  cb.FontSize = st.fsS;  cb.Label.String = zlab;
if ~isempty(zTickVals); cb.Ticks = zTickVals; cb.TickLabels = zTickLab; end
ax.Position = rect;  cb.Position = [rect(1) + rect(3) + 0.01, rect(2) + 0.15*rect(4), 0.008, 0.6*rect(4)];
end
