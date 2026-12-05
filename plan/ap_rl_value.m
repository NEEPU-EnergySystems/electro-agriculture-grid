function v = ap_rl_value(critic, phi)
%AP_RL_VALUE Linear value function: discounted future cost (10^8 CNY)
v = phi*critic.w;
end
