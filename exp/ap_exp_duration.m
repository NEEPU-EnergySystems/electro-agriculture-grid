function DU = ap_exp_duration(C, D, P, SC, X)
%AP_EXP_DURATION Event duration, stock and load-range test: when agricultural takeover applies
P  = ap_scen_params(P, SC);
yS = P.proc.yS;
dd = [7 14 21 28 42];
tl = P.techLevels;  kb = find(strcmp(tl.name, 'base'), 1);
V = struct('name', {}, 'use', {}, 'tk', {});
V(end+1) = struct('name', 'base',   'use', P.grid.stockUse, 'tk', kb);
for u = [0.25 0.75 1.0]; V(end+1) = struct('name', sprintf('use%.2f', u), 'use', u, 'tk', kb); end   %#ok<AGROW>
for k = setdiff(1:numel(tl.name), kb); V(end+1) = struct('name', ['tech_' tl.name{k}], 'use', P.grid.stockUse, 'tk', k); end   %#ok<AGROW>
dSub = dd;
s = numel(X.snap);
yr = X.snap(s).year;  t = find(C.years == yr);  S = X.snap(s).S;
A0 = ap_art_energy(P.art, yr);
qa = X.qa(:,t);  qs = X.qs(:,t);
spareAll = max(S.procActive*yS*P.proc.uMax - qa, 0);
irr0 = X.irrMWh(:,t)/P.grid.irrSeasonH;
top = [];
for c = 1:2
    ic = find(D.country == c);
    [ks, o] = sort(S.Ks(ic), 'descend');
    tc = ic(o(ks > 1e-6));  top = [top; tc(1:min(3, numel(tc)))];   %#ok<AGROW>
