function [shipCap, impCap, info] = ap_coord_backup(C, D, P, gEs, spareAll, Z, mode, guarMode, WM)
%AP_COORD_BACKUP Cross-regional coordination of processing takeover and import capacity
R = D.R;  H = gEs{1}.H;
shipCap = zeros(R,1);  impCap = zeros(R,1);
for r = 1:R; shipCap(r) = gEs{r}.shipCap; impCap(r) = gEs{r}.impCap; end
info = struct('LB', {cell(1,2)}, 'UB', {cell(1,2)}, 'iter', [0 0], 'gap', [0 0]);
if strcmp(mode, 'none'); return; end
for c = 1:2
    ic  = find(D.country == c);
    rec = ic(arrayfun(@(r) gEs{r}.Ks > 1e-9, ic));
    if isempty(rec); continue; end
    sup = setdiff(ic, rec);
    nJ = numel(sup);  nR = numel(rec);
    for r = rec'; shipCap(r) = 0; end
    Sj = P.grid.shipShare*max(spareAll(sup),0).*arrayfun(@(j) gEs{j}.rawF, sup)*1000/8760*H;
    a  = zeros(nJ, nR);
    for i = 1:nJ
        for k = 1:nR
            a(i,k) = ap_ship_avail(P, D.dist(sup(i), rec(k)), H);
        end
    end
    RC = P.grid.railKtYr(c)*1000/8760*H;
    y0 = zeros(nJ, nR);
    for i = 1:nJ
        s = sum(a(i,:));
        if s > 0; y0(i,:) = Sj(i)*a(i,:)/s; end
    end
    ship0 = sum(a.*y0, 1)';
    if sum(ship0) > RC; ship0 = ship0*RC/sum(ship0); end
    imp0 = impCap(rec);
    zr = D.zone(rec);  zq = unique(zr)';  nQ = numel(zq);
    res = zeros(nQ,1);
    for q = 1:nQ
        iq = find(Z.zones == zq(q));
        others = setdiff(find(D.zone == zq(q)), rec);
        res(q) = max(Z.pool(iq) - sum(impCap(others)), 0);
    end
    lineK = Z.line(rec);
    if strcmp(mode, 'equal')
        shipCap(rec) = ship0;
        continue;
    end
% ---------------- Cutting-plane coordination ----------------
    nY = nJ*nR;  N = nY + 2*nR;
    iY = (1:nY)';  iZ = nY + (1:nR)';  iT = nY + nR + (1:nR)';
    f = [1e-6*ones(nY,1); 1e-6*ones(nR,1); ones(nR,1)];
    lb = zeros(N,1);  ub = inf(N,1);  ub(iZ) = lineK;
    A0 = sparse(0, N);  b0 = zeros(0,1);
    if nJ > 0
        [jj, ~] = ndgrid(1:nJ, 1:nR);
        A0 = [sparse(jj(:), iY, 1, nJ, N); sparse(ones(nY,1), iY, a(:), 1, N)];
        b0 = [Sj(:); RC];
    end
    for q = 1:nQ
        kq = find(zr == zq(q));
        A0 = [A0; sparse(ones(numel(kq),1), iZ(kq), 1, 1, N)];   %#ok<AGROW>
        b0 = [b0; res(q)];   %#ok<AGROW>
    end
    cutA = sparse(0, N);  cutB = zeros(0,1);
    ship = ship0;  imp = min(imp0, lineK);
    bestUB = inf;  bestShip = ship;  bestImp = imp;
    LBh = [];  UBh = [];
    for it = 1:C.coord.maxIter
        Fk = zeros(nR,1);  sk = zeros(nR,1);  uk = zeros(nR,1);
        for k = 1:nR
            [Fk(k), sk(k), uk(k)] = ap_eval_F(C, P, gEs{rec(k)}, ship(k), imp(k), guarMode, WM);
        end
        sk = max(sk, 0);  uk = max(uk, 0);  Fk(isnan(Fk)) = 0;
        UB = sum(Fk);
        if UB < bestUB; bestUB = UB; bestShip = ship; bestImp = imp; end
        for k = 1:nR
            row = sparse(1, N);
            row(iT(k)) = -1;
            if nJ > 0
                colsY = sub2ind([nJ nR], (1:nJ)', k*ones(nJ,1));
                row(iY(colsY)) = -sk(k)*a(:,k)';
            end
            row(iZ(k)) = -uk(k);
            cutA = [cutA; row];   %#ok<AGROW>
            cutB = [cutB; -(Fk(k) + sk(k)*ship(k) + uk(k)*imp(k))];   %#ok<AGROW>
        end
        [x, fv, flag] = linprog(f, [A0; cutA], [b0; cutB], [], [], lb, ub, C.lpOpt);
        if flag ~= 1; break; end
        LB = fv - 1e-6*sum(x([iY; iZ]));
        LBh(end+1) = LB;  UBh(end+1) = bestUB;   %#ok<AGROW>
        if nJ > 0
            Y = reshape(x(iY), nJ, nR);
            ship = sum(a.*Y, 1)';
        end
        imp = x(iZ);
        if (bestUB - LB)/max(bestUB, 1) < C.coord.tol; break; end
    end
    shipCap(rec) = bestShip;  impCap(rec) = bestImp;
    info.LB{c} = LBh;  info.UB{c} = UBh;  info.iter(c) = numel(LBh);
    if ~isempty(LBh)
        g = (bestUB - LBh(end))/max(bestUB,1);
        if g < -1e-3
            if isempty(WM)
                warning('Coordination lower bound exceeds upper bound by %.3f%%, beyond tolerance', -100*g);
            else
                info.negGap(c) = -g;
            end
        end
        info.gap(c) = max(g, 0);
    end
end
end
