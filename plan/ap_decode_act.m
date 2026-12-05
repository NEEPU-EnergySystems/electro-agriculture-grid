function act = ap_decode_act(x, D, el1, el2, supportMax)
%AP_DECODE_ACT Decode feasible actions from a continuous vector (softmax allocation, sigmoid subsidy)
x = x(:)';
n1 = numel(el1);  n2 = numel(el2);
z1 = x(1:n1);              s1 = x(n1+1);
z2 = x(n1+2:n1+1+n2);      s2 = x(end);
act.alloc = {ap_softmax(z1), ap_softmax(z2)};
act.procSupport = zeros(D.R,1);
act.procSupport(D.country == 1) = supportMax/(1 + exp(-s1));
act.procSupport(D.country == 2) = supportMax/(1 + exp(-s2));
end

function p = ap_softmax(z)
if isempty(z); p = []; return; end
z = z - max(z);
p = exp(z)/sum(exp(z));
p = p(:);
end
