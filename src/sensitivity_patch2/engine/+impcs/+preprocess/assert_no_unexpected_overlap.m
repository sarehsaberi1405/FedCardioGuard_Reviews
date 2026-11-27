function assert_no_unexpected_overlap(T,C)
if ~C.Window.PreventUnexpectedOverlap
    return;
end

[startName,endName] = time_columns(T);
groups = findgroups(T.SubjectID,T.Scenario);

for g = unique(groups)'
    part = sortrows(T(groups==g,:),startName);
    if height(part)>1
        starts = part.(startName);
        ends = part.(endName);
        overlap = starts(2:end)<ends(1:end-1)-1e-9;
        if any(overlap) && ~C.Window.AllowIntentionalOverlap
            error('IMPCS:UnexpectedOverlap', ...
                'Unexpected overlap in %s %s.', ...
                part.SubjectID(1),part.Scenario(1));
        end
    end
end
end

function [startName,endName] = time_columns(T)
if all(ismember({'AbsoluteWindowStart','AbsoluteWindowEnd'}, ...
        T.Properties.VariableNames))
    startName = 'AbsoluteWindowStart';
    endName = 'AbsoluteWindowEnd';
else
    startName = 'WindowStart';
    endName = 'WindowEnd';
end
end
