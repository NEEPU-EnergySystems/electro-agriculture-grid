function [WM, rep] = ap_wm_train(C, SM, mode, seed)
%AP_WM_TRAIN Train the regional world model
if nargin < 4; seed = 0; end
rng(C.seed + 202 + 1000*seed);
X = SM.X;  Yt = SM.Y;  Dt = SM.D;
n = size(X,1);  nx = size(X,2);  ny = size(Yt,2);
perm = randperm(n);  nVal = round(C.wm.valFrac*n);
iv = perm(1:nVal);  it = perm(nVal+1:end);
mx = mean(X(it,:),1);  sx = max(std(X(it,:),0,1), 1e-6);
my = mean(Yt(it,:),1); sy = max(std(Yt(it,:),0,1), 1e-6);
Xs = ((X - mx)./sx)';  Ys = ((Yt - my)./sy)';
WM.type = mode;  WM.mx = mx;  WM.sx = sx;  WM.my = my;  WM.sy = sy;
WM.featIdx = SM.featIdx;  WM.delta = C.wm.delta;
tTr = tic;
if strcmp(mode, 'linear')
    Z = [ones(numel(it),1), Xs(:,it)'];
    WM.Wlin = (Z'*Z + C.wm.ridge*numel(it)*eye(nx+1))\(Z'*Ys(:,it)');
else
    net = ap_mlp('init', [nx, C.wm.hidden, ny], C.seed + 303 + 1000*seed);
    st = [];
    kd = [SM.featIdx.spare, SM.featIdx.ship, SM.featIdx.imp];
    dScale = max(std(Dt(it,:),0,1), 1e-3).^2;
    useDual = strcmp(mode, 'dual');
    nTr = numel(it);  nb = C.wm.batch;
    for ep = 1:C.wm.epochs
        sh = it(randperm(nTr));
        for b0 = 1:nb:nTr
            ib = sh(b0:min(b0+nb-1, nTr));  m = numel(ib);
            Xb = Xs(:,ib);  Yb = Ys(:,ib);
            [Yh, ca] = ap_mlp('forward', net, Xb);
            dYh = 2*(Yh - Yb)/(m*ny);
            g = [];
            if useDual
                for q = 1:numel(kd)
                    k = kd(q);
                    Xp = Xb;  Xp(k,:) = Xp(k,:) + C.wm.delta;
                    [Yp, cp] = ap_mlp('forward', net, Xp);
                    dhat = (sy(1)*(Yp(1,:) - Yh(1,:)) + sy(2)*(Yp(2,:) - Yh(2,:)))/(C.wm.delta*sx(k));
                    err  = dhat - Dt(ib, q)';
                    coef = C.wm.lambdaDual*2*err/(m*dScale(q))/(C.wm.delta*sx(k));
                    dYp = zeros(ny, m);  dYp(1,:) = coef*sy(1);  dYp(2,:) = coef*sy(2);
                    dYh(1,:) = dYh(1,:) - coef*sy(1);
                    dYh(2,:) = dYh(2,:) - coef*sy(2);
                    gp = ap_mlp('backward', net, cp, dYp);
                    g = ap_gadd(g, gp);
                end
            end
            gh = ap_mlp('backward', net, ca, dYh);
            g = ap_gadd(g, gh);
            [net, st] = ap_mlp('adam', net, g, st, C.wm.lr);
        end
        if mod(ep, 50) == 0 || ep == C.wm.epochs
            WM.net = net;
            v = ap_wm_eval(WM, SM, iv);
            fprintf('    [%s] epoch %d validation F error %.2f%% of peak, takeover slope error %.3f MW per kt/yr\n', ...
                mode, ep, 100*v.maeF, v.maeSigma);
        end
    end
    WM.net = net;
end
WM.trainTime = toc(tTr);
rep = ap_wm_eval(WM, SM, iv);
rep.trainTime = WM.trainTime;  rep.mode = mode;  rep.seed = seed;
WM.val = rep;
end

function g = ap_gadd(g, h)
if isempty(g); g = h; return; end
for l = 1:numel(g.W)
    g.W{l} = g.W{l} + h.W{l};  g.b{l} = g.b{l} + h.b{l};
end
end
