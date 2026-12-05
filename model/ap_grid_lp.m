function out = ap_grid_lp(C, P, g, mode)
%AP_GRID_LP Hourly linear programme of a regional grid
H  = g.H;  A = g.A;  G = P.grid;
isMin = strcmp(mode, 'minF');
kM = A.Y/A.mMeOH;
starchRate = g.Ks*1000/8760;
mBmax = starchRate*A.bioOver/kM;
mBmin = A.minLoad*starchRate/kM;
PeMax = starchRate/kM*A.eChain/A.uEly;
tankC = A.tankH*starchRate/kM;
kB    = A.eBS*kM;
cF    = G.cF(g.country);

o.F   = 1;
o.gF  = o.F       + (1:H)';
o.gR  = o.gF(end) + (1:H)';
o.ch  = o.gR(end) + (1:H)';
o.dis = o.ch(end) + (1:H)';
o.soc = o.dis(end)+ (1:H)';
o.imp = o.soc(end)+ (1:H)';
o.pe  = o.imp(end)+ (1:H)';
o.mB  = o.pe(end) + (1:H)';
o.sM  = o.mB(end) + (1:H)';
o.uns = o.sM(end) + (1:H)';
o.gH  = o.uns(end)+ (1:H)';
o.Bp  = o.gH(end) + 1;  o.Bi = o.Bp + 1;  o.Bs = o.Bi + 1;  o.Bo = o.Bs + 1;
N = o.Bo;

lb = zeros(N,1);  ub = inf(N,1);
ub(o.gR)  = g.cfw(:)*g.Kw + g.cfs(:)*g.Ksol;
ub(o.ch)  = g.storMW;  ub(o.dis) = g.storMW;  ub(o.soc) = g.storMWh;
ub(o.imp) = g.impCap;
hMW = 0;  hE = 0;
if isfield(g, 'hydroMW'); hMW = g.hydroMW; hE = g.hydroE; end
ub(o.gH)  = hMW;
if isfield(g, 'qsRate') && ~isempty(g.qsRate)
    delivRate = min(A.uNormal*starchRate, g.qsRate*1000/8760);
else
    delivRate = A.uNormal*starchRate;
end
if starchRate > 0 && delivRate < A.minLoad*starchRate
    mBmin = 0;
end
ub(o.pe)  = PeMax;  ub(o.mB) = mBmax;  lb(o.mB) = min(mBmin, mBmax);
ub(o.sM)  = tankC;
ub(o.Bp)  = g.spareP;  ub(o.Bi) = g.inv;  ub(o.Bs) = g.shipCap;
invOwn = 0;  if isfield(g, 'invOwn'); invOwn = g.invOwn; end
ub(o.Bo)  = invOwn;
soc0 = 0.5*g.storMWh;  sM0 = 0.5*tankC;
if isMin
    ub(o.uns) = 0;
    sMend = 0.3*tankC;
else
    lb(o.F) = g.Ffix;  ub(o.F) = g.Ffix;
    ub([o.Bp o.Bi o.Bs o.Bo]) = 0;
    sMend = sM0;
end

h = (1:H)';
rS = [h; h(2:end); h; h];
cS = [o.soc; o.soc(1:end-1); o.ch; o.dis];
vS = [ones(H,1); -ones(H-1,1); -G.etaC*ones(H,1); ones(H,1)/G.etaD];
rT = H + [h; h(2:end); h; h];
cT = [o.sM; o.sM(1:end-1); o.pe; o.mB];
vT = [ones(H,1); -ones(H-1,1); -ones(H,1)/A.eChain; ones(H,1)];
Aeq = sparse([rS; rT], [cS; cT], [vS; vT], 2*H, N);
beq = zeros(2*H,1);  beq(1) = soc0;  beq(H+1) = sM0;

rB = repmat(h, 9, 1);
cB = [o.gF; o.gR; o.gH; o.dis; o.ch; o.imp; o.uns; o.pe; o.mB];
vB = [-ones(H,1); -ones(H,1); -ones(H,1); -ones(H,1); ones(H,1); -ones(H,1); -ones(H,1); ones(H,1); kB*ones(H,1)];
rF = H + [h; h];
cF_ = [o.gF; o.F*ones(H,1)];
vF = [ones(H,1); -G.avF*ones(H,1)];
rE = 2*H + [1; 2; 3*ones(H,1)];
cE = [o.soc(end); o.sM(end); o.gH];
vE = [-1; -1; ones(H,1)];
rows = [rB; rF; rE];  cols = [cB; cF_; cE];  vals = [vB; vF; vE];
b = [-g.load(:); zeros(H,1); -G.socEndFrac*g.storMWh; -sMend; hE];
nI = 2*H + 3;
if isMin && g.Ks > 0
    rows = [rows; (nI+1)*ones(H+4,1)];
    cols = [cols; o.mB; o.Bp; o.Bi; o.Bs; o.Bo];
    vals = [vals; -kM*ones(H,1); -1; -1; -1; -1];
    b    = [b; -delivRate*H];
    nI   = nI + 1;
end
Ain = sparse(rows, cols, vals, nI, N);

f = zeros(N,1);
if isMin
    f(o.F) = cF;  f(o.imp) = G.cImp;  f(o.gF) = G.cGen;  f(o.gH) = 0.5*G.cGen;
    f(o.Bp) = G.cBp;  f(o.Bi) = G.cBi;  f(o.Bs) = G.cBs;  f(o.Bo) = 0.5*G.cBi;
else
    f(o.mB) = -kM*1000;  f(o.uns) = 1e7;  f(o.imp) = G.cImp;  f(o.gF) = G.cGen;  f(o.gH) = 0.5*G.cGen;
end

[x, ~, flag, ~, lam] = linprog(f, Ain, b, Aeq, beq, lb, ub, C.lpOpt);
out.flag = flag;
if flag ~= 1 || isempty(x)
    out.F = NaN;  out.qS = NaN;  out.sigma = NaN;  out.sigShip = NaN;  out.sigInv = NaN;  out.sigImp = NaN;
    out.Bp = NaN; out.Bi = NaN;  out.Bs = NaN;  out.Bo = NaN;  out.uns = NaN;
    out.artDraw = zeros(H,1);
    return;
end
out.F   = x(o.F);
out.qS  = kM*sum(x(o.mB));
out.uns = sum(x(o.uns));
out.peMean = mean(x(o.pe));
out.hydro  = sum(x(o.gH));
out.artDraw = x(o.pe) + kB*x(o.mB);
if isMin
    lB = lam.upper([o.Bp o.Bi o.Bs]);  lI = lam.upper(o.imp);
    out.sigma   = (lB(1) + G.cBp*(lB(1) > 1e-9))/cF;
    out.sigInv  = (lB(2) + G.cBi*(lB(2) > 1e-9))/cF;
    out.sigShip = (lB(3) + G.cBs*(lB(3) > 1e-9))/cF;
    out.sigImp  = (sum(lI) + G.cImp*sum(lI > 1e-9))/cF;
    out.Bp = x(o.Bp);  out.Bi = x(o.Bi);  out.Bs = x(o.Bs);  out.Bo = x(o.Bo);
else
    out.sigma = 0;  out.sigInv = 0;  out.sigShip = 0;  out.sigImp = 0;
    out.Bp = 0;  out.Bi = 0;  out.Bs = 0;  out.Bo = 0;
end
end
