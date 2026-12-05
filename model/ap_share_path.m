function s = ap_share_path(SC, c, yr)
%AP_SHARE_PATH Electro-agriculture responsibility share path (linear interpolation between nodes)
k = SC.knots{c};
if yr <= k(1,1)
    s = k(2,1);
elseif yr >= k(1,end)
    s = k(2,end);
else
    s = interp1(k(1,:), k(2,:), yr, 'linear');
end
end
