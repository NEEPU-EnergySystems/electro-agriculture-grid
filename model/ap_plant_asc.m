function asc = ap_plant_asc(S, D, P, pr)
%AP_PLANT_ASC Alternative-specific constants of crop choice, calibrated to the base-year planting structure
R = D.R;  Pa = P.agri;  B = P.beh;
if B.on; risk = B.risk*B.riskMult; else; risk = zeros(1,5); end
asc = zeros(R,4,5);
for r = 1:R
    s0 = S.area(r,:)/max(sum(S.area(r,:)), 1e-9);
    if sum(S.area(r,:)) <= 0; continue; end
    for k = 1:5
        pe = Pa.phi(k)*pr.pLag(r,:) + (1 - Pa.phi(k))*pr.pLR(r,:);
        ER = pe.*pr.yExp(r,:) + pr.sub(r,:) - pr.cost(r,:) - risk(k)*pr.revSd(r,:);
        a  = log(max(s0, 1e-4))/Pa.theta(k) - ER;
        asc(r,:,k) = a - max(a);
    end
end
end
