function S = ap_art_invest(S, D, P, SC, t, yr, cFull, dem, A, act, pS)
%AP_ART_INVEST Investment and regional siting of electro-agriculture capacity
Pa = P.art;
for c = 1:2
    idx = find(D.country == c);
    el = ap_eligible(D, SC, c);
    if isempty(el); continue; end
    demT = sum(dem(idx))*(1 + P.mkt.growth(c))^Pa.buildLag;
    pipe = sum(S.Ks(idx)) + sum(sum(S.artQueue(idx,:)));
    if strcmp(SC.path, 'market')
        pRef = mean(pS(idx))*P.mkt.wtpFactor(4);
        cmin = min(cFull(el));
        add = 0;
        if cmin < 0.95*pRef; add = 0.03*demT*min(1, (pRef - cmin)/pRef*5); end
    else
        shareT = ap_share_path(SC, c, yr + Pa.buildLag)*S.pol.shareAdj(c);
        add = max(0, shareT*demT/Pa.uNormal - pipe);
    end
    if add <= 1e-9; continue; end
    if isfield(act, 'alloc') && numel(act.alloc) >= c && ~isempty(act.alloc{c})
        wts = max(act.alloc{c}(:), 0);
        if numel(wts) ~= numel(el) || sum(wts) <= 0
            error('act.alloc{%d} must match the number of eligible regions (%d)', c, numel(el));
        end
        wts = wts/sum(wts);
    else
        cst = cFull(el);
        [cs, ord] = sort(cst);
        nTop = min(Pa.topK, numel(el));
        wc = zeros(numel(el),1);
        wc(ord(1:nTop)) = exp(-Pa.kappa*(cs(1:nTop) - cs(1))/cs(1));
        wc = wc/sum(wc);
        have = S.Ks(el) + sum(S.artQueue(el,:), 2);
        if sum(have) > 0
            wts = (1 - Pa.herd)*wc + Pa.herd*have/sum(have);
        else
            wts = wc;
        end
    end
    alloc = add*wts;
    for i = 1:numel(el)
        r = el(i);
        if alloc(i) <= 1e-9; continue; end
        d = 0;
        if P.risk.on && S.cum < P.risk.scaleCum
            u = SC.rnd.delay(min(t, size(SC.rnd.delay,1)), r);
            if u < P.risk.delayProb; d = 1 + (u < P.risk.delayProb/2); end
            d = min(d, P.risk.delayMax);
        end
        col = Pa.buildLag + d;
        S.artQueue(r, col) = S.artQueue(r, col) + alloc(i);
        if D.demandOnly(r); continue; end
        E = alloc(i)*1000*A.eUnit*Pa.dedRE;
        cfw = mean(D.prof.typWind(r,:,:), 'all');
        cfs = mean(D.prof.typSolar(r,:,:), 'all');
        S.reQW(r,col) = S.reQW(r,col) + 0.6*E/(8760*max(cfw,0.05));
        S.reQS(r,col) = S.reQS(r,col) + 0.4*E/(8760*max(cfs,0.05));
    end
end
end
