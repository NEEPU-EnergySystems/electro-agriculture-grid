function ap_plot_all(C, D, P, SC, RES, SUM, costTab, T4, WMrep, ABL, FT, GSA, ENS, BT, DU, WIN)   %#ok<INUSL>
if nargin < 15; DU = []; end
if nargin < 16; WIN = []; end
st  = ap_style();
yrs = C.years;  yE = yrs(end);  cn = D.country;
nm  = {SC.name};
fk  = @(n) find(strcmp(nm, n), 1);
G   = ap_geo(C, D);
kG = fk('S01_gradual_protection');  kF = fk('S02_rapid_protection');  kP = fk('S03_surge_retreat_protection');
kNP = fk('S05_rapid_no_protection');  kRS = fk('S08_rapid_strong_protection');  kR = fk('S20_rapid_rational_planting');
kW = fk('S24_rapid_tight_water');  if isempty(kW); kW = kF; end
j40 = find(yrs >= min(2040, yE));
Sm = @(k) ap_members(ENS, RES, D, k);
figs = {};

if ~isempty(kF)
    try
        fT = ap_plot_terrain(C, D, SC, RES, Sm(kF), kF);
        if ~isempty(fT); figs{end+1} = {fT, 'Fig2_colocation_terrain'}; end
    catch err
        warning('Terrain figure failed: %s (%s line %d)', err.message, err.stack(1).name, err.stack(1).line);
    end
end
if ~isempty(DU) && istable(DU) && height(DU) > 0
    try
        figs{end+1} = {ap_plot_duration(C, P, DU, D, G), 'Fig3_duration_threshold'};
    catch err
        warning('Duration figure failed: %s (%s line %d)', err.message, err.stack(1).name, err.stack(1).line);
    end
end

try
if ~isempty(kF)
    X = RES{kF};  M = Sm(kF);
    f = ap_newfig(18.3, 22.5);
    v1 = X.dF(:,end)./max(X.peak(:,end), 1);
    v2 = max(X.nodeReinf(:,j40), [], 2, 'omitnan')./max(X.peak(:,end), 1);  v2(~isfinite(v2)) = 0;
    mem = cell2mat(cellfun(@(s) s.dFr(:,end), M, 'UniformOutput', false));
    farm = D.farmType == 1 & ~D.demandOnly;
    tot = max(sum(X.dF(:,end)), eps);
    ap_p_spikemap(f, [0.02 0.585 0.96 0.405], 'a', G, D, v1, v2, mem, zeros(0,2), ...
                  [sum(X.dF(~farm,end)) sum(X.dF(farm,end))]/tot, '', struct('lab1', 'Firm-capacity duty', 'lab2', 'Grid reinforcement'));
    v = 100*v1;  v(D.demandOnly & X.Ks(:,end) <= 0) = NaN;
    ax = ap_pax(f, [0.00 0.295 1.00 0.29], 'b', false);
    o = struct('label', false, 'cbLabel', 'Firm-capacity duty (% of peak)', 'bubble', X.Ks(:,end), ...
               'bubbleRef', max(max(X.Ks(:,end)), 1));
    rv = ap_nice(max(X.Ks(:,end)));  o.bubbleVals = [rv rv/4];
    o.bubbleLab = {sprintf('%s Mt yr^{-1}', ap_num(rv/1000)), sprintf('%s Mt yr^{-1}', ap_num(rv/4000))};
    ap_map(ax, G, D, v, st.cmOrg, [0 ap_ceil(max(v, [], 'omitnan'))], o);
    v = 100*mean(X.nodeArt(:,j40), 2, 'omitnan');  v(X.Ks(:,end) <= 1e-6 | ~isfinite(v)) = NaN;
    ax = ap_pax(f, [0.00 0.000 1.00 0.29], 'c', false);
    ap_map(ax, G, D, v, st.seqG, [0 max(10, ap_ceil(max(v, [], 'omitnan')))], struct('label', false, ...
        'cbLabel', 'Park load / prefectural peak (%)'));
    figs{end+1} = {f, 'Fig6_spatial_concentration'};
end
catch err
    warning('Fig. 6 failed: %s (%s line %d)', err.message, err.stack(1).name, err.stack(1).line);
end

