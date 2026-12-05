function C = ap_pool(C)
%AP_POOL Start a process-based parallel pool (linprog does not run in thread pools)
C.nPool = 0;
if ~C.useParallel; fprintf('  Parallel: off (serial)\n'); return; end
if isempty(ver('parallel')); C.useParallel = false; fprintf('  Parallel: Parallel Computing Toolbox not installed; serial\n'); return; end
p = gcp('nocreate');
if ~isempty(p) && isa(p, 'parallel.ThreadPool'); delete(p); p = []; end
if isempty(p)
    try
        jd = fullfile(C.outDir, 'jobs');  if ~exist(jd, 'dir'); mkdir(jd); end
        c = parcluster('Processes');
        c.JobStorageLocation = jd;
        c.NumWorkers = max(c.NumWorkers, C.nWorkers);
        p = parpool(c, C.nWorkers);
    catch ME
        fprintf('  Parallel: process pool failed to start (%s)\n', ME.message);
        fprintf('  Parallel: thread pools do not support linprog; serial\n');
        C.useParallel = false;  return;
    end
end
C.nPool = p.NumWorkers;
fprintf('  Parallel: process pool with %d workers\n', p.NumWorkers);
end
