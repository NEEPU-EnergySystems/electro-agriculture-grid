function ap_build_yield_anomaly(panelFile, outFile)
%AP_BUILD_YIELD_ANOMALY Weather-year yield anomalies from regional crop yield panels
S = load(panelFile);
[R, K, Y] = size(S.yieldPanel);
yieldAnom = ones(R, K, Y);
x = (1:Y)';
for r = 1:R
    for k = 1:K
        y = squeeze(S.yieldPanel(r,k,:));
        ok = isfinite(y) & y > 0;
        if sum(ok) < 3; continue; end
        b = [ones(sum(ok),1) x(ok)] \ y(ok);
        tr = b(1) + b(2)*x;
        a = y./tr;  a(~ok) = 1;
        yieldAnom(r,k,:) = min(max(a, 0.4), 1.4);
    end
end
save(outFile, 'yieldAnom');
fprintf('Written %s (%d regions, %d years)\n', outFile, R, Y);
end
