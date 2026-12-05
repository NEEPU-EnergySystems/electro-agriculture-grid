function act = ap_policy_act(C, D, P, SC, S, t, policy, planOpt)
%AP_POLICY_ACT Annual decision: regional allocation of electro-agriculture capacity and processing retention subsidy
act = struct('alloc', {{[], []}}, 'procSupport', zeros(D.R,1));
switch policy.type
    case 'rule'
        return;
    case 'replay'
        act = policy.actions{t};
        return;
    case {'rl', 'myopic'}
        useV = strcmp(policy.type, 'rl') && isfield(policy, 'critic') && ~isempty(policy.critic);
        noise = 0;
        if isfield(policy, 'explore'); noise = policy.explore; end
        act = ap_cem_act(C, D, P, SC, S, t, policy, planOpt, useV, noise);
    otherwise
        error('Unknown policy type %s', policy.type);
end
end