try
if ~isempty(kF) && ~isempty(kG) && ~isempty(kP)
    X = RES{kF};
    f = ap_newfig(18.3, 23.5);
    [~, o] = sort(X.Ks(:,end), 'descend');  rows = o(1:min(12, nnz(X.Ks(:,end) > 1e-6)));
    if isempty(rows); rows = o(1:6); end
    Xp = RES{kP};  base0 = Xp.procActive(:,1);
    [~, o] = sort(base0.*(cn == 1 | cn == 2), 'descend');  rows = o(1:min(12, nnz(base0 > 1)));
    Xg = RES{kG};
    Z = 100*((Xp.procActive(rows,:) + Xp.procIdle(rows,:)) - (Xg.procActive(rows,:) + Xg.procIdle(rows,:)))./max(base0(rows), 1e-9);
    ic = cn == 1 & base0 > 1;
    nat = @(s) 100*mean(s.retR(ic,:), 1, 'omitnan');
    cv(1).thin = cell2mat(cellfun(nat, Sm(kG)', 'UniformOutput', false));  cv(1).color = st.navy;  cv(1).name = 'Gradual transfer';
    cv(2).thin = cell2mat(cellfun(nat, Sm(kP)', 'UniformOutput', false));  cv(2).color = st.org;   cv(2).name = 'Surge and retreat';
    mz = max(1, ceil(max(abs(Z(:)))));
    lo = floor(min([cv(1).thin(:); cv(2).thin(:)])/5)*5;  hi = ceil(max([cv(1).thin(:); cv(2).thin(:)])/5)*5;
    ap_p_heatcurves(f, [0.19 0.62 0.36 0.29], 'a', yrs, Z, D.nameEn(rows), st.cmDiv, [-mz mz], ...
        'Surge-and-retreat minus gradual (%)', cv, [lo max(hi, lo + 5)], 'Retained processing, China (%)', '');
    if ~isempty(GSA)
        ax = ap_pax(f, [0.80 0.62 0.18 0.29], '');
        annotation(f, 'textbox', [0.745 0.925 0.03 0.03], 'String', 'b', 'FontName', st.font, 'FontWeight', 'bold', ...
            'FontSize', 16, 'EdgeColor', 'none', 'VerticalAlignment', 'bottom', 'HorizontalAlignment', 'left', 'Margin', 0);
        jt = size(GSA.X,2);  je = find(strcmp(GSA.par(:,1), 'grid__eventCFscale'));
        x = GSA.X(:,jt);  y = GSA.X(:,je);  id = cellfun(@(s) ap_reg_idx(st, s), GSA.regime);
        ap_regime_field(ax, x, y, id, st);
        for q = 1:4
            m = id == q;
            scatter(ax, x(m), y(m), 6, st.regCol(q,:), 'filled', 'MarkerEdgeColor', 'w', 'LineWidth', 0.2);
        end
        axis(ax, 'tight');  xlabel(ax, 'Electro-agriculture share');  ylabel(ax, 'Winter wind–solar availability');
    end
    [rgb, alp, nE] = ap_regime_rgb(st, D, Sm(kF), X, j40);
    ax = ap_pax(f, [0.00 0.28 1.00 0.27], 'c', false);
    ap_map(ax, G, D, nan(D.R,1), st.seq, [0 1], struct('rgb', rgb, 'alpha', alp, 'label', false, 'noCb', true, 'room', 1000));
    ap_key(ax, G, st, st.regName([1 4 3 2]), st.regCol([1 4 3 2],:), '');
    Xp = RES{kP};  base = Xp.procActive(:,1);
    v = (Xp.procActive(:,end) + Xp.procIdle(:,end))./max(base, 1e-9) - 1;  v(base < 1) = NaN;
    m = max(0.2, ap_ceil(max(abs(v), [], 'omitnan')));
    ax = ap_pax(f, [0.00 0.000 1.00 0.27], 'd', false);
    ap_map(ax, G, D, v, st.divBG, [-m m], struct('label', false, 'cbLabel', 'Retained processing vs 2026'));
    figs{end+1} = {f, 'Fig5_history_asymmetry'};
end
catch err
    warning('Fig. 5 failed: %s (%s line %d)', err.message, err.stack(1).name, err.stack(1).line);
end

try
if ~isempty(kF)
    X = RES{kF};  M = Sm(kF);
    f = ap_newfig(18.3, 23.5);
    hasK = X.Ks(:,j40) > 1e-6;
    v = sum(hasK & X.bind(:,j40) == 2, 2)./max(sum(hasK,2), 1);  v(sum(hasK,2) == 0) = NaN;
    ax = ap_pax(f, [0.00 0.705 1.00 0.285], 'a', false);
    ap_map(ax, G, D, v, st.div, [0 1], struct('label', false, 'cbLabel', 'Binding event', ...
        'cbTicks', [0 0.5 1], 'cbTickLabels', {{'Winter','Mixed','Summer'}}));
    Xw = RES{kW};  v = max(Xw.waterCut, [], 2);  v(~isfinite(D.waterCap)) = NaN;
    ax = ap_pax(f, [0.00 0.405 1.00 0.285], 'b', false);
    o = struct('label', false, 'cbLabel', 'Irrigation water curtailment', 'bubble', Xw.waterArt(:,end), ...
               'bubbleRef', max(max(Xw.waterArt(:,end)), 1));
    rv = ap_nice(max(Xw.waterArt(:,end)));  o.bubbleVals = [rv rv/4];
    o.bubbleLab = {sprintf('%s Mm^3 yr^{-1}', ap_num(rv)), sprintf('%s Mm^3 yr^{-1}', ap_num(rv/4))};
    ap_map(ax, G, D, v, st.seqB, [0 max(0.1, ap_ceil(max(v, [], 'omitnan')))], o);
    [xw, yw, xs, ys] = deal([]);
    for k = 1:numel(RES)
        Xk = RES{k};  m = Xk.Ks > 1e-6;
        a = 100*Xk.dF(m)./max(Xk.peak(m), 1);  b = 100*Xk.cover(m);  bd = Xk.bind(m);
        xw = [xw; a(bd == 1)]; yw = [yw; b(bd == 1)]; xs = [xs; a(bd == 2)]; ys = [ys; b(bd == 2)];   %#ok<AGROW>
    end
    gp = struct('x', {xw, xs}, 'y', {yw, ys}, 'color', {st.navy, st.org}, ...
                'name', {'Winter binding', 'Summer binding'});
    gp = gp(cellfun(@numel, {gp.x}) >= 5);
    if ~isempty(gp)
        xr = [0 ap_ceil(prctile_safe([xw; xs], 99))];  yr = [0 100];  md = median([xw; xs]);
        ap_p_joint(f, [0.09 0.07 0.33 0.27], 'c', gp, xr, yr, 'Firm-capacity duty (% of peak)', ...
                   'Crop shortfall closed (%)', [], '', '');
    end
    Xp = [];  gq = [];
    for e = 1:numel(M)
        s = M{e};
        for t = 1:numel(yrs)
            k = find(s.KsRT(:,t) > 1e-6);
            if isempty(k); continue; end
            Xp = [Xp; s.KsRT(k,t), 100*s.dFr(k,t), s.retR(k,t), s.pCorn(cn(k),t), ...
                      100*s.wcutR(k,t), s.drR(k,t), s.subMult(cn(k),t)];   %#ok<AGROW>
            gq = [gq; s.drR(k,t) > 0.1];   %#ok<AGROW>
        end
    end
    if size(Xp,1) > 10
        ap_p_pairmat(f, [0.64 0.10 0.34 0.25], 'd', Xp, {'Capacity','Firm duty', ...
            'Retained processing','Maize price','Irrigation cut','Drought','Support'}, gq, {'Normal year','Drought year'});
    end
    figs{end+1} = {f, 'Fig4_events_resources'};
end
catch err
    warning('Fig. 4 failed: %s (%s line %d)', err.message, err.stack(1).name, err.stack(1).line);
end

try
if ~isempty(kF)
    f = ap_newfig(18.3, 19.5);
    nmA = nm;  ks = find(~contains(nmA, 'market') & ~startsWith(nmA, 'S3') & ~strcmp(nmA, 'S00_no_electro'));
    ks = ks(:)';
    Z = cell2mat(arrayfun(@(k) SUM(k).subMult(1,:), ks', 'UniformOutput', false));
    M = Sm(kF);
    cv = struct('thin', {}, 'color', {}, 'name', {});
    cv(1).thin = 100*cell2mat(cellfun(@(s) s.foodSelf(1,:), M', 'UniformOutput', false));  cv(1).color = st.navy;  cv(1).name = 'Starch self-sufficiency';
    cv(2).thin = 100*cell2mat(cellfun(@(s) s.shareAdj(1,:), M', 'UniformOutput', false));  cv(2).color = st.teal;  cv(2).name = 'Share adjustment';
    ap_p_heatcurves(f, [0.26 0.55 0.48 0.39], 'a', yrs, Z, ap_scen_en(nm(ks)), st.cmOrg, [1 max(1.2, max(Z(:)))], ...
        'Support multiplier', cv, [60 102], 'Self-sufficiency, share (%)', '');
    gb = struct('x', {}, 'y', {}, 'color', {}, 'name', {});
    pr = {kF, kR};  cl = {st.org, st.navy};  nn = {'Heterogeneous planting', 'Fully rational planting'};
    for q = 1:2
        if isempty(pr{q}); continue; end
        Mq = Sm(pr{q});  x = [];  y = [];
        for e = 1:numel(Mq)
            s = Mq{e};  ok = find(~D.demandOnly);
            dp = 100*diff(s.pCorn(cn(ok),:), 1, 2)./s.pCorn(cn(ok),1:end-1);
            da = 100*diff(s.areaR(ok,:), 1, 2)./max(s.areaR(ok,1:end-1), 1);
            dp = dp(:, 1:end-1);  da = da(:, 2:end);
            x = [x; dp(:)];  y = [y; da(:)];   %#ok<AGROW>
        end
        gb(end+1) = struct('x', x, 'y', y, 'color', cl{q}, 'name', nn{q});   %#ok<AGROW>
    end
    if ~isempty(gb)
        mx = ap_ceil(prctile_safe(abs(vertcat(gb.x)), 98));  my = ap_ceil(prctile_safe(abs(vertcat(gb.y)), 98));
        ap_p_joint(f, [0.09 0.08 0.36 0.35], 'b', gb, [-mx mx], [-my my], 'Previous-year maize price change (%)', ...
                   'Maize area change (%)', [], '', '');
    end
    gd = struct('x', {}, 'y', {}, 'color', {}, 'name', {});
    pr = {kRS, kF, kNP};  cl = {st.teal, st.navy, st.org};  nn = {'Retention support', 'Protection', 'No protection'};
    for q = 1:3
        if isempty(pr{q}); continue; end
        Mq = Sm(pr{q});
        x = cell2mat(cellfun(@(s) s.foodSelf(1,:)', Mq(:), 'UniformOutput', false));
        y = 100*cell2mat(cellfun(@(s) s.energyGap(1,:)', Mq(:), 'UniformOutput', false));
        gd(end+1) = struct('x', x, 'y', y, 'color', cl{q}, 'name', nn{q});   %#ok<AGROW>
    end
    if ~isempty(gd)
        xa = vertcat(gd.x);  ya = vertcat(gd.y);
        xr = [min(xa) - 0.005, min(1.0, max(xa) + 0.005)];  yr = [0, max(0.5, ap_ceil(max(ya)))];
        ap_p_joint(f, [0.59 0.08 0.36 0.35], 'c', gd, xr, yr, 'Self-sufficiency, China', ...
                   'Shortfall (% of peak)', [], '', '');
    end
    figs{end+1} = {f, 'FigS3_institutions_behaviour'};
end
catch err
    warning('Supplementary Fig. 3 failed: %s (%s line %d)', err.message, err.stack(1).name, err.stack(1).line);
end

try
f = ap_newfig(18.3, 20);
if ~isempty(WMrep)
    W1 = WMrep(1).dual;  t = W1.Ftrue/1e3;  p = W1.Fpred/1e3;  mx = max([t; p]);
    ax = ap_pax(f, [0.10 0.56 0.62 0.40], 'a');
    ap_hexbin(ax, t, p, [0 mx], [0 mx], 36, st.cmHex);
    plot(ax, [0 mx], [0 mx], '-', 'Color', st.org, 'LineWidth', 1.4);
    [q10, q90, mid] = ap_binq(t, p, linspace(0, mx, 20));
    plot(ax, mid, q10, '--', 'Color', st.navy, 'LineWidth', 1.0);  plot(ax, mid, q90, '--', 'Color', st.navy, 'LineWidth', 1.0);
    xlim(ax, [0 mx]);  ylim(ax, [0 mx]);
    xlabel(ax, 'Exact required firm capacity (GW)');  ylabel(ax, 'World-model prediction (GW)');
    cb = colorbar(ax, 'eastoutside');  cb.Label.String = 'Samples (log_{10})';  cb.FontName = st.font;  cb.FontSize = st.fsS;
    ax.Position = [0.10 0.56 0.62 0.40];  cb.Position = [0.74 0.56 0.010 0.40];
end
if ~isempty(ABL)
    [Mn, Th, names] = ap_ablation_scores(ABL, D);
    ap_p_parcoord(f, [0.08 0.12 0.88 0.32], 'b', Mn, Th, names, ...
        {'Total cost','Firm capacity','Shortfall closed','Processing retention','Self-sufficiency','Water curtailment','Shortfall'}, ...
        1, '');
end
figs{end+1} = {f, 'FigS1_algorithms'};
catch err
    warning('Supplementary Fig. 1 failed: %s (%s line %d)', err.message, err.stack(1).name, err.stack(1).line);
end

try
f = ap_newfig(18.3, 20);
if ~isempty(GSA)
    jt = size(GSA.X,2);  x = GSA.X(:,jt);  y = 100*GSA.out(:,1);
    ax = ap_pax(f, [0.09 0.58 0.25 0.36], 'a');
    xr = [min(x) max(x)];  yr = [0 ap_ceil(max(y))];
    ap_hexbin(ax, x, y, xr, yr, 24, st.cmHex);
    [q10, q90, mid, q50] = ap_binq(x, y, linspace(xr(1), xr(2), 12));
    plot(ax, mid, q50, '-', 'Color', st.org, 'LineWidth', 1.8);
    plot(ax, mid, q10, '--', 'Color', st.navy, 'LineWidth', 1.0);  plot(ax, mid, q90, '--', 'Color', st.navy, 'LineWidth', 1.0);
    xlim(ax, xr);  ylim(ax, yr);  xlabel(ax, 'Electro-agriculture share in 2050');  ylabel(ax, 'Local firm duty (% of peak)');
    cb = colorbar(ax, 'eastoutside');  cb.Label.String = 'Scenarios (log_{10})';  cb.FontName = st.font;  cb.FontSize = st.fsS;
    ax.Position = [0.09 0.58 0.25 0.36];  cb.Position = [0.35 0.58 0.008 0.36];
    S = GSA.SRC;  pn = ap_par_en(GSA.par(:,1));
    on = {'Local duty','National duty','Agri. backup','Power backup','Retention','System cost','Summer binding','Volatility'};
    on = on(1:size(S,2));
    kk = ~strcmp(on, 'Agri. backup');  S = S(:,kk);  on = on(kk);
    [ordp, segs] = ap_dendro(S');
    S = S(ordp,:);  pn = pn(ordp);  np = size(S,1);
    axd = axes(f, 'Units', 'normalized', 'Position', [0.46 0.58 0.05 0.36], 'Visible', 'off');  hold(axd, 'on');
    for s = 1:size(segs,1); plot(axd, -segs(s,[2 4]), segs(s,[1 3]), '-', 'Color', st.teal, 'LineWidth', 1.2); end
    ylim(axd, [0.5 np + 0.5]);  set(axd, 'YDir', 'reverse');
    ax = ap_pax(f, [0.515 0.58 0.20 0.36], 'b', false);  axis(ax, 'off');
    for i = 1:np
        for j = 1:size(S,2)
            c = st.cmDiv(1 + round(255*(max(min(S(i,j), 1), -1) + 1)/2), :);
            patch(ax, j + [-0.46 0.46 0.46 -0.46], i + [-0.46 -0.46 0.46 0.46], c, 'EdgeColor', 'none');
        end
        text(ax, size(S,2) + 0.6, i, pn{i}, 'FontName', st.font, 'FontWeight', 'bold', 'FontSize', 8);
    end
    for j = 1:size(S,2)
        text(ax, j, np + 0.8, on{j}, 'Rotation', 40, 'HorizontalAlignment', 'right', 'FontName', st.font, ...
             'FontWeight', 'bold', 'FontSize', 10);
    end
    set(ax, 'YDir', 'reverse');  xlim(ax, [0.5 size(S,2) + 0.5]);  ylim(ax, [0.5 np + 0.5]);
    colormap(ax, st.cmDiv);  caxis(ax, [-1 1]);
    p0 = ax.Position;  cb = colorbar(ax, 'southoutside');  ax.Position = p0;  cb.Position = [0.515 0.47 0.20 0.01];  cb.Label.String = 'Regression coefficient';
    cb.FontName = st.font;  cb.FontSize = st.fsS;
end
if ~isempty(T4)
    [Mn, Th, names] = ap_fourstate_scores(T4);
    Mn(:,3) = [];  Th = cellfun(@(z) z(:, [1 2 4:end]), Th, 'UniformOutput', false);
    ap_p_parcoord(f, [0.08 0.11 0.88 0.27], 'c', Mn, Th, names, ...
        {'Firm capacity','Duty from electro-agriculture','Power backup','Shortfall covered','Baseline firm'}, ...
        4, '');
end
figs{end+1} = {f, 'FigS2_robustness_states'};
catch err
    warning('Supplementary Fig. 2 failed: %s (%s line %d)', err.message, err.stack(1).name, err.stack(1).line);
end

for i = 1:numel(figs)
    try
        ap_savefig(C, figs{i}{1}, figs{i}{2});
    catch err
        warning('Export of %s failed: %s', figs{i}{2}, err.message);
    end
end
end

function f = ap_newfig(wcm, hcm)
f = figure('Color', 'w', 'Units', 'centimeters', 'Position', [1 1 wcm hcm], 'PaperUnits', 'centimeters', ...
           'PaperSize', [wcm hcm], 'Renderer', 'painters', 'InvertHardcopy', 'off');
end

function M = ap_members(ENS, RES, D, k)
%AP_MEMBERS Weather members of a pathway; the core pathway when no ensemble exists
M = {};
if ~isempty(ENS) && size(ENS.series,1) >= k && isfield(ENS.series{k,1}, 'dFr')
    M = ENS.series(k,:);
    M = M(~cellfun(@isempty, M));
end
if isempty(M)
    X = RES{k};  s = struct();
    s.KsRT = X.Ks;  s.dFr = X.dF./max(X.peak, 1);  s.mutR = X.mutual;  s.bindR = X.bind;
    s.retR = (X.procActive + X.procIdle)./max(X.procActive(:,1), 1e-9);  s.wcutR = X.waterCut;  s.drR = X.drought;
    s.areaR = X.areaCorn;  s.pCorn = X.pCorn;  s.foodSelf = X.foodSelf;  s.energyGap = X.energyGap;
    s.shareAdj = X.shareAdj;  s.subMult = X.subMult;
    for c = 1:2
        ic = D.country == c;  s.mutN(c,:) = sum(X.Cme(ic,:), 1)./max(sum(X.dFnb(ic,:), 1), 1e-6);
    end
    s.KsR = X.Ks(:,end);  s.mutualR = mean(X.mutual(:,max(1,end-10):end), 2);  s.coverR = mean(X.cover(:,max(1,end-10):end), 2);
    M = {s};
end
end

function [rgb, alp, nE] = ap_regime_rgb(st, D, M, X, j40)
nE = numel(M);  R = zeros(D.R, nE);
for e = 1:nE
    s = M{e};
    if isfield(s, 'mutualR')
        mu = s.mutualR;  cv = s.coverR;  kk = s.KsR;
    else
        mu = mean(X.mutual(:,j40), 2);  cv = mean(X.cover(:,j40), 2);  kk = X.Ks(:,end);
    end
    for r = 1:D.R
        if kk(r) > 1e-6; R(r,e) = ap_reg_idx(st, ap_regime(mu(r), cv(r))); end
    end
end
rgb = nan(D.R,3);  alp = nan(D.R,1);
for r = 1:D.R
    q = R(r, R(r,:) > 0);
    if isempty(q); continue; end
    md = mode(q);  rgb(r,:) = st.regCol(md,:);  alp(r) = 0.30 + 0.70*nnz(q == md)/nE;
end
end

function [Mn, Th, names] = ap_ablation_scores(ABL, D)
%AP_ABLATION_SCORES Yearly indicators of planning schemes normalized by the best value (best = 1)
en = containers.Map({'S0','S1','S2','S3','S4','S5','S6'}, {'S0 (proposed)','S1','S2','S3','S4','S5','S6'});
n = numel(ABL.res);  V = cell(n,1);
for i = 1:n
    X = ABL.res{i};  ic = D.country == 1;
    mutN = mean(X.cover(ic & X.Ks(:,end) > 1e-6, :), 1);  if isempty(mutN); mutN = zeros(1, size(X.cover,2)); end
    V{i} = [X.cost(:), sum(X.F, 1)', mutN(:), sum(X.procActive(ic,:) + X.procIdle(ic,:), 1)', X.foodSelf(1,:)', ...
            max(X.waterCut, [], 1)', X.energyGap(1,:)'];
end
A = vertcat(V{:});  lowBetter = [1 1 0 0 0 1 1];
best = zeros(1, size(A,2));
for j = 1:size(A,2)
    if lowBetter(j); best(j) = min(A(:,j)); else; best(j) = max(A(:,j)); end
end
Th = cell(n,1);  Mn = zeros(n, size(A,2));
for i = 1:n
    S = V{i};
    for j = 1:size(S,2)
        if lowBetter(j); S(:,j) = max(best(j), eps)./max(S(:,j), eps); else; S(:,j) = S(:,j)/max(best(j), eps); end
    end
    S = min(max(S, 0), 1);  S(~isfinite(S)) = 1;
    Th{i} = S;  Mn(i,:) = mean(S, 1);
end
names = cellfun(@(s) en(s(1:2)), ABL.name, 'UniformOutput', false);
end

function [Mn, Th, names] = ap_fourstate_scores(T4)
stN = {'Both ample','Ample food, tight power','Crop shortfall, ample power','Both tight'};
names = {'Both normal','Power tight','Harvest short','Both tight'};
V = [T4.Fshare, T4.dF, T4.Cme, T4.Cem, T4.coverRatio, T4.F0];  lowBetter = [1 1 0 0 0 1];
best = zeros(1, size(V,2));
for j = 1:size(V,2)
    if lowBetter(j); best(j) = min(V(:,j)); else; best(j) = max(V(:,j)); end
end
Th = cell(4,1);  Mn = zeros(4, size(V,2));
for k = 1:4
    S = V(strcmp(T4.state, stN{k}), :);
    for j = 1:size(S,2)
        if lowBetter(j); S(:,j) = max(best(j), eps)./max(S(:,j), eps); else; S(:,j) = S(:,j)/max(best(j), eps); end
    end
    S = min(max(S, 0), 1);  S(~isfinite(S)) = 1;
    Th{k} = S;  Mn(k,:) = mean(S, 1);
end
end

function [q10, q90, mid, q50] = ap_binq(x, y, e)
mid = (e(1:end-1) + e(2:end))/2;  q10 = nan(size(mid));  q90 = q10;  q50 = q10;
for i = 1:numel(mid)
    v = sort(y(x >= e(i) & x < e(i+1)));
    if numel(v) < 5; continue; end
    q10(i) = v(max(1, round(0.1*numel(v))));  q50(i) = v(round(0.5*numel(v)));  q90(i) = v(round(0.9*numel(v)));
end
end

function v = prctile_safe(x, p)
x = sort(x(isfinite(x)));
if isempty(x); v = 1; return; end
v = x(max(1, round(p/100*numel(x))));
end

function k = ap_reg_idx(st, s)
k = find(strcmp(st.regCN, s), 1);
if isempty(k); k = 4; end
end

function ap_regime_field(ax, x, y, id, st)
gx = linspace(min(x), max(x), 120);  gy = linspace(min(y), max(y), 120);
[XX, YY] = meshgrid(gx, gy);
sx = max(std(x), eps);  sy = max(std(y), eps);  lab = zeros(size(XX));  k = min(7, numel(x));
for i = 1:numel(XX)
    d = ((x - XX(i))/sx).^2 + ((y - YY(i))/sy).^2;  [~, o] = sort(d);  lab(i) = mode(id(o(1:k)));
end
img = ones([size(XX) 3]);
for q = 1:4
    m = lab == q;
    for ch = 1:3; tmp = img(:,:,ch); tmp(m) = 1 - 0.22*(1 - st.regCol(q,ch)); img(:,:,ch) = tmp; end
end
image(ax, gx, gy, img);  set(ax, 'YDir', 'normal');
end

function ap_key(ax, G, st, names, cols, note) %#ok<INUSD>
%AP_KEY Category key under a map, two rows by two columns
x0 = G.bbox(1) + 150;  yr = G.bbox(3) - 60 - [330 720];
w1 = 330 + 130*max(cellfun(@numel, names(1:2:end))) + 400;     % start of the second column
for q = 1:numel(names)
    x = x0 + mod(q - 1, 2)*w1;  y = yr(floor((q - 1)/2) + 1);
    patch(ax, x + [0 240 240 0], y + [-120 -120 120 120], cols(q,:), 'EdgeColor', 'none');
    text(ax, x + 330, y, names{q}, 'FontName', st.font, 'FontWeight', 'bold', 'FontSize', st.fsS, 'Color', st.ink, ...
         'VerticalAlignment', 'middle');
end
end

function v = ap_ceil(x)
if ~(x > 0); v = 1; return; end
e = 10^floor(log10(x));  v = ceil(x/e*2)/2*e;
end

function v = ap_nice(x)
if ~(x > 0); v = 1; return; end
e = 10^floor(log10(x));  m = x/e;
if m < 2; v = e; elseif m < 5; v = 2*e; else; v = 5*e; end
end

function s = ap_num(x)
if x >= 10; s = sprintf('%.0f', x); elseif x >= 1; s = sprintf('%.1f', x); else; s = sprintf('%.2f', x); end
end

function L = ap_par_en(keys)
M = containers.Map( ...
 {'art__Y','art__minLoad','art__tankH','art__LRbio','art__co2Flue','art__dedRE','grid__eventCFscale', ...
  'grid__storPerRE','grid__shipShare','proc__idleRate','proc__dismantleYears','proc__rebuildLag', ...
  'agri__lambdaMult','soc__demandMult','summer__cfScale','hydro__droughtSens','water__capMult', ...
  'clim__droughtAmp','risk__delayProb','risk__outMean','price__tightK','trans__interZone','grid__fcBias', ...
  'art__herd','proc__peerW','beh__herdMult','beh__riskMult','beh__storeK','target'}, ...
 {'Methanol-to-starch yield','Enzymatic minimum load','Methanol buffer','Enzymatic learning rate', ...
  'Flue-gas CO_2 price','Dedicated renewables','Winter wind–solar availability','Storage per renewables', ...
  'Shareable backup','Processing idling rate','Processing dismantling time','Processing rebuilding lag', ...
  'Planting adjustment speed','Demand growth','Summer wind–solar availability','Hydropower drought sensitivity', ...
  'Water allocation cap','Drought amplification','Scale-up delay','Unplanned outage', ...
  'Scarcity price pass-through','Inter-zone support','Grid planning extrapolation', ...
  'Investment herding','Processing peer-following','Planting herding','Farmer risk aversion','Grain hoarding', ...
  'Electro-agriculture share in 2050'});
L = cell(numel(keys),1);
for i = 1:numel(keys)
    if isKey(M, keys{i}); L{i} = M(keys{i}); else; L{i} = strrep(keys{i}, '__', '.'); end
end
end

function L = ap_scen_en(names)
M = containers.Map( ...
 {'S00','S01','S02','S03','S04','S05','S06','S07','S08','S09','S10','S11','S12','S13','S14','S15','S16','S17', ...
  'S18','S19','S20','S21','S22','S23','S24','S25','S26'}, ...
 {'No electro-agriculture','Gradual','Rapid','Surge and retreat','Gradual, unprotected','Rapid, unprotected', ...
  'Crop-belt siting','Remote siting','Retention support','Market-driven','Rapid grid transition','Severe cold spell', ...
  'High demand','Import restriction','High carbon price','Optimistic technology','Conservative technology', ...
  'High share','Strong warming','Historical climate','Rational planting','No policy response','No technology risk', ...
  'Severe summer event','Tight water cap','Demand-centre siting','High energy prices'});
L = cell(numel(names),1);
for i = 1:numel(names)
    k = names{i}(1:3);
    if isKey(M, k); L{i} = M(k); else; L{i} = names{i}; end
end
end
