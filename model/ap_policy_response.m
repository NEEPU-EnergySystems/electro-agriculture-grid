function S = ap_policy_response(S, P, foodSelf, income, subsidy)
%AP_POLICY_RESPONSE State-dependent institutional response (applied in the following year)
if ~P.polr.on; return; end
for c = 1:2
    ratio = income(c)/max(S.income0(c), 1);
    if foodSelf(c) < P.polr.selfTrig || ratio < P.polr.incomeTrig
        S.pol.subMult(c) = min(P.polr.subMax, S.pol.subMult(c) + P.polr.subStep);
        if c == 1
            S.pol.floorMult(c) = min(P.polr.floorMax/0.92, S.pol.floorMult(c) + P.polr.floorStep);
        end
    else
        S.pol.subMult(c) = max(P.polr.subMin, S.pol.subMult(c) - P.polr.relax);
    end
    if subsidy(c) > P.polr.burdenTrig(c)
        S.pol.shareAdj(c) = max(P.polr.shareMin, S.pol.shareAdj(c) - P.polr.shareStep);
    else
        S.pol.shareAdj(c) = min(1, S.pol.shareAdj(c) + P.polr.shareStep/2);
    end
end
end
