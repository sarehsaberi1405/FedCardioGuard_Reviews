function rows = extract_session(signals,intervals,session,C)
rows = cell(0,1);
windowCounter = 0;
names = ["ACC","BVP","EDA","TEMP","HR","IBI"];
coreNames = ["ACC","BVP","EDA","TEMP","HR"];
isExactSchedule = all(ismember( ...
    ["WindowStart","WindowEnd","StateLabel"], ...
    string(intervals.Properties.VariableNames)));

coreValid = false(size(coreNames));
for i = 1:numel(coreNames)
    coreValid(i) = signals.SensorValid.(coreNames(i));
end

assert(sum(coreValid)>=C.Data.MinimumValidCoreSensors, ...
    'IMPCS:InsufficientValidSensors', ...
    'The session does not have enough valid core sensors.');

for q = 1:height(intervals)
    if isExactSchedule
        starts = intervals.WindowStart(q);
        windowEnds = intervals.WindowEnd(q);
    else
        a = intervals.StartOffsetSeconds(q);
        b = intervals.EndOffsetSeconds(q);
        assert(isfinite(a)&&isfinite(b)&&b>a, ...
            'IMPCS:ProtocolInterval','Invalid protocol interval.');
        starts = a:C.Window.StepSeconds:(b-C.Window.LengthSeconds);
        windowEnds = starts+C.Window.LengthSeconds;
    end
    for j = 1:numel(starts)
        windowCounter = windowCounter+1;
        w0 = starts(j);
        w1 = windowEnds(j);
        absolute0 = signals.SessionStart+w0;
        absolute1 = signals.SessionStart+w1;
        slices = struct;
        coverage = zeros(numel(names),1);

        for n = 1:numel(names)
            sig = signals.(names(n));
            if ~signals.SensorValid.(names(n)) || isempty(sig.Value)
                slices.(names(n)) = zeros(0,max(1,size(sig.Value,2)));
                coverage(n) = 0;
                continue;
            end

            absoluteTime = sig.StartTime+sig.Time;
            keep = absoluteTime>=absolute0 & absoluteTime<absolute1;
            slices.(names(n)) = sig.Value(keep,:);

            if names(n)=="IBI"
                coverage(n) = double(sum(keep)>=2);
            elseif isfinite(sig.SampleRate)
                expected = C.Window.LengthSeconds*sig.SampleRate;
                coverage(n) = min(1,sum(keep)/max(expected,1));
            end
        end

        validCoreCoverage = coverage(1:5);
        validCoreCoverage = validCoreCoverage(coreValid);
        observedCoverage = mean(validCoreCoverage,'omitnan');
        if isempty(validCoreCoverage) || ...
                observedCoverage<C.Window.MinimumCoverage
            continue;
        end

        r = impcs.features.window_features(slices);
        r.SubjectID = string(session.SubjectID);
        r.Scenario = string(session.Scenario);
        r.SessionPart = string(session.SessionPart);
        r.RawSubjectFolder = string(session.RawSubjectFolder);
        r.SessionKey = string(session.SessionKey);
        % Build the identifier from the physical recording and absolute
        % window time. The earlier per-session counter alone could collide
        % when duplicate/split source folders shared the same logical IDs.
        rawToken = regexprep(char(string(session.RawSubjectFolder)), ...
            '[^A-Za-z0-9]+','-');
        absoluteTick = round(double(absolute0)*1000); % millisecond key
        r.WindowID = string(sprintf('%s_%s_%s_%s_%013.0f_%05d', ...
            char(string(session.SubjectID)),char(string(session.Scenario)), ...
            char(string(session.SessionPart)),rawToken,absoluteTick,windowCounter));

        % Relative offsets are retained for protocol audit. Absolute times
        % provide the only safe ordering across split recording folders.
        r.WindowStart = w0;
        r.WindowEnd = w1;
        r.AbsoluteWindowStart = absolute0;
        r.AbsoluteWindowEnd = absolute1;
        r.StateLabel = string(intervals.StateLabel(q));

        validSensorFraction = signals.ValidSensorCount/numel(names);
        r.QualityCoverage = observedCoverage;
        r.ValidSensorFraction = validSensorFraction;
        r.ValidSensorCount = signals.ValidSensorCount;
        r.ValidCoreSensorCount = signals.ValidCoreSensorCount;
        r.SensorRisk = 1-observedCoverage*validSensorFraction;
        r.SensorCaution = double(observedCoverage<0.95 || ...
            signals.ValidSensorCount<numel(names));

        r.KnownConstraintFlag = double(signals.KnownConstraintFlag);
        r.IncompleteProtocol = double(signals.IncompleteProtocol);
        r.SplitSession = double(signals.SplitSession);
        r.InvalidSensorList = string(signals.InvalidSensorList);
        r.ConstraintNotes = strjoin(signals.ConstraintNotes," | ");
        rows{end+1,1} = r; %#ok<AGROW>
    end
end
end
