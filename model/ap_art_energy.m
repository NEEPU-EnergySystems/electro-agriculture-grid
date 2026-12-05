function A = ap_art_energy(A, year)
%AP_ART_ENERGY Electricity use of each electro-agriculture stage by year (electrolysis efficiency gains)
dy = year - 2026;
if dy <= 2
    eH2 = A.eH2 - (A.eH2 - A.eH2_2028)*max(dy,0)/2;
else
    eH2 = max(A.eH2Floor, A.eH2_2028 - A.eH2Decl*(dy - 2));
end
A.eH2now = eH2;
A.eChain = A.mH2perMeOH*eH2 + A.mCO2perMeOH*A.eCO2 + A.eMeOHsyn;
A.eBS    = A.eBio + A.eSep;
A.eUnit  = A.mMeOH/A.Y*A.eChain + A.eBS;
end