end
if isempty(top); DU = table(); fprintf('  No electro-agriculture capacity; duration test skipped\n'); return; end
Wn = size(D.prof.eventLoad, 3);
tasks = [kron(top, ones(Wn,1)), repmat((1:Wn)', numel(top), 1)];
ctx = struct('qa', qa, 'qs', qs, 'spareAll', spareAll, 'irrMW', irr0, 'drought', zeros(D.R,1));
f = @(i) ap_dur_task(C, D, P, S, A0, t, tasks(i,1), tasks(i,2), ctx, dd, dSub, V);
out = ap_par_map(C, f, size(tasks,1), 'duration test');
rows = vertcat(out{:});
DU = cell2table(rows, 'VariableNames', {'variant','region','country','window','days','F0','Fall','Fown','Fbare', ...
    'takeover','ownStock','dF','Tth','use','minLoad'});
DU.year = repmat(yr, height(DU), 1);
writetable(DU, fullfile(C.outDir, 'duration.csv'), 'Encoding', 'UTF-8');

fprintf('  Duration test (%s, %d, %d weather years):\n', SC.name, yr, Wn);
cn = {'China','United States'};
for v = 1:numel(V)
    for c = 1:2
        q = DU(strcmp(DU.variant, V(v).name) & DU.country == c, :);
        if isempty(q); continue; end
        msg = sprintf('    %-10s %s', V(v).name, cn{c});
        for d = unique(q.days)'
            z = q(q.days == d, :);
            sh = z.takeover./max(z.Fbare - z.F0, 1);
            msg = [msg, sprintf(' | %2d d takeover median %5.0f MW (%2.0f%%), >0 in %3.0f%%', d, median(z.takeover), ...
                   100*median(sh), 100*mean(z.takeover > 1))];   %#ok<AGROW>
        end
        Tm = ap_tcrit(q);
        fprintf('%s | model critical duration median %s d, theoretical %.1f d\n', msg, ap_fmt(median(Tm, 'omitnan')), median(q.Tth, 'omitnan'));
    end
end
q = DU(strcmp(DU.variant, 'base'), :);
for c = 1:2
    a = q(q.country == c & q.days == 14, :);  b = q(q.country == c & q.days == 28, :);
    if isempty(a) || isempty(b); continue; end
    [~, ia, ib] = intersect(strcat(a.region, '_', string(a.window)), strcat(b.region, '_', string(b.window)));
    dx = b.takeover(ib) - a.takeover(ia);
    fprintf('    %s takeover increase from 14 to 28 d: median %.0f MW, %d/%d pairs positive\n', cn{c}, median(dx), sum(dx > 1), numel(dx));
end
end

function rows = ap_dur_task(C, D, P, S, A0, t, r, w, ctx, dd, dSub, V)
%  F0 does not depend on the stock share or load range, Fbare not on the stock share; each is computed once
rows = {};
F0c = nan(2, numel(dd));  FBc = nan(numel(P.techLevels.name), 2, numel(dd));
for v = 1:numel(V)
    Pv = P;  Pv.grid.stockUse = V(v).use;
    Av = A0;  Av.minLoad = P.techLevels.minLoad(V(v).tk);  Av.tankH = P.techLevels.tankH(V(v).tk);
    Pv.art.minLoad = Av.minLoad;  Pv.art.tankH = Av.tankH;
    dl = dd;  if v > 1; dl = dSub; end
    gW = ap_grid_case(C, D, Pv, S, Av, r, t, w, 'event',  ctx);
    gS = ap_grid_case(C, D, Pv, S, Av, r, t, w, 'summer', ctx);
    rate = gW.Ks*1000/8760;  u = min(Av.uNormal, gW.qsRate*1000/8760/max(rate, 1e-9));
    Tth = NaN;  if u > Av.minLoad; Tth = Pv.grid.stockUse*Pv.art.storeDays/(1 - Av.minLoad/u); end
    for d = dl
        jd = find(dd == d, 1);
        Fv = nan(1,4);  gs = {gW, gS};
        for e = 1:2
            g = ap_stretch(gs{e}, 24*d);
            gO = g;  gO.spareP = 0;  gO.inv = 0;  gO.shipCap = 0;
            gB = gO;  gB.invOwn = 0;
            if isnan(F0c(e,jd)); gZ = g;  gZ.Ks = 0;  F0c(e,jd) = ap_F(C, Pv, gZ); end
            if isnan(FBc(V(v).tk,e,jd)); FBc(V(v).tk,e,jd) = ap_F(C, Pv, gB); end
            Fk = [F0c(e,jd), ap_F(C, Pv, g), ap_F(C, Pv, gO), FBc(V(v).tk,e,jd)];
            Fv = max(Fv, Fk);
        end
        rows(end+1,:) = {V(v).name, D.name{r}, D.country(r), w, d, Fv(1), Fv(2), Fv(3), Fv(4), ...
                         max(Fv(3) - Fv(2), 0), max(Fv(4) - Fv(3), 0), max(Fv(2) - Fv(1), 0), Tth, V(v).use, Av.minLoad};   %#ok<AGROW>
    end
end
end

function F = ap_F(C, P, g)
r = ap_grid_lp(C, P, g, 'minF');
F = r.F;  if ~isfinite(F); F = NaN; end
end

function g = ap_stretch(g, Hd)
%AP_STRETCH Set long event profiles to Hd hours (highest net-load window when shorter, cyclic extension when longer)
H = g.H;
if Hd == H; return; end
if Hd < H
    net = g.load - g.cfw*g.Kw - g.cfs*g.Ksol;
    cs = [0; cumsum(net)];  m = cs(Hd+1:end) - cs(1:end-Hd);
    [~, s0] = max(m);  idx = s0 - 1 + (1:Hd)';
else
    idx = mod((0:Hd-1)', H) + 1;
end
g.load = g.load(idx);  g.cfw = g.cfw(idx);  g.cfs = g.cfs(idx);
sc = Hd/H;
g.hydroE = g.hydroE*sc;  g.spareP = g.spareP*sc;  g.shipCap = g.shipCap*sc;
g.H = Hd;
end

function Tm = ap_tcrit(q)
%AP_TCRIT Model critical duration of each region–weather-year pair: first duration with takeover above 1 MW (days)
key = strcat(q.region, '_', string(q.window));  u = unique(key);  Tm = nan(numel(u), 1);
for i = 1:numel(u)
    z = q(key == u(i), :);  z = sortrows(z, 'days');
    j = find(z.takeover > 1, 1);
    if ~isempty(j); Tm(i) = z.days(j); end
end
end

function s = ap_fmt(x)
if isnan(x); s = '>longest'; else; s = sprintf('%.0f', x); end
end
