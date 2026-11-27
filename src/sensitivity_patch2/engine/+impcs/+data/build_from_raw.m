function FeatureTable = build_from_raw(C)
protocolMode = lower(string(C.Data.ProtocolMode));
if protocolMode=="manual"
    protocolOpts = detectImportOptions(C.Data.ProtocolFile);
    protocolOpts = setvartype(protocolOpts,'SessionPart','string');
    protocol = readtable(C.Data.ProtocolFile,protocolOpts);
    needed = ["SubjectID","Scenario","SessionPart","StartOffsetSeconds", ...
        "EndOffsetSeconds","StateLabel"];
    assert(all(ismember(needed,string(protocol.Properties.VariableNames))), ...
        'IMPCS:ProtocolColumns', ...
        'Protocol CSV does not contain all required columns.');
    assert(height(protocol)>1,'IMPCS:ProtocolTemplate', ...
        ['Replace the one-row protocol template with the complete verified ' ...
         'interval table, or select article-schedule/official-tags.']);
    protocol = normalize_protocol_identifiers(protocol);
    validate_protocol_intervals(protocol,C);
elseif protocolMode=="article-schedule"
    protocolOpts = detectImportOptions(C.Data.ArticleWindowScheduleFile);
    protocolOpts = setvartype(protocolOpts,'SessionPart','string');
    protocol = readtable(C.Data.ArticleWindowScheduleFile,protocolOpts);
    needed = ["SubjectID","Scenario","SessionPart","WindowStart", ...
        "WindowEnd","StateLabel"];
    assert(all(ismember(needed,string(protocol.Properties.VariableNames))), ...
        'IMPCS:ArticleScheduleColumns', ...
        'Article window schedule does not contain all required columns.');
    protocol = normalize_protocol_identifiers(protocol);
    validate_article_schedule(protocol,C);
else
    protocol = table;
end

sessions = impcs.data.discover_sessions(C.Data.RawRoot);
assert(~isempty(sessions),'IMPCS:NoSessions', ...
    'No Empatica session folders were found.');

rows = cell(0,1);
protocolRows = cell(0,1);
processedSession = false(height(sessions),1);

for s = 1:height(sessions)
    sessionPart = lower(strip(sessions.SessionPart(s)));

    signals = impcs.data.load_session_signals( ...
        sessions.Folder(s),sessions(s,:),C);

    if signals.ValidCoreSensorCount < C.Data.MinimumValidCoreSensors
        warning('IMPCS:InsufficientValidSensors', ...
            'Skipping %s: only %d valid core sensors.', ...
            sessions.SessionKey(s),signals.ValidCoreSensorCount);
        continue;
    end

    if ismember(protocolMode,["official-tags","tags"])
        intervals = impcs.data.protocol_from_tags( ...
            sessions(s,:),signals,C);
    else
        mask = strcmpi(protocol.SubjectID,sessions.SubjectID(s)) & ...
            strcmpi(protocol.Scenario,sessions.Scenario(s));
        protocolPart = lower(strip(fillmissing( ...
            protocol.SessionPart,'constant',"")));

        if sessions.IsSplitSession(s)
            exactPart = mask & protocolPart==sessionPart;
            if protocolMode=="manual" && ...
                    C.Data.StrictSplitProtocolParts && ~any(exactPart)
                error('IMPCS:MissingSplitProtocolPart', ...
                    ['Split session %s %s part %s has no explicit protocol ' ...
                     'rows. Do not reuse blank offsets across recording parts.'], ...
                    sessions.SubjectID(s),sessions.Scenario(s),sessionPart);
            end
            mask = exactPart;
        else
            mask = mask & protocolPart=="";
        end
        intervals = protocol(mask,:);
    end

    if isempty(intervals)
        warning('IMPCS:NoProtocolRows', ...
            'No verified protocol rows for %s %s %s.', ...
            sessions.SubjectID(s),sessions.Scenario(s),sessionPart);
        continue;
    end
    if protocolMode~="article-schedule"
        validate_protocol_intervals(intervals,C);
    end
    protocolRows{end+1,1} = intervals; %#ok<AGROW>

    sessionRows = impcs.features.extract_session( ...
        signals,intervals,sessions(s,:),C);
    rows = [rows; sessionRows]; %#ok<AGROW>
    processedSession(s) = ~isempty(sessionRows);
end

assert(~isempty(rows),'IMPCS:NoWindows','No valid windows were created.');
FeatureTable = struct2table(vertcat(rows{:}),'AsArray',true);
FeatureTable = sortrows(FeatureTable, ...
    {'SubjectID','Scenario','AbsoluteWindowStart'});

if numel(unique(FeatureTable.WindowID))~=height(FeatureTable)
    resolveDuplicates = isfield(C.Data,'ResolveDuplicateWindowIDs') && ...
        logical(C.Data.ResolveDuplicateWindowIDs);
    if resolveDuplicates
        warning('IMPCS:DuplicateWindowIDResolved', ...
            ['Duplicate WindowID values were detected. Only the identifiers ' ...
             'will be disambiguated; no data rows will be removed.']);
        FeatureTable.WindowID = make_unique_window_ids(FeatureTable.WindowID);
    else
        error('IMPCS:DuplicateWindowID', ...
            ['Duplicate WindowID values were created. Set ' ...
             'CFG.Data.ResolveDuplicateWindowIDs = 1 to disambiguate IDs ' ...
             'without deleting data rows.']);
    end
