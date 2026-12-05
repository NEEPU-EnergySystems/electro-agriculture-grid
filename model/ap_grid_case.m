function g = ap_grid_case(C, D, P, S, A, r, t, w, kind, ctx)
%AP_GRID_CASE Build the inputs of the regional grid linear programme
c    = D.country(r);
peak = D.grid.peak(r)*(1 + P.grid.loadGrowth(c))^(t-1);
dr = 0;  if isfield(ctx, 'drought'); dr = ctx.drought(r); end
pf = D.prof;
switch kind
    case 'event'
        H = C.eventH;  L = pf.eventLoad;  Wd = pf.eventWind;  So = pf.eventSolar;
        cfScale = P.grid.eventCFscale;  hyCF = pf.hydroWin;  heat = 0;
        rawF = max(0, 1 - P.winter.droughtSpare*dr);
        invF = 1;
    case 'summer'
        H = C.eventH;  L = pf.summerLoad;  Wd = pf.summerWind;  So = pf.summerSolar;
        cfScale = P.summer.cfScale;  hyCF = pf.hydroSum;  heat = P.clim.heatLoad*(t-1);
        rawF = P.summer.stockFactor*max(0, 1 - P.summer.droughtSpare*dr);
        invF = P.summer.stockFactor;
    otherwise
        H = C.typH;    L = pf.typLoad;    Wd = pf.typWind;    So = pf.typSolar;
        cfScale = 1;  hyCF = pf.hydroSum;  heat = 0;  rawF = 1;  invF = 1;
end
wi = min(w, size(L,3));
g.H = H;  g.country = c;  g.A = A;  g.kind = kind;  g.peak = peak;
g.load = peak*min(1.1, reshape(L(r,:,wi), [], 1) + heat);
if isfield(ctx, 'irrMW')
    if strcmp(kind, 'summer')
        g.load = g.load + P.summer.irrPeak*ctx.irrMW(r);
    elseif strcmp(kind, 'typ')
        g.load = g.load + ctx.irrMW(r);
    end
end
g.cfw  = min(1, cfScale*reshape(Wd(r,:,wi), [], 1));
g.cfs  = min(1, cfScale*reshape(So(r,:,wi), [], 1));
g.Kw   = S.Kw(r);   g.Ksol = S.Ksol(r);
ns = 0.08;  if isfield(D, 'nodeShare'); ns = D.nodeShare(r); end
g.nodeShare = ns;
g.storMW = S.storMW(r);  g.storMWh = S.storMWh(r);
hy = hyCF(r, min(wi, size(hyCF,2)));
if ~strcmp(kind, 'event'); hy = hy*max(0.2, 1 - P.clim.hydroDecl*(t-1)); end
g.hydroMW = D.grid.hydro(r);
g.hydroE  = hy*D.grid.hydro(r)*H;
if isfield(ctx, 'imp') && ~isempty(ctx.imp)
    g.impCap = ctx.imp(r);
else
    g.impCap = D.grid.impShare(r)*peak*P.trans.lineAv;
end
g.lineCap = D.grid.impShare(r)*peak*P.trans.lineAv;
av = 1;  if isfield(S, 'artAvail'); av = S.artAvail(r); end
g.Ks   = S.Ks(r)*av;
g.qsRate = ctx.qs(r);
g.Ffix = S.firm(r);
sc = 1;
if isfield(ctx, 'spareScale'); sc = ctx.spareScale; end
spare = sc*max(ctx.spareAll, 0);
g.spareKt = spare(r)*rawF;
g.spareP = g.spareKt*1000/8760*H;
su = 1;  if isfield(P.grid, 'stockUse'); su = P.grid.stockUse; end
g.inv = su*invF*P.proc.invDays*ctx.qa(r)/365*1000;
g.invOwn = su*P.art.storeDays*ctx.qs(r)/365*1000;
g.rawF = rawF;
others = find(D.country == c & (1:D.R)' ~= r);
ship = 0;
for j = others'
    ship = ship + spare(j)*rawF*1000/8760*H*ap_ship_avail(P, D.dist(r,j), H);
end
g.shipCap = P.grid.shipShare*ship;
g.shipRaw = g.shipCap;
end
