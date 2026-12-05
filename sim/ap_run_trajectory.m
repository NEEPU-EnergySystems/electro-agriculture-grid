function RES = ap_run_trajectory(C, D, P, SC, opt, policy, plantGuar)
%AP_RUN_TRAJECTORY Year-by-year co-evolution trajectory
if nargin < 5 || isempty(opt);    opt = struct('guar','exact','coord','coordinated'); end
if nargin < 6 || isempty(policy); policy = struct('type','rule'); end
if nargin < 7 || isempty(plantGuar); plantGuar = opt; end
P = ap_scen_params(P, SC);
R = D.R;  T = C.T;
S = ap_init_state(C, D, P);
REC = ap_init_record(R, T);
REC.actions = cell(1,T);
REC.snap = struct('year', {}, 'S', {});
for t = 1:T
    tY = tic;
    act = ap_policy_act(C, D, P, SC, S, t, policy, plantGuar);
    [S, Y] = ap_step_year(C, D, P, SC, S, t, act, opt);
    REC = ap_record(REC, t, Y);
    REC.actions{t} = act;
    if any(C.exp.snapYears == C.years(t))
        REC.snap(end+1) = struct('year', C.years(t), 'S', S);
    end
    if C.verbose
        fprintf('  %d share %.3f/%.3f electro %6.0f kt processing %7.0f kt dF %6.0f MW takeover %6.0f MW cost %7.1f x1e8 CNY (%.1fs)\n', ...
            C.years(t), Y.share(1), Y.share(2), sum(Y.qs), sum(Y.procActive), sum(Y.dF), ...
            sum(Y.Cme), Y.cost, toc(tY));
        ic = D.country == 1;
        fprintf('        China: maize %7.0f kt non-processing demand %7.0f kt maize price %5.0f starch %6.0f kt self-sufficiency %.2f maize area %6.0f kha infeasible %d\n', ...
            sum(Y.cornOut(ic)), Y.nonProc(1), Y.pCorn(1), sum(Y.qa(ic)), Y.foodSelf(1), sum(Y.areaCorn(ic)), sum(Y.infeas));
    end
end
RES = REC;
RES.scenario = SC.name;
RES.policy = policy.type;
RES.guar = opt.guar;  RES.coord = opt.coord;
RES.finalState = S;
RES.totalCost = sum(REC.cost.*C.rl.gamma.^(0:T-1));
end
