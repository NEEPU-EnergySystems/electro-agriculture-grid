function ap_savefig(C, f, name)
%AP_SAVEFIG Export vector PDF, 600 dpi PNG and editable FIG
p = fullfile(C.figDir, name);
ap_pad(f, 0.6);                                   % margin on all sides; export crops to content so edge labels are kept
ct = 'vector';
if ischar(f.UserData) && strcmp(f.UserData, 'raster'); ct = 'image'; end
try
    if strcmp(ct, 'image')
        exportgraphics(f, [p '.pdf'], 'ContentType', 'image', 'Resolution', 600, 'BackgroundColor', 'white');
    else
        exportgraphics(f, [p '.pdf'], 'ContentType', 'vector', 'BackgroundColor', 'white');
    end
catch
    if strcmp(ct, 'image'); print(f, [p '.pdf'], '-dpdf', '-opengl', '-r600'); else; print(f, [p '.pdf'], '-dpdf', '-painters'); end
end
try
    exportgraphics(f, [p '.png'], 'Resolution', 600, 'BackgroundColor', 'white');
catch
    print(f, [p '.png'], '-dpng', '-r600');
end
savefig(f, [p '.fig']);
close(f);
end

function ap_pad(f, pad)
%AP_PAD Enlarge the canvas by pad (cm) on every side and shift all axes, colorbars, legends and annotations
h = [findall(f, 'Type', 'axes'); findall(f, 'Type', 'colorbar'); findall(f, 'Type', 'legend'); ...
     findall(f, 'Type', 'textboxshape'); findall(f, 'Type', 'ellipseshape'); ...
     findall(f, 'Type', 'lineshape'); findall(f, 'Type', 'arrowshape')];
P = cell(numel(h), 1);  U = cell(numel(h), 1);
for i = 1:numel(h)
    U{i} = h(i).Units;  h(i).Units = 'centimeters';  P{i} = h(i).Position;
end
f.Units = 'centimeters';  fp = f.Position;
f.Position = [fp(1) fp(2) fp(3) + 2*pad fp(4) + 2*pad];
f.PaperUnits = 'centimeters';  f.PaperSize = f.Position(3:4);
for i = 1:numel(h)
    h(i).Position = P{i} + [pad pad 0 0];  h(i).Units = U{i};
end
end