end
assert(numel(unique(FeatureTable.WindowID))==height(FeatureTable), ...
    'IMPCS:DuplicateWindowID','WindowID disambiguation failed.');
impcs.preprocess.assert_no_unexpected_overlap(FeatureTable,C);

audit = sessions;
audit.Processed = processedSession;
auditPath = fullfile(C.Paths.Interim,'raw_session_audit.csv');
writetable(audit,auditPath);

if ismember(protocolMode,["official-tags","tags"]) && ~isempty(protocolRows)
    GeneratedProtocol = vertcat(protocolRows{:});
    GeneratedProtocol = sortrows(GeneratedProtocol, ...
        {'SubjectID','Scenario','SessionPart','StartOffsetSeconds'});
    protocolAuditPath = fullfile(C.Paths.Interim, ...
        'generated_protocol_intervals.csv');
    writetable(GeneratedProtocol,protocolAuditPath);
end

function validate_article_schedule(P,C)
assert(height(P)==C.Data.ExpectedArticleWindows, ...
    'IMPCS:ArticleScheduleCount', ...
    'Expected %d verified article windows, found %d.', ...
    C.Data.ExpectedArticleWindows,height(P));
assert(all(ismember(P.Scenario,["STRESS","AEROBIC","ANAEROBIC"])), ...
    'IMPCS:ArticleScheduleScenario','Unknown scenario in article schedule.');
assert(all(ismember(P.StateLabel,C.Data.ExpectedClasses)), ...
    'IMPCS:ArticleScheduleLabel','Unknown StateLabel in article schedule.');
assert(all(isfinite(P.WindowStart)) && all(isfinite(P.WindowEnd)) && ...
    all(P.WindowEnd>P.WindowStart), ...
    'IMPCS:ArticleScheduleInterval','Invalid window in article schedule.');
duration = P.WindowEnd-P.WindowStart;
assert(all(abs(duration-C.Window.LengthSeconds)<1e-9), ...
    'IMPCS:ArticleScheduleDuration', ...
    'Article schedule window duration does not match LengthSeconds.');

keys = P.SubjectID+"|"+P.Scenario+"|"+P.SessionPart+"|"+ ...
    string(P.WindowStart)+"|"+string(P.WindowEnd);
assert(numel(unique(keys))==height(P), ...
    'IMPCS:ArticleScheduleDuplicate','Duplicate article windows found.');
end
end

function ids = make_unique_window_ids(ids)
ids = string(ids);
[~,~,group] = unique(ids,'stable');
counts = zeros(max(group),1);
for i = 1:numel(ids)
    g = group(i);
    counts(g) = counts(g)+1;
    if counts(g)>1
        ids(i) = ids(i) + "__dup" + compose("%03d",counts(g));
    end
end
end

function P = normalize_protocol_identifiers(P)
P.SubjectID = strip(string(P.SubjectID));
P.Scenario = upper(strip(string(P.Scenario)));
P.SessionPart = lower(strip(fillmissing(string(P.SessionPart),'constant',"")));
P.StateLabel = strip(string(P.StateLabel));

for i = 1:height(P)
    % Do not use optional capture groups for split suffixes in R2021a.
    token = regexp(char(P.SubjectID(i)), ...
        '^([SsFf][0-9]+)_([A-Za-z0-9]+)$','tokens','once');
    suffix = "";
    if isempty(token)
        token = regexp(char(P.SubjectID(i)), ...
            '^([SsFf][0-9]+)$','tokens','once');
    else
        suffix = lower(string(token{2}));
    end
    assert(~isempty(token),'IMPCS:ProtocolSubjectID', ...
        'Invalid protocol SubjectID: %s.',P.SubjectID(i));

    rawID = string(token{1});
    if startsWith(lower(rawID),"s")
        P.SubjectID(i) = "S"+extractAfter(rawID,1);
    else
        P.SubjectID(i) = "f"+extractAfter(rawID,1);
    end

    if strlength(suffix)>0
        if strlength(P.SessionPart(i))==0
            P.SessionPart(i) = suffix;
        else
            assert(P.SessionPart(i)==suffix,'IMPCS:ProtocolPartConflict', ...
                'Subject suffix and SessionPart disagree for row %d.',i);
        end
    end
end
end

function validate_protocol_intervals(P,C)
assert(all(ismember(P.Scenario,["STRESS","AEROBIC","ANAEROBIC"])), ...
    'IMPCS:ProtocolScenario','Unknown scenario in protocol table.');
assert(all(ismember(P.StateLabel,C.Data.ExpectedClasses)), ...
    'IMPCS:ProtocolLabel','Unknown StateLabel in protocol table.');
assert(all(isfinite(P.StartOffsetSeconds)) && ...
    all(isfinite(P.EndOffsetSeconds)) && ...
    all(P.EndOffsetSeconds>P.StartOffsetSeconds), ...
    'IMPCS:ProtocolInterval','Invalid protocol interval.');

groups = findgroups(P.SubjectID,P.Scenario,P.SessionPart);
for g = unique(groups)'
    part = sortrows(P(groups==g,:),"StartOffsetSeconds");
    if height(part)>1
        overlap = part.StartOffsetSeconds(2:end) < ...
            part.EndOffsetSeconds(1:end-1)-1e-9;
        assert(~any(overlap),'IMPCS:ProtocolOverlap', ...
            'Overlapping semantic protocol intervals were found.');
    end
end
end
