function phi = ap_rl_features(S, D, t, T)
%AP_RL_FEATURES Country-level state features (value-function input)
cn = D.country;  f = zeros(1,12);  k = 0;
for c = 1:2
    ic = cn == c;
    pk = max(sum(S.lastPeak(ic)), 1);
    pp = max(sum(S.procPeak(ic)), 1);
    v = [sum(S.Ks(ic))/max(sum(D.starchDem0(ic)), 1), sum(S.procActive(ic))/pp, ...
         sum(S.procIdle(ic))/pp, sum(S.lastDF(ic))/pk, sum(S.lastCme(ic))/pk, ...
         max(S.lastDF(ic)./max(S.lastPeak(ic), 1))];
    f(k+1:k+6) = v;  k = k + 6;
end
tau = (min(t,T) - 1)/T;
phi = [1, f, tau, log10(S.cum + 1)/5, f.^2, f*tau, tau^2];
end
