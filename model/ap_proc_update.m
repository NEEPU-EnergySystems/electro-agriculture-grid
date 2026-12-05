function [S, idleCost] = ap_proc_update(S, margin, P, D, ds)
%AP_PROC_UPDATE Idling, restart, dismantling and rebuilding of starch processing capacity
Pp = P.proc;  cn = D.country;
m  = margin(:);
mPeer = m;
for c = 1:2
    ic = cn == c & ~D.demandOnly;
    if any(ic)
        wgt = S.procActive(ic);
        mPeer(cn == c) = sum(m(ic).*wgt)/max(sum(wgt), 1e-9);
    end
end
mB = (1 - Pp.peerW)*m + Pp.peerW*mPeer;
loss = m < 0;
S.lossCnt = (S.lossCnt + 1).*loss;
gain = mB > Pp.rebuildTrigger;
S.gainCnt = (S.gainCnt + 1).*gain;
early = Pp.anticExit*min(1, max(ds(:), 0)/0.05);
trig  = S.lossCnt >= max(Pp.lossYears - (early > 0.2), 1);
toIdle  = trig.*min(Pp.idleRate*(1 + early), 0.6).*S.procActive;
restart = (m > 0).*Pp.restartRate.*S.procIdle;
dism    = min(S.procIdle/Pp.dismantleYears, max(S.procIdle - restart, 0));
S.procActive = S.procActive - toIdle + restart;
S.procIdle   = max(S.procIdle + toIdle - restart - dism, 0);
S.procDism   = S.procDism + dism;
gap   = max(S.procPeak - S.procActive - S.procIdle - sum(S.procQueue, 2), 0);
build = (S.gainCnt >= Pp.gainYears).*Pp.rebuildRate.*gap.*(1 + (mPeer > Pp.rebuildTrigger));
S.procQueue(:,end) = S.procQueue(:,end) + build;
S.procPeak = max(S.procPeak, S.procActive + S.procIdle);
idleCost = sum(S.procIdle)*1000*Pp.idleCost;
S.procFlow = [build(:), toIdle(:), restart(:), dism(:)];
end
