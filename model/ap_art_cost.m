function c = ap_art_cost(A, rDisc, o)
%AP_ART_COST Unit cost decomposition of electro-agriculture starch (CNY per tonne)
A  = ap_art_energy(A, o.year);
eU = A.eUnit;
if isfield(o, 'eUnit') && ~isempty(o.eUnit); eU = o.eUnit; end
crf = rDisc*(1+rDisc)^A.life/((1+rDisc)^A.life - 1);
u   = max(o.util, 0.05);
meohPerT  = A.mMeOH/A.Y;
elyMWperT = meohPerT*A.eChain/(8760*A.uEly);
capexEly  = max(A.capexElyFloor, A.capexEly0*(1 - A.elyDecline)^(o.year - 2026));

c.energy = eU*1000*o.price;
c.ely    = elyMWperT*capexEly*(crf + A.omFrac)/u;
c.meoh   = meohPerT*A.capexMeOH*(crf + A.omFrac)/u;
c.co2    = meohPerT*A.mCO2perMeOH*o.co2;
r0       = max(A.residFloor, A.residPilot*(max(o.cum, A.pilotCum)/A.pilotCum)^(-A.bBio));
c.resid  = r0*(A.residFixShare*A.uNormal/u + (1 - A.residFixShare));
c.capCharge = o.capCharge;
c.carbon = 0;
if isfield(o, 'carbon') && ~isempty(o.carbon); c.carbon = o.carbon; end
c.water = 0;
if isfield(o, 'water') && ~isempty(o.water); c.water = o.water; end
c.total    = c.energy + c.ely + c.meoh + c.co2 + c.resid + c.capCharge + c.carbon + c.water;
c.variable = c.energy + c.co2 + r0*(1 - A.residFixShare) + c.capCharge + c.carbon + c.water;
c.eUnit    = eU;
end
