function exclusion = expand_overlap_exclusion(T,seedMask)
exclusion = logical(seedMask);
seed = find(seedMask);

if all(ismember({'AbsoluteWindowStart','AbsoluteWindowEnd'}, ...
        T.Properties.VariableNames))
    starts = T.AbsoluteWindowStart;
    ends = T.AbsoluteWindowEnd;
else
    starts = T.WindowStart;
    ends = T.WindowEnd;
end

for i = 1:numel(seed)
    same = T.SubjectID==T.SubjectID(seed(i)) & ...
        T.Scenario==T.Scenario(seed(i));
    overlap = starts<ends(seed(i)) & ends>starts(seed(i));
    exclusion = exclusion | (same & overlap);
end
end
