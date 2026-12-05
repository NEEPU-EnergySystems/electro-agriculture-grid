function T4 = ap_exp_fourstates(C, D, P, SC, RES)
%AP_EXP_FOURSTATES Four supply–demand states: agriculture normal or short x power normal or tight
P  = ap_scen_params(P, SC);
yS = P.proc.yS;
stName = {'Both ample','Ample food, tight power','Crop shortfall, ample power','Both tight'};
agriShort = [0 0 1 1];  gridTight = [0 1 0 1];
rows = {};
for s = 1:numel(RES.snap)
    yr = RES.snap(s).year;  t = find(C.years == yr);  S = RES.snap(s).S;
    A  = ap_art_energy(P.art, yr);  w = SC.weatherSeq(t);
    qa = RES.qa(:,t);  qs = RES.qs(:,t);
    spareAll = max(S.procActive*yS*P.proc.uMax - qa, 0);
    irr0 = RES.irrMWh(:,t)/P.grid.irrSeasonH;
    for c = 1:2
        ic = find(D.country == c);
        [ks, o] = sort(S.Ks(ic), 'descend');
        top = ic(o(ks > 1e-6));
        top = top(1:min(3, numel(top)));
        for r = top'
            for k = 1:4
                ctx = struct('qa', qa, 'qs', qs, 'spareAll', spareAll, 'irrMW', irr0, 'drought', zeros(D.R,1));
                if agriShort(k)
                    ctx.spareScale = 0.3;
                    ctx.drought = 0.25*ones(D.R,1);
                    ctx.irrMW = irr0*(1 + P.agri.irrSurge*0.25);
                end
                gT = ap_grid_case(C, D, P, S, A, r, t, w, 'typ', ctx);
                if gridTight(k)
                    gE = ap_grid_case(C, D, P, S, A, r, t, w, 'event', ctx);
                    gS = ap_grid_case(C, D, P, S, A, r, t, w, 'summer', ctx);
                    if agriShort(k); gE.inv = 0.5*gE.inv; gS.inv = 0.5*gS.inv; end
                    G = ap_guarantee(C, P, gE, gT, gS);
                else
                    gE = ap_grid_case(C, D, P, S, A, r, t, w, 'typ', ctx);
                    if agriShort(k); gE.inv = 0.5*gE.inv; end
                    G = ap_guarantee(C, P, gE, gT);
                end
                short = agriShort(k)*0.25*qa(r)*1000*0.25;
                if short < 1000; cov = NaN; else; cov = min(G.Cem/short, 1); end
                rows(end+1,:) = {yr, D.name{r}, stName{k}, G.F, G.F0, G.Fnb, G.dF, G.Cme, ...
                                 G.Cem, short, cov, G.F/max(gE.peak,1)};   %#ok<AGROW>
            end
        end
    end
end
T4 = cell2table(rows, 'VariableNames', {'year','region','state','F','F0','Fnb','dF','Cme', ...
                                        'Cem','shortfall','coverRatio','Fshare'});
writetable(T4, fullfile(C.outDir, 'four_states.csv'), 'Encoding', 'UTF-8');
fprintf('  Four states (%s):\n', SC.name);
yrs = unique(T4.year);
for i = 1:numel(yrs)
    sub = T4(T4.year == yrs(i), :);
    regs = unique(sub.region, 'stable');
    for j = 1:numel(regs)
        q = sub(strcmp(sub.region, regs{j}), :);
        f2 = q.F(strcmp(q.state, stName{2}));  f4 = q.F(strcmp(q.state, stName{4}));
        cv = q.coverRatio(strcmp(q.state, stName{3}));
        fprintf('    %d %-8s takeover %6.0f MW | extra firm capacity when both tight %6.0f MW | shortfall cover %.2f\n', ...
            yrs(i), regs{j}, q.Cme(strcmp(q.state, stName{2})), f4 - f2, cv);
    end
end
end
