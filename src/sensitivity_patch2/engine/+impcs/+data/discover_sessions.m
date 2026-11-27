function S = discover_sessions(rawRoot)
% Discover the union of folders containing any supported sensor or tag file.
% This keeps incomplete sessions discoverable even when tags.csv or ACC.csv
% is absent. Split-folder suffixes are normalized to one participant ID while
% SessionPart preserves the physical recording part.

fileNames = ["tags.csv","ACC.csv","BVP.csv","EDA.csv", ...
    "TEMP.csv","HR.csv","IBI.csv"];
folders = strings(0,1);
for k = 1:numel(fileNames)
    matches = dir(fullfile(rawRoot,'**',fileNames(k)));
    if ~isempty(matches)
        folders = [folders; string({matches.folder})']; %#ok<AGROW>
    end
end
folders = unique(folders,'stable');

SubjectID = strings(numel(folders),1);
Scenario = strings(numel(folders),1);
SessionPart = strings(numel(folders),1);
RawSubjectFolder = strings(numel(folders),1);
SessionKey = strings(numel(folders),1);
Folder = strings(numel(folders),1);
IsSplitSession = false(numel(folders),1);
valid = false(numel(folders),1);

for i = 1:numel(folders)
    folder = folders(i);
    parts = split(folder,filesep);
    scenarioIndex = find(ismember(upper(parts), ...
        ["STRESS","AEROBIC","ANAEROBIC"]),1,'last');

    if isempty(scenarioIndex) || scenarioIndex==numel(parts)
        continue;
    end

    rawSubject = parts(scenarioIndex+1);
    % Capture split suffix explicitly. MATLAB R2021a may omit the
    % optional second regexp token, silently misclassifying split folders.
    token = regexp(char(rawSubject), ...
        '^([SsFf][0-9]+)_([A-Za-z0-9]+)$','tokens','once');
    if isempty(token)
        token = regexp(char(rawSubject), ...
            '^([SsFf][0-9]+)$','tokens','once');
        if isempty(token)
            continue;
        end
        part = "";
    else
        part = lower(string(token{2}));
    end

    normalizedID = string(token{1});
    if startsWith(lower(normalizedID),"s")
        normalizedID = "S" + extractAfter(normalizedID,1);
    else
        normalizedID = "f" + extractAfter(normalizedID,1);
    end

    SubjectID(i) = normalizedID;
    Scenario(i) = upper(parts(scenarioIndex));
    SessionPart(i) = part;
    RawSubjectFolder(i) = rawSubject;
    SessionKey(i) = normalizedID + "_" + Scenario(i) + ...
        conditional_suffix(part);
    Folder(i) = folder;
    IsSplitSession(i) = strlength(part)>0;
    valid(i) = true;
end

S = table(SubjectID(valid),Scenario(valid),SessionPart(valid), ...
    RawSubjectFolder(valid),SessionKey(valid),Folder(valid), ...
    IsSplitSession(valid),'VariableNames',{'SubjectID','Scenario', ...
    'SessionPart','RawSubjectFolder','SessionKey','Folder','IsSplitSession'});
S = unique(S,'rows','stable');
S = sortrows(S,{'SubjectID','Scenario','SessionPart'});
end

function suffix = conditional_suffix(part)
if strlength(part)==0
    suffix = "";
else
    suffix = "_" + part;
end
end
