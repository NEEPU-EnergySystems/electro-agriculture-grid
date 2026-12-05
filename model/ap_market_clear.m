function M = ap_market_clear(C, P, D, idx, in)
%AP_MARKET_CLEAR Starch market clearing of one country (demand by use, shipments, electro-agriculture responsibility)
idx = idx(:);  n = numel(idx);  U = P.mkt.U;  K = 2;
cc  = D.country(idx(1));
seg = P.mkt.share(cc,:);
t1W = 1;  if isfield(P.mkt, 'tier1WTP'); t1W = P.mkt.tier1WTP; end
tierFrac = [1, P.mkt.tier2Frac];  tierW = [t1W, P.mkt.tier2WTP];
if ~isfield(in, 'qaLoc'); in.qaLoc = in.qaMax; end
if ~isfield(in, 'caRem'); in.caRem = zeros(size(in.ca)); end
nx = n*n;  ny = n*U*K;
iqa = (1:n)';            iqs = n + (1:n)';
ixa = 2*n + (1:nx)';     ixs = 2*n + nx + (1:nx)';
iya = 2*n + 2*nx + (1:ny)';  iys = iya(end) + (1:ny)';
isl = iys(end) + 1;      iqr = isl + (1:n)';        N = iqr(end);

f  = zeros(N,1);  lb = zeros(N,1);  ub = inf(N,1);
f(iqa) = in.ca(:);  f(iqs) = in.cs(:);  f(iqr) = in.ca(:) + in.caRem(:);
shipC = P.mkt.shipFix(cc) + P.mkt.shipVar(cc)*D.dist(idx, idx);
f(ixa) = shipC(:);  f(ixs) = shipC(:);
Dt = zeros(n,U,K);  W = zeros(n,U,K);
dem = in.dem(:);
for k = 1:K
    for u = 1:U
        Dt(:,u,k) = dem*seg(u)*tierFrac(k);
        W(:,u,k)  = in.wtp(u)*tierW(k);
    end
end
f(iya) = -W(:);  f(iys) = -W(:);
f(isl) = P.mkt.mandPenalty;
qLoc = min(in.qaLoc(:), in.qaMax(:));
ub(iqa) = qLoc;  ub(iqr) = max(in.qaMax(:) - qLoc, 0);  ub(iqs) = in.qsMax(:);
selfLin = sub2ind([n n], (1:n)', (1:n)');
ub(ixa(selfLin)) = 0;  ub(ixs(selfLin)) = 0;
openMask = repmat(reshape(logical(in.open),1,U), [n 1 K]);
ubys = inf(n,U,K);  ubys(~openMask) = 0;
ub(iys) = ubys(:);

[rr,uu,kk] = ndgrid(1:n, 1:U, 1:K);
lin = sub2ind([n U K], rr(:), uu(:), kk(:));
[fr,to] = ndgrid(1:n, 1:n);
linx = sub2ind([n n], fr(:), to(:));
rows = [rr(:); n + rr(:); (1:n)'; (1:n)'; n + (1:n)'; to(:); fr(:); n + to(:); n + fr(:)];
cols = [iya(lin); iys(lin); iqa; iqr; iqs; ixa(linx); ixa(linx); ixs(linx); ixs(linx)];
vals = [ones(ny,1); ones(ny,1); -ones(n,1); -ones(n,1); -ones(n,1); -ones(nx,1); ones(nx,1); -ones(nx,1); ones(nx,1)];
Aeq = sparse(rows, cols, vals, 2*n, N);
beq = zeros(2*n,1);

Ai = sparse([(1:ny)'; (1:ny)'], [iya; iys], 1, ny, N);
Ai = [Ai; sparse(ones(n+1,1), [iqs; isl], -1, 1, N)];
bi = [Dt(:); -in.mandate];

[x, ~, flag, ~, lam] = linprog(f, Ai, bi, Aeq, beq, lb, ub, C.lpOpt);
if flag ~= 1
    warning('Market clearing did not converge (flag=%d); proportional allocation used.', flag);
    M.qa = min(in.qaMax(:), dem);  M.qaRem = max(M.qa - min(in.qaLoc(:), in.qaMax(:)), 0);  M.qs = min(in.qsMax(:), max(dem - M.qa, 0));
    M.price = in.wtp(1)*ones(n,1);  M.priceArt = M.price;  M.mandDual = 0;
    M.unserved = max(sum(dem) - sum(M.qa) - sum(M.qs), 0);  M.flag = flag;
    return;
end
M.qa = x(iqa) + x(iqr);  M.qaRem = x(iqr);  M.qs = x(iqs);
pA = lam.eqlin(1:n);  pS = lam.eqlin(n+1:2*n);
if median(pA) < 0; pA = -pA; pS = -pS; end
M.price    = pA;
M.priceArt = pS;
M.mandDual = lam.ineqlin(end);
yA = reshape(x(iya), n, U, K);  yS = reshape(x(iys), n, U, K);
M.servedArtShare = sum(yS(:))/max(sum(yA(:)) + sum(yS(:)), 1e-9);
M.unserved = max(sum(Dt(:,:,1),'all') - sum(yA(:,:,1),'all') - sum(yS(:,:,1),'all'), 0);
M.slack = x(isl);
M.flag = flag;
end
