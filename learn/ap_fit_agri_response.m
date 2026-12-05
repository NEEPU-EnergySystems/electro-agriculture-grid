function [P, rep] = ap_fit_agri_response(C, D, P)
%AP_FIT_AGRI_RESPONSE Learn planting responses (adjustment speed, profit sensitivity, conformity) from historical panels
rep = struct('fitted', false);
if ~isfield(D, 'panel') || ~isfield(D.panel, 'areaPanel')
    fprintf('  data/agri_panel.mat not provided; default planting responses used\n');
    return;
end
Ap = D.panel.areaPanel;  Pp = D.panel.pricePanel;  Y = size(Ap,3);
lamG = 0.4:0.2:2.0;  thG = 0.4:0.2:2.0;  hG = [0 0.5 1 1.5];
best = inf(1,2);  bl = ones(1,2);  bt = ones(1,2);  bh = ones(1,2);
for c = 1:2
    ic = find(D.country == c & ~D.demandOnly);
    for a = lamG
        for b = thG
            for h = hG
                Pt = P;  Pt.agri.lambdaMult = a;  Pt.agri.theta = P.agri.theta*b;  Pt.beh.herd = P.beh.herd*h;
                err = 0;
                for y = 3:Y
                    St = struct('area', Ap(:,:,y-1), 'areaPrev', Ap(:,:,y-2), 'cropland', sum(Ap(:,:,y-1),2), 'prodW', D.prodW);
                    pr.pLag = Pp(:,:,y-1);  pr.pLR = mean(Pp(:,:,1:y-1), 3);
                    pr.yExp = D.yield0;  pr.sub = zeros(D.R,4);
                    A1 = ap_agri_plant(St, D, Pt, pr, true);
                    e = A1(ic,:) - Ap(ic,:,y);
                    err = err + sum(e(:).^2);
                end
                if err < best(c); best(c) = err; bl(c) = a; bt(c) = b; bh(c) = h; end
            end
        end
    end
end
P.agri.lambdaMult = mean(bl);
P.agri.theta = P.agri.theta*mean(bt);
P.beh.herd = P.beh.herd*mean(bh);
rep = struct('fitted', true, 'lambdaMult', bl, 'thetaMult', bt, 'herdMult', bh, 'sse', best);
fprintf('  Planting responses learned from panels: speed %.2f/%.2f, profit sensitivity %.2f/%.2f, conformity %.2f/%.2f\n', bl, bt, bh);
end
