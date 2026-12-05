function REC = ap_init_record(R, T)
%AP_INIT_RECORD Yearly record structure
[fR, f2, f1] = ap_rec_fields();
for i = 1:numel(fR); REC.(fR{i}) = zeros(R,T); end
for i = 1:numel(f2); REC.(f2{i}) = zeros(2,T); end
for i = 1:numel(f1); REC.(f1{i}) = zeros(1,T); end
REC.coordLB = cell(2,T);  REC.coordUB = cell(2,T);
end
