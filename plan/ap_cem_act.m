function act = ap_cem_act(C, D, P, SC, S, t, policy, planOpt, useV, noise)
%AP_CEM_ACT Cross-entropy planning: current-year cost of candidate actions and optional TD value
el1 = ap_eligible(D, SC, 1);  el2 = ap_eligible(D, SC, 2);
n1 = numel(el1);  n2 = numel(el2);
dim = n1 + 1 + n2 + 1;
mu = zeros(dim,1);  mu(n1+1) = -2;  mu(end) = -2;
if isfield(policy, 'warm') && numel(policy.warm) == dim; mu = policy.warm(:); end
sd = C.rl.sigma0*ones(dim,1);
C.verbose = false;
T = C.T;
Hp = 1;  if isfield(C.rl, 'horizon'); Hp = max(1, C.rl.horizon); end
for it = 1:C.rl.iters
    X = repmat(mu', C.rl.pop, 1) + repmat(sd', C.rl.pop, 1).*randn(C.rl.pop, dim);
    X(1,:) = mu';
    cost = zeros(C.rl.pop,1);
    for i = 1:C.rl.pop
        a = ap_decode_act(X(i,:), D, el1, el2, C.rl.supportMax);
        [Sh, Yh] = ap_step_year(C, D, P, SC, S, t, a, planOpt);
        cst = Yh.cost;  tEnd = t;
        for h = 1:Hp-1
            if t + h > T; break; end
            [Sh, Yh] = ap_step_year(C, D, P, SC, Sh, t + h, a, planOpt);
            cst = cst + C.rl.gamma^h*Yh.cost;  tEnd = t + h;
        end
        if useV && tEnd < T
            cst = cst + C.rl.gamma^(tEnd - t + 1)*ap_rl_value(policy.critic, ap_rl_features(Sh, D, tEnd+1, T));
        end
        if ~isfinite(cst); cst = Inf; end
        cost(i) = cst;
    end
    [~, o] = sort(cost);
    E = X(o(1:C.rl.elite), :);
    mu = mean(E, 1)';
    sd = max(std(E, 0, 1)', 0.1);
end
x = mu' + noise*randn(1, dim);
act = ap_decode_act(x, D, el1, el2, C.rl.supportMax);
act.raw = mu;
end
