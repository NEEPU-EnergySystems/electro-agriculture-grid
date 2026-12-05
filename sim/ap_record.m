function REC = ap_record(REC, t, Y)
%AP_RECORD Write the results of the current year
[fR, f2, f1] = ap_rec_fields();
for i = 1:numel(fR); REC.(fR{i})(:,t) = Y.(fR{i})(:); end
for i = 1:numel(f2); REC.(f2{i})(:,t) = Y.(f2{i})(:); end
for i = 1:numel(f1); REC.(f1{i})(t) = Y.(f1{i}); end
REC.coordLB(:,t) = Y.coordLB(:);  REC.coordUB(:,t) = Y.coordUB(:);
end
