function P = protocol_from_tags(session,signals,C)
% Build the four-state intervals used by the dataset's official validation.
% Mapping is taken from the official PhysioNet notebook:
%   - stress-task blocks;
%   - the second half of stress rest blocks;
%   - the middle minute of common 70/75/80/85-rpm aerobic blocks;
%   - maximum-power anaerobic sprints.

assert(C.Data.UseOfficialFourStateSegments, ...
    'IMPCS:UnsupportedTagPolicy', ...
    'Only the verified official four-state tag policy is implemented.');

tagPath = fullfile(string(session.Folder),'tags.csv');
tags = read_tag_offsets(tagPath,signals.SessionStart,C);
scenario = upper(string(session.Scenario));
subject = string(session.SubjectID);
part = lower(string(session.SessionPart));
isV1 = startsWith(subject,"S");

starts = zeros(0,1);
ends = zeros(0,1);
labels = strings(0,1);
sources = strings(0,1);

switch scenario
    case "STRESS"
        if subject=="f14" && part=="a" && isempty(tags)
            duration = session_duration(signals);
            [starts,ends,labels,sources] = append_interval( ...
                starts,ends,labels,sources,0,duration,"Rest", ...
                "f14 split baseline");
        elseif isV1
            require_tags(tags,12,session);
            [starts,ends,labels,sources] = append_pair( ...
                starts,ends,labels,sources,tags,1,2,"Rest","baseline");
            stressPairs = [3 4;5 6;7 8;9 10;11 12];
            for i = 1:size(stressPairs,1)
                [starts,ends,labels,sources] = append_pair( ...
                    starts,ends,labels,sources,tags,stressPairs(i,1), ...
                    stressPairs(i,2),"Stress","stress task");
            end
            [starts,ends,labels,sources] = append_rest_half( ...
                starts,ends,labels,sources,tags,4,5,C,"first rest");
            [starts,ends,labels,sources] = append_rest_half( ...
                starts,ends,labels,sources,tags,6,7,C,"second rest");
        else
            require_tags(tags,9,session);
            [starts,ends,labels,sources] = append_interval( ...
                starts,ends,labels,sources,0,tags(1),"Rest","baseline");
            stressPairs = [2 3;4 5;6 7;8 9];
            for i = 1:size(stressPairs,1)
                [starts,ends,labels,sources] = append_pair( ...
                    starts,ends,labels,sources,tags,stressPairs(i,1), ...
                    stressPairs(i,2),"Stress","stress task");
            end
            [starts,ends,labels,sources] = append_rest_half( ...
                starts,ends,labels,sources,tags,3,4,C,"first rest");
            [starts,ends,labels,sources] = append_rest_half( ...
                starts,ends,labels,sources,tags,7,8,C,"second rest");
        end

    case "AEROBIC"
        if isV1
            pairs = [2 3;3 4;4 5;5 6]; % 70, 75, 80, 85 rpm
        else
            pairs = [1 2;2 3;3 4;4 5]; % 70, 75, 80, 85 rpm
        end
        for i = 1:size(pairs,1)
            if pairs(i,2)<=numel(tags)
                [a,b] = middle_segment(tags(pairs(i,1)),tags(pairs(i,2)), ...
                    C.Data.ExerciseMiddleSegmentSeconds);
                [starts,ends,labels,sources] = append_interval( ...
                    starts,ends,labels,sources,a,b,"Aerobic", ...
                    "middle common-rpm block");
            end
        end

    case "ANAEROBIC"
        if subject=="S16" && strlength(part)>0
            pairs = [1 2;3 4];
        elseif isV1
            pairs = [1 2;3 4;5 6];
        else
            pairs = [2 3;4 5;6 7;8 9];
        end
        for i = 1:size(pairs,1)
            if pairs(i,2)<=numel(tags)
                [starts,ends,labels,sources] = append_pair( ...
                    starts,ends,labels,sources,tags,pairs(i,1), ...
                    pairs(i,2),"Anaerobic","maximum-power sprint");
            end
        end

    otherwise
        error('IMPCS:ProtocolScenario','Unknown scenario: %s.',scenario);
end

valid = isfinite(starts) & isfinite(ends) & ends>starts;
starts = starts(valid);
ends = ends(valid);
labels = labels(valid);
sources = sources(valid);

n = numel(starts);
P = table(repmat(subject,n,1),repmat(scenario,n,1), ...
    repmat(part,n,1),starts,ends,labels,sources, ...
    'VariableNames',{'SubjectID','Scenario','SessionPart', ...
    'StartOffsetSeconds','EndOffsetSeconds','StateLabel','ProtocolSource'});
P = sortrows(P,'StartOffsetSeconds');
end

function offsets = read_tag_offsets(path,sessionStart,C)
values = impcs.data.read_tags_cached(path,C);
offsets = values-sessionStart;
assert(all(isfinite(offsets)) && all(diff(offsets)>0), ...
    'IMPCS:TagTimes','Invalid or unordered tag times in %s.',path);
end

function duration = session_duration(signals)
names = ["ACC","BVP","EDA","TEMP","HR"];
last = NaN(numel(names),1);
for i = 1:numel(names)
    if signals.SensorValid.(names(i)) && ~isempty(signals.(names(i)).Time)
        signal = signals.(names(i));
        last(i) = signal.StartTime+signal.Time(end)-signals.SessionStart;
    end
end
duration = max(last,[],'omitnan');
assert(isfinite(duration) && duration>0, ...
    'IMPCS:SessionDuration','Could not determine session duration.');
end

function require_tags(tags,count,session)
assert(numel(tags)>=count,'IMPCS:InsufficientTags', ...
    'Expected at least %d tags for %s %s %s, found %d.',count, ...
    session.SubjectID,session.Scenario,session.SessionPart,numel(tags));
end

function [starts,ends,labels,sources] = append_pair( ...
        starts,ends,labels,sources,tags,i,j,label,source)
[starts,ends,labels,sources] = append_interval( ...
    starts,ends,labels,sources,tags(i),tags(j),label,source);
end

function [starts,ends,labels,sources] = append_rest_half( ...
        starts,ends,labels,sources,tags,i,j,C,source)
a = tags(i);
b = tags(j);
if C.Data.RestUseSecondHalf
    a = a+(b-a)/2;
end
[starts,ends,labels,sources] = append_interval( ...
    starts,ends,labels,sources,a,b,"Rest",source);
end

function [a,b] = middle_segment(segmentStart,segmentEnd,lengthSeconds)
available = segmentEnd-segmentStart;
assert(available>=lengthSeconds,'IMPCS:ShortOfficialSegment', ...
    'Official exercise block is shorter than %.1f seconds.',lengthSeconds);
center = (segmentStart+segmentEnd)/2;
a = center-lengthSeconds/2;
b = center+lengthSeconds/2;
end

function [starts,ends,labels,sources] = append_interval( ...
        starts,ends,labels,sources,a,b,label,source)
starts(end+1,1) = a;
ends(end+1,1) = b;
labels(end+1,1) = string(label);
sources(end+1,1) = string(source);
end
