function g = ap_regime(mutual, cover)
%AP_REGIME Relationship regime between the two forms of agriculture
if mutual >= 0.2 && cover >= 0.1
    g = 'Mutual backing';
elseif cover >= 0.1
    g = 'Electro-agriculture backs crop shortfalls';
elseif mutual >= 0.2
    g = 'Agriculture backs grid stress';
else
    g = 'Competition-dominated';
end
end
