function [imp, Z] = ap_zone_import(D, P, S, peak)
%AP_ZONE_IMPORT Import capacity of each region during long events (events coincide within a grid area)
R = D.R;  imp = zeros(R,1);
line = D.grid.impShare(:).*peak(:)*P.trans.lineAv;
sur = max(S.firm - S.lastF, 0)*P.grid.avF;
zs = unique(D.zone(:))';
Z.zones = zs;  Z.pool = zeros(size(zs));  Z.line = line;
for q = 1:numel(zs)
    iz = find(D.zone == zs(q));
    pool = sum(sur(iz)) + P.trans.interZone*sum(peak(iz));
    Z.pool(q) = pool;
    L = sum(line(iz));
    if L <= 0; continue; end
    imp(iz) = min(line(iz), pool*line(iz)/L);
end
end
