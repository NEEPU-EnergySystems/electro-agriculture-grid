function ap_build_profiles(rawFile, outFile, eventH, typH)
%AP_BUILD_PROFILES Extract winter and summer long events, typical weeks and hydropower inflow from hourly series
S = load(rawFile);
[R, ~, W] = size(S.loadH);
z = zeros(R,eventH,W);  zt = zeros(R,typH,W);
eventLoad = z; eventWind = z; eventSolar = z;
summerLoad = z; summerWind = z; summerSolar = z;
typLoad = zt; typWind = zt; typSolar = zt;
hydroWin = 0.30*ones(R,W);  hydroSum = 0.60*ones(R,W);
hDay = floor((0:8759)'/24) + 1;
winMask = hDay <= 59 | hDay >= 305;
sumMask = hDay >= 152 & hDay <= 273;
grwMask = hDay >= 121 & hDay <= 273;
for w = 1:W
    for r = 1:R
        L  = squeeze(S.loadH(r,:,w));  L = L(:)/max(L);
        cw = squeeze(S.windH(r,:,w));  cw = cw(:);
        cs = squeeze(S.solarH(r,:,w)); cs = cs(:);
        net = L - 0.5*(cw + cs);
        id = ap_window(net, winMask, eventH, 'max');
        eventLoad(r,:,w) = L(id);  eventWind(r,:,w) = cw(id);  eventSolar(r,:,w) = cs(id);
        id = ap_window(net, sumMask, eventH, 'max');
        summerLoad(r,:,w) = L(id);  summerWind(r,:,w) = cw(id);  summerSolar(r,:,w) = cs(id);
        id = ap_window(net, grwMask, typH, 'median');
        typLoad(r,:,w) = L(id);  typWind(r,:,w) = cw(id);  typSolar(r,:,w) = cs(id);
        if isfield(S, 'hydroM')
            hm = squeeze(S.hydroM(r,:,w));
            hydroWin(r,w) = mean(hm([1 2 11 12]));  hydroSum(r,w) = mean(hm(6:9));
        end
    end
end
save(outFile, 'eventLoad', 'eventWind', 'eventSolar', 'summerLoad', 'summerWind', 'summerSolar', ...
     'typLoad', 'typWind', 'typSolar', 'hydroWin', 'hydroSum');
fprintf('Written %s (%d regions, %d weather years, winter and summer events)\n', outFile, R, W);
end

function id = ap_window(net, mask, n, how)
m = movmean(net, [0 n-1], 'Endpoints', 'discard');
ok = mask(1:numel(m)) & mask(min((1:numel(m))' + n - 1, numel(mask)));
m(~ok) = NaN;
if strcmp(how, 'max')
    [~, s] = max(m);
else
    [~, s] = min(abs(m - median(m, 'omitnan')));
end
id = s:s+n-1;
end
