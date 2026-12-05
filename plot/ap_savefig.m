function ap_savefig(C, f, name)
%AP_SAVEFIG Export vector PDF, 600 dpi PNG and editable FIG
p = fullfile(C.figDir, name);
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
