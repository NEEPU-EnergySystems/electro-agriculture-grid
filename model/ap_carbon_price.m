function cp = ap_carbon_price(P, c, yr)
%AP_CARBON_PRICE Carbon price path (CNY per tCO2)
k = P.pol.carbonPath{c};
cp = interp1(k(1,:), k(2,:), min(max(yr, k(1,1)), k(1,end)), 'linear');
end
