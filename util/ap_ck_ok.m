function ok = ap_ck_ok(fck, C)
%AP_CK_OK True when a checkpoint matches the current model version
ok = false;
try
    L = load(fck, 'modelVer');
    ok = isfield(L, 'modelVer') && strcmp(L.modelVer, C.modelVer);
catch
end
if ~ok; fprintf('  Checkpoint %s has another version; recomputing\n', fck); end
end
