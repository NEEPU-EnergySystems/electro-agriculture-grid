function D = ap_derive_geo(D)
%AP_DERIVE_GEO Transport distances between regions (great-circle distance x detour factor)
R = D.R;
lat = deg2rad(D.lat(:)); lon = deg2rad(D.lon(:));
dist = zeros(R);
for i = 1:R
    for j = 1:R
        dlat = lat(j) - lat(i); dlon = lon(j) - lon(i);
        a = sin(dlat/2)^2 + cos(lat(i))*cos(lat(j))*sin(dlon/2)^2;
        dist(i,j) = 2*6371*asin(min(1, sqrt(a)));
    end
end
D.dist = 1.25*dist;
end
