function SM = ap_wm_sample(C, D, P, N)
%AP_WM_SAMPLE Training samples from the exact LP (Latin hypercube over regional states, event types and technology)
cacheF = fullfile(C.outDir, sprintf('wm_samples_%d_R%d.mat', N, D.R));
if exist(cacheF, 'file')
    L = load(cacheF);  SM = L.SM;
    fprintf('  Loaded cached samples %s\n', cacheF);
    return;
end
rng(C.seed + 101);
R = D.R;  T = C.T;
U = ap_lhs(N, 15);
X = [];  Y = zeros(N,4);  Dd = zeros(N,3);  raw = zeros(N,9);
S0 = ap_init_state(C, D, P);
tS = tic;
for i = 1:N
    r = randi(R);  w = randi(D.Wy);  t = randi(T);
    Pm = P;
    Pm.art.Y       = 0.70 + 0.25*U(i,1);
    Pm.art.minLoad = 0.20 + 0.50*U(i,2);
    Pm.art.tankH   = 24 + 144*U(i,3);
    Pm.grid.eventCFscale = 0.6 + 0.6*U(i,4);
    Pm.summer.cfScale    = 0.6 + 0.6*U(i,4);
    A = ap_art_energy(Pm.art, C.years(t));
    S = S0;
    S.Kw(r)   = D.grid.wind(r)*(1 + 2*U(i,5));
    S.Ksol(r) = D.grid.solar(r)*(1 + 2*U(i,5));
    S.storMW(r) = D.grid.storMW(r)*(1 + 3*U(i,6));  S.storMWh(r) = 4*S.storMW(r);
    S.firm(r) = D.grid.firm(r)*(0.6 + 0.8*U(i,7));
    pk = D.grid.peak(r)*(1 + P.grid.loadGrowth(D.country(r)))^(t-1);
    if rand < 0.2
        Ks = 0;
    else
        Ks = 0.6*U(i,8)*pk*8760/(1000*A.eUnit);
    end
    S.Ks(r) = Ks;
    qs = zeros(R,1);
    if Ks > 0
        if rand < 0.15
            qs(r) = Ks*A.minLoad*rand;
        else
            qs(r) = Ks*A.uNormal;
        end
    end
    spareKt = 0.30*U(i,9)*pk*8760/(1000*A.eUnit);
    dr = 0.35*U(i,13)*(rand < 0.5);
    ctx = struct('qa', zeros(R,1), 'qs', qs, 'spareAll', zeros(R,1), ...
                 'irrMW', 0.05*U(i,10)*pk*ones(R,1), 'drought', dr*ones(R,1));
    ctx.spareAll(r) = spareKt;
    if U(i,14) < 0.5; kind = 'event'; else; kind = 'summer'; end
    gE = ap_grid_case(C, D, Pm, S, A, r, t, w, kind,  ctx);
    gT = ap_grid_case(C, D, Pm, S, A, r, t, w, 'typ', ctx);
    gE.inv = 0.05*U(i,11)*pk/(A.eUnit)*gE.H;
    gE.shipCap = 0.30*U(i,12)*pk/(A.eUnit)*gE.H;
    gE.impCap  = 0.25*U(i,15)*pk;
    G = ap_guarantee(C, Pm, gE, gT);
    if isnan(G.F); continue; end
    x = ap_wm_features(gE, gT);
    if isempty(X); X = zeros(N, numel(x)); end
    X(i,:) = x;
    Y(i,:) = [G.F0/pk, G.dF/pk, G.Cme/pk, G.Cem/max(Ks*1000/4, 1e-9)*(Ks > 0)];
    Dd(i,:) = [-G.sigma*8760/(1000*A.eUnit), -G.sigShip*8760/(1000*A.eUnit), -G.sigImp];
    raw(i,:) = [G.F, G.F0, G.Fnb, G.Cme, G.Cem, G.sigma, G.sigShip, pk, G.sigImp];
    if mod(i, 100) == 0
        fprintf('  Sample %d/%d, %.1f min elapsed\n', i, N, toc(tS)/60);
    end
end
ok = any(X ~= 0, 2);
SM.X = X(ok,:);  SM.Y = Y(ok,:);  SM.D = Dd(ok,:);  SM.raw = raw(ok,:);
SM.featIdx.spare = 3;  SM.featIdx.ship = 5;  SM.featIdx.imp = 10;
save(cacheF, 'SM');
fprintf('  %d valid samples cached\n', size(SM.X,1));
end

function U = ap_lhs(n, d)
%AP_LHS Latin hypercube sampling
U = zeros(n,d);
for j = 1:d
    U(:,j) = (randperm(n)' - rand(n,1))/n;
end
end
