function G = ap_guarantee(C, P, gW, gT, gS)
%AP_GUARANTEE Two-way security indicators of a region (exact LP); the stricter of winter and summer events
if nargin < 5; gS = []; end
E = ap_event_guar(C, P, gW);
G = E;  G.Fw = E.F;  G.Fs = NaN;  G.bind = 1;  G.FnbW = E.Fnb;  G.FnbS = NaN;
if ~isempty(gS)
    E2 = ap_event_guar(C, P, gS);
    G.Fs = E2.F;  G.FnbS = E2.Fnb;
    nS = [E2.nodePk0, E2.nodePk, E2.nodePkNb, E2.artPk];
    if ~isnan(E2.F) && (isnan(E.F) || E2.F > E.F)
        G = E2;  G.Fw = E.F;  G.Fs = E2.F;  G.bind = 2;  G.FnbW = E.Fnb;  G.FnbS = E2.Fnb;
    end
    G.F0  = max(E.F0, E2.F0);
    G.Fnb = max(E.Fnb, E2.Fnb);
    G.dF  = max(G.F - G.F0, 0);
    G.dFnb = max(G.Fnb - G.F0, 0);
    G.Cme = max(G.Fnb - G.F, 0);
    G.nodePk0S = nS(1);  G.nodePkS = nS(2);  G.nodePkNbS = nS(3);  G.artPkS = nS(4);
end
G.Cem = 0;
nodeTyp0 = 0;  nodeTyp = 0;  artPk = 0;
if ~isempty(gT)
    nsT = ap_ns(gT);  nodeTyp0 = max(nsT*gT.load);  nodeTyp = nodeTyp0;
end
if ~isempty(gT) && gW.Ks > 1e-9
    rT = ap_grid_lp(C, P, gT, 'maxArt');
    normal = min(P.art.uNormal*gT.Ks, gT.qsRate)*1000/8760*gT.H;
    if rT.flag == 1
        G.Cem = max(rT.qS - normal, 0)*C.quarterWeeks*gT.H/168;
        npT = ap_np(P, gT);
        nodeTyp = max(nsT*gT.load + rT.artDraw/npT);  artPk = max(rT.artDraw)/npT;
    end
end
pk0 = max([E.nodePk0, ap_gfd(G, 'nodePk0S'), nodeTyp0]);
G.nodePk0    = pk0;
G.nodePkEv   = max(E.nodePk, ap_gfd(G, 'nodePkS'));
G.nodePkEvNb = max(E.nodePkNb, ap_gfd(G, 'nodePkNbS'));
G.nodePkTyp  = nodeTyp;
tie = P.node.tieMult*pk0;
npA = ap_np(P, gW);
G.nodeReinf   = npA*max(0, max(G.nodePkEv, G.nodePkTyp) - tie);
G.nodeReinfNb = npA*max(0, max(G.nodePkEvNb, G.nodePkTyp) - tie);
G.nodeArt     = max(artPk, max(E.artPk, ap_gfd(G, 'artPkS')))/max(pk0, 1);
end

function n = ap_np(P, g)
n = 1;
if isfield(g, 'Ks') && g.Ks > 0; n = max(1, ceil(g.Ks/P.node.parkMaxKt)); end
end

function v = ap_ns(g)
v = 0.08;  if isfield(g, 'nodeShare'); v = g.nodeShare; end
end

function v = ap_gfd(G, f)
v = 0;  if isfield(G, f) && isfinite(G.(f)); v = G.(f); end
end

function G = ap_event_guar(C, P, gE)
r1 = ap_grid_lp(C, P, gE, 'minF');
G.F = r1.F;  G.flag = r1.flag;
kt2t = 1000*gE.H/8760;
G.sigma    = r1.sigma*kt2t;
G.sigShip  = r1.sigShip*kt2t;
G.sigShipT = r1.sigShip;
G.sigImp   = r1.sigImp;   % MW/MW
G.sigInv   = r1.sigInv;
G.Bp = r1.Bp;  G.Bi = r1.Bi;  G.Bs = r1.Bs;  G.Bo = r1.Bo;
nL = ap_ns(gE)*gE.load;
np = ap_np(P, gE);
G.nodePk0 = max(nL);  G.nodePk = max(nL + r1.artDraw/np);  G.nodePkNb = G.nodePk;  G.artPk = max(r1.artDraw)/np;
if gE.Ks <= 1e-9
    G.F0 = G.F;  G.Fnb = G.F;  G.Cme = 0;  G.dF = 0;  G.dFnb = 0;
    return;
end
g2 = gE;  g2.spareP = 0;  g2.inv = 0;  g2.shipCap = 0;
r2 = ap_grid_lp(C, P, g2, 'minF');
G.nodePkNb = max(nL + r2.artDraw/np);  G.artPk = max(G.artPk, max(r2.artDraw)/np);
g0 = gE;  g0.Ks = 0;
r0 = ap_grid_lp(C, P, g0, 'minF');
G.F0  = r0.F;  G.Fnb = r2.F;
G.dF  = max(G.F - G.F0, 0);
G.dFnb = max(G.Fnb - G.F0, 0);
G.Cme = max(G.Fnb - G.F, 0);
end
