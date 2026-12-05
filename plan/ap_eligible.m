function el = ap_eligible(D, SC, c)
%AP_ELIGIBLE Regions of a country eligible for electro-agriculture capacity (by siting scenario)
idx = find(D.country == c);
switch SC.cluster
    case 'farm';   ok = ~D.demandOnly(idx) & D.farmType(idx) == 1;
    case 'remote'; ok = ~D.demandOnly(idx) & D.farmType(idx) == 0;
    case 'demand'; ok = D.demandOnly(idx);
    otherwise;     ok = true(size(idx));
end
el = idx(ok);
end
