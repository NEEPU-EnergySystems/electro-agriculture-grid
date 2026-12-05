function [order, segs] = ap_dendro(X)
%AP_DENDRO Average-linkage hierarchical clustering (distance 1 - correlation); leaf order and tree segments
p = size(X,2);
Cr = corrcoef(X);  Cr(~isfinite(Cr)) = 0;
Dm = 1 - Cr;  Dm(1:p+1:end) = 0;
cl = num2cell(1:p);  pos = 1:p;  ht = zeros(1,p);  alive = true(1,p);
merges = zeros(p-1, 3);  nodePos = zeros(1, 2*p-1);  nodeH = zeros(1, 2*p-1);  members = cell(1, 2*p-1);
for i = 1:p; members{i} = i; end
id = 1:p;  nextId = p;
for s = 1:p-1
    best = inf;  ba = 0;  bb = 0;
    ia = find(alive);
    for a = 1:numel(ia)
        for b = a+1:numel(ia)
            d = mean(Dm(cl{ia(a)}, cl{ia(b)}), 'all');
            if d < best; best = d; ba = ia(a); bb = ia(b); end
        end
    end
    nextId = nextId + 1;
    merges(s,:) = [id(ba) id(bb) best];
    members{nextId} = [members{id(ba)} members{id(bb)}];
    cl{ba} = [cl{ba} cl{bb}];  alive(bb) = false;  id(ba) = nextId;
end
order = members{2*p-1};
leafPos = zeros(1,p);  leafPos(order) = 1:p;
for i = 1:p; nodePos(i) = leafPos(i); nodeH(i) = 0; end
segs = zeros(0,4);
for s = 1:p-1
    a = merges(s,1);  b = merges(s,2);  h = merges(s,3);  n = p + s;
    nodePos(n) = (nodePos(a) + nodePos(b))/2;  nodeH(n) = h;
    segs = [segs; nodePos(a) nodeH(a) nodePos(a) h; nodePos(b) nodeH(b) nodePos(b) h; nodePos(a) h nodePos(b) h];   %#ok<AGROW>
end
end
