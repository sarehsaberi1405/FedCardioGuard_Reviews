function T = add_causal(T,C)
% 36F reviewer protocol: physical-session grouping only; no Scenario key.
% Causal history is calculated within each physical session, in time order,
% and written back to the ORIGINAL input row positions.
if ~C.Features.UseTemporalFeatures
    return;
end
assert(istable(T),'IMPCS:Temporal:ExpectedTable', ...
    'Expected MATLAB table input.');
required = {'SubjectID','SessionKey','SessionPart','RawSubjectFolder'};
for k = 1:numel(required)
    assert(ismember(required{k},T.Properties.VariableNames), ...
        'IMPCS:Temporal:MissingIdentity','Missing identity: %s',required{k});
end
if ismember('AbsoluteWindowStart',T.Properties.VariableNames)
    timeName = 'AbsoluteWindowStart';
else
    assert(ismember('WindowStart',T.Properties.VariableNames), ...
        'IMPCS:Temporal:MissingTime','Missing time column');
    timeName = 'WindowStart';
end
n = height(T);
times = T.(timeName);
assert(isnumeric(times) && isvector(times) && numel(times)==n && ...
    all(isfinite(times)), 'IMPCS:Temporal:InvalidTime', ...
    'Time must be a finite numeric vector');
identity = cell(1,numel(required));
for k = 1:numel(required)
    identity{k} = string(T.(required{k}));
    % Blank SessionPart is valid for recordings that were not split.
    % Missing values remain forbidden for every identity field.
    if strcmp(required{k},'SessionPart')
        validIdentity = numel(identity{k})==n && ~any(ismissing(identity{k}));
    else
        validIdentity = numel(identity{k})==n && ...
            ~any(ismissing(identity{k}) | strlength(strtrim(identity{k}))==0);
    end
    assert(validIdentity, ...
        'IMPCS:Temporal:InvalidIdentity','Missing/empty %s',required{k});
end
hValues = C.Features.CausalHistoryWindows;
assert(isnumeric(hValues) && isvector(hValues) && ...
    all(isfinite(hValues)) && all(hValues>=1) && ...
    all(hValues==floor(hValues)), ...
    'IMPCS:Temporal:InvalidHistory','History windows must be positive integers');
baseCandidates = ["Global_Personal_Deviation","SensorRisk","SensorCaution"];
base = intersect(baseCandidates,string(T.Properties.VariableNames),'stable');
for b = 1:numel(base)
    x = T.(char(base(b)));
    assert(isnumeric(x) && isvector(x) && numel(x)==n, ...
        'IMPCS:Temporal:InvalidFeature','Feature must be a numeric vector');
end
if n == 0
    for b = 1:numel(base)
        for h = hValues
            T.(sprintf('%s_CausalMean%d',char(base(b)),h)) = NaN(0,1);
        end
    end
    return;
end
% Find groups by separate columns (no delimiter-collision risk).
G = findgroups(identity{:});
assert(all(~isnan(G)),'IMPCS:Temporal:InvalidGroups', ...
    'Invalid physical-session grouping.');
for b = 1:numel(base)
    x = T.(char(base(b)));
    for h = hValues
        out = NaN(n,1);
        for g = 1:max(G)
            idx = find(G==g);
            [tt,ord] = sort(times(idx));
            idx = idx(ord);
            assert(~any(diff(tt)==0),'IMPCS:Temporal:DuplicateTime', ...
                'Duplicate timestamps within a physical session');
            segmentStart = 1;
            for j = 1:numel(idx)
                if j > 1 && tt(j)-tt(j-1)>600
                    segmentStart = j;
                end
                first = max(segmentStart,j-h+1);
                out(idx(j)) = mean(x(idx(first:j)),'omitnan');
            end
        end
        T.(sprintf('%s_CausalMean%d',char(base(b)),h)) = out;
    end
end
end
