function D = ap_load_data(C)
%AP_LOAD_DATA Read regional data
f = fullfile(C.dataDir, 'regions.csv');
if ~exist(f, 'file')
    error('Missing input file %s; place the data record in data/ (see README.md).', f);
end
D = ap_read_real_data(C);
D.isDemo = false;
D = ap_reconcile_area(D);
D = ap_derive_geo(D);
D = ap_fill_optional(C, D);
D = ap_sanitize_prof(D);
ap_check_data(C, D);
end

function D = ap_fill_optional(C, D)
%AP_FILL_OPTIONAL Build summer event profiles or hydropower inflow from the typical week when absent
pf = D.prof;  R = D.R;  Wy = D.Wy;  HE = C.eventH;
if ~isfield(pf, 'summerLoad')
    warning('profiles.mat has no summer event profiles; built from the typical week.');
    pf.summerLoad = zeros(R,HE,Wy);  pf.summerWind = zeros(R,HE,Wy);  pf.summerSolar = zeros(R,HE,Wy);
    rep = ceil(HE/C.typH);
    for w = 1:Wy
        for r = 1:R
            dr = max(0, 1 - D.yieldAnom(r,1,w));
            L = repmat(squeeze(pf.typLoad(r,:,w))', rep, 1);  Wd = repmat(squeeze(pf.typWind(r,:,w))', rep, 1);
            So = repmat(squeeze(pf.typSolar(r,:,w))', rep, 1);
            pf.summerLoad(r,:,w)  = min(1, L(1:HE)*1.25 + 0.05*dr);
            pf.summerWind(r,:,w)  = 0.5*Wd(1:HE);
            pf.summerSolar(r,:,w) = So(1:HE);
        end
    end
end
if ~isfield(pf, 'hydroWin')
    pf.hydroWin = 0.30*ones(R,Wy);
    pf.hydroSum = max(0.15, 0.60*(1 - 0.9*max(0, 1 - squeeze(D.yieldAnom(:,1,:)))));
end
D.prof = pf;
if ~isfield(D, 'zone');      D.zone = 100*D.country; end
if ~isfield(D, 'waterCap');  D.waterCap = inf(R,1); end
if ~isfield(D, 'irrM3Ha');   D.irrM3Ha = 2.5*D.irrKWhHa; end
if ~isfield(D.grid, 'hydro'); D.grid.hydro = zeros(R,1); end
if ~isfield(D, 'flueCO2');   D.flueCO2 = 0.5*D.grid.firm*4500*0.85/1000*0.15; end
if ~isfield(D, 'nodeShare'); D.nodeShare = ap_node_share(D); end
end

function ns = ap_node_share(D)
%AP_NODE_SHARE Share of the park (prefectural) node grid in regional load
pref = {char([40657 40857 27743]),13; char([21513 26519]),9; char([36797 23425]),14; char([20869 33945 21476]),12; char([27827 21271]),11; char([23665 19996]),16; char([27827 21335]),17; char([23665 35199]),11; ...
        char([38485 35199]),10; char([29976 32899]),14; char([26032 30086]),14; char([23425 22799]),5; char([38738 28023]),8; char([24191 35199]),14; char([20113 21335]),16; char([22235 24029]),22; ...
        char([36149 24030]),9; char([23433 24509]),16; char([21326 19996]),34; char([21326 21335]),25};
ns = zeros(D.R,1);
for r = 1:D.R
    if D.country(r) == 1
        n = 13;
        for k = 1:size(pref,1)
            if contains(D.name{r}, pref{k,1}); n = pref{k,2}; break; end
        end
    else
        n = max(5, round(D.grid.peak(r)/3000));
    end
    ns(r) = 1/n;
end
end

function ap_check_data(C, D)
R = D.R;
assert(isequal(size(D.area0), [R 4]), 'area0 must be R x 4');
assert(isequal(size(D.yield0), [R 4]), 'yield0 must be R x 4');
assert(size(D.prof.eventLoad,2) == C.eventH, 'Event profile length must equal C.eventH');
assert(size(D.prof.typLoad,2) == C.typH, 'Typical-week profile length must equal C.typH');
assert(size(D.yieldAnom,1) == R && size(D.yieldAnom,2) == 4, 'yieldAnom must be R x 4 x Wy');
assert(size(D.prof.eventLoad,3) >= 1, 'Profiles need at least one weather year');
end

function D = ap_reconcile_area(D)
%AP_RECONCILE_AREA Make planted area consistent with cropland; class 4 covers all crops other than maize, soybean and wheat,
for r = 1:D.R
    if D.demandOnly(r); continue; end
    g = sum(D.area0(r,1:3));
    if D.cropland(r) > g
        D.area0(r,4) = D.cropland(r) - g;
    else
        D.cropland(r) = g + D.area0(r,4);
    end
    if D.yield0(r,4) <= 0; D.yield0(r,4) = 1; end
end
end

function D = ap_sanitize_prof(D)
%AP_SANITIZE_PROF Replace missing values in profiles, inflow and yield anomalies by the mean of other weather years; negatives set to zero
pf = D.prof;  fl = fieldnames(pf);  nm = D.name;  nFix = 0;
for i = 1:numel(fl)
    X = pf.(fl{i});
    if ~isnumeric(X) || isempty(X) || size(X,1) ~= D.R; continue; end
    if ndims(X) == 3   % R×H×Wy
        for r = 1:size(X,1)
            for w = 1:size(X,3)
                v = X(r,:,w);  bad = ~isfinite(v);
                if any(bad)
                    ref = mean(X(r,:,setdiff(1:size(X,3), w)), 3, 'omitnan');
                    ref(~isfinite(ref)) = 0;  v(bad) = ref(bad);  X(r,:,w) = v;
                    nFix = nFix + 1;
                    fprintf('  Data fill: %s weather year %d %s: %d missing hours\n', nm{r}, w, fl{i}, sum(bad));
                end
            end
        end
    elseif ismatrix(X)
        for r = 1:D.R
            bad = ~isfinite(X(r,:));
            if any(bad)
                ref = mean(X(r,~bad));  if isempty(ref) || ~isfinite(ref); ref = 0.3; end
                X(r,bad) = ref;  nFix = nFix + 1;
                fprintf('  Data fill: %s %s: weather years %s missing\n', nm{r}, fl{i}, mat2str(find(bad)));
            end
        end
    end
    pf.(fl{i}) = max(X, 0);
end
D.prof = pf;
ya = D.yieldAnom;  bad = ~isfinite(ya);
if any(bad(:))
    for k = 1:size(ya,2)
        nb = squeeze(sum(bad(:,k,:), 3));
        if any(nb)
            ix = find(nb > 0);
            fprintf('  Data fill: crop %d yield anomaly missing, set to 1: %s\n', k, strjoin(arrayfun(@(q) sprintf('%s(%d)', nm{q}, nb(q)), ix(:)', 'UniformOutput', false), '、'));
        end
    end
    ya(bad) = 1;  D.yieldAnom = ya;  nFix = nFix + nnz(bad);
end
if isfield(D.grid, 'hydro'); D.grid.hydro(~isfinite(D.grid.hydro)) = 0; end
if nFix == 0; fprintf('  No missing values in profiles or yield anomalies\n'); end
end
