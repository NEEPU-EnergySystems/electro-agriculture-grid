function out = ap_par_map(C, f, n, label)
%AP_PAR_MAP Evaluate f(i) for i = 1..n in parallel; falls back to serial evaluation on error
out = cell(n,1);
if nargin < 4; label = ''; end
if C.useParallel && n > 1
    try
        t0 = tic;
        parfor i = 1:n
            out{i} = feval(f, i);
        end
        fprintf('  %s: %d tasks done in parallel (%.1f min)\n', label, n, toc(t0)/60);
        return;
    catch ME
        fprintf('  %s: parallel run failed (%s); running serially\n', label, ME.message);
        out = cell(n,1);
    end
end
for i = 1:n
    t0 = tic;
    out{i} = f(i);
    fprintf('  %s %d/%d done (%.1f min)\n', label, i, n, toc(t0)/60);
end
end
