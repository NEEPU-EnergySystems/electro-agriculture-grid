function idx = ap_region_indices(D, labels)
%AP_REGION_INDICES Match result-table region labels to D; zero means unmatched.
labels = strip(string(labels));
native = strip(string(D.name));
english = native;
if isfield(D, 'nameEn')
    english = strip(string(D.nameEn));
end
english = english(:);
% Archived tables call regions such as "East China (demand)" consumption zones.
archived = regexprep(english, ' \(demand\)$', ' consumption zone');
aliases = [native(:), english, archived];
idx = zeros(size(labels));
for r = 1:size(aliases, 1)
    names = aliases(r,:);
    hit = ismember(labels, names(~ismissing(names) & strlength(names) > 0));
    overlap = find(hit & idx ~= 0, 1);
    if ~isempty(overlap)
        error('ap_region_indices:AmbiguousLabel', 'Ambiguous region label "%s".', labels(overlap));
    end
    idx(hit) = r;
end
end
