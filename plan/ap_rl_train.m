function [critic, hist] = ap_rl_train(C, D, P, SC, planOpt, seed)
%AP_RL_TRAIN Least-squares temporal-difference value learning (LSTD) and cross-entropy policy improvement
if nargin < 6; seed = 0; end
rng(C.seed + 606 + 1000*seed);
P = ap_scen_params(P, SC);
T = C.T;  critic = [];  hist = struct('round', {}, 'meanCost', {}, 'w', {}, 'tdRMSE', {});
Phi = [];  PhiN = [];  Cst = [];
el1 = ap_eligible(D, SC, 1);  el2 = ap_eligible(D, SC, 2);
dim = numel(el1) + numel(el2) + 2;
for rd = 1:C.rl.rounds
    epCost = zeros(C.rl.episodes,1);
    for ep = 1:C.rl.episodes
        S = ap_init_state(C, D, P);
        SCe = SC;  SCe.weatherSeq = mod((0:T-1)' + randi(D.Wy), D.Wy) + 1;
        for t = 1:T
            phi = ap_rl_features(S, D, t, T);
            if rd == 1
                x = randn(1, dim);  x([numel(el1)+1, end]) = 2*rand(1,2) - 2;
                act = ap_decode_act(x, D, el1, el2, C.rl.supportMax);
            else
                pol = struct('type', 'rl', 'critic', critic, 'explore', C.rl.explore);
                act = ap_cem_act(C, D, P, SCe, S, t, pol, planOpt, true, C.rl.explore);
            end
            [S, Y] = ap_step_year(C, D, P, SCe, S, t, act, planOpt);
            if t < T
                phiN = ap_rl_features(S, D, t+1, T);
            else
                phiN = zeros(size(phi));
            end
            Phi = [Phi; phi]; PhiN = [PhiN; phiN]; Cst = [Cst; Y.cost];   %#ok<AGROW>
            epCost(ep) = epCost(ep) + C.rl.gamma^(t-1)*Y.cost;
        end
        fprintf('    Round %d episode %d discounted cost %.1f x1e8 CNY\n', rd, ep, epCost(ep));
    end
% LSTD：w = (Φᵀ(Φ − γΦ') + λI)⁻¹ Φᵀ c
    nf = size(Phi,2);
    Aw = Phi'*(Phi - C.rl.gamma*PhiN) + C.rl.reg*eye(nf)*max(1, trace(Phi'*Phi)/nf);
    bw = Phi'*Cst;
    critic.w = Aw\bw;
    tdErr = Cst + C.rl.gamma*PhiN*critic.w - Phi*critic.w;
    critic.tdRMSE = sqrt(mean(tdErr.^2));
    hist(rd).round = rd;  hist(rd).meanCost = mean(epCost);  hist(rd).w = critic.w;  hist(rd).tdRMSE = critic.tdRMSE;
    fprintf('    Round %d TD residual of value function %.2f x1e8 CNY\n', rd, critic.tdRMSE);
end
end
