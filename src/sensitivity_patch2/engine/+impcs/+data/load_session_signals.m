function signals = load_session_signals(folder,session,C)
names = ["ACC","BVP","EDA","TEMP","HR","IBI"];
signals = struct;
signals.SensorValid = struct;
signals.SensorStatus = struct;

% Missing, empty, or unreadable sensor files are treated as unavailable
% sensors when this option is enabled. The raw dataset is never modified.
allowUnavailable = true;
if isfield(C.Data,'AllowMissingOrEmptySignals')
    allowUnavailable = logical(C.Data.AllowMissingOrEmptySignals);
end

for i = 1:numel(names)
    name = names(i);
    path = fullfile(folder,name+".csv");

    if ~isfile(path)
        if ~allowUnavailable
            error('IMPCS:MissingSignal','Missing signal file: %s',path);
        end
        signals.(name) = empty_signal;
        signals.SensorValid.(name) = false;
        signals.SensorStatus.(name) = "missing_file";
        continue;
    end

    info = dir(path);
    if isempty(info) || info.bytes==0
        if ~allowUnavailable
            error('IMPCS:EmptySignal','Empty signal: %s',path);
        end
        signals.(name) = empty_signal;
        signals.SensorValid.(name) = false;
        signals.SensorStatus.(name) = "empty_file";
        warning('IMPCS:UnavailableSensor', ...
            'Treating empty sensor as unavailable: %s',path);
        continue;
    end

    try
        sig = impcs.data.read_empatica_cached(path,name,C);
        if isempty(sig.Value) || ~isfinite(sig.StartTime)
            error('IMPCS:NoUsableSamples', ...
                'Signal has no usable samples: %s',path);
        end
        signals.(name) = sig;
        signals.SensorValid.(name) = true;
        signals.SensorStatus.(name) = "valid";
    catch ME
        % Explicit allowlist: unknown IMPCS failures are not sensor dropouts.
        recoverableIds = ["IMPCS:SignalOpen","IMPCS:EmptySignal", ...
            "IMPCS:SampleRate","IMPCS:StartTime", ...
            "IMPCS:NoUsableSamples"];
        recoverable = any(string(ME.identifier)==recoverableIds);
        if ~allowUnavailable || ~recoverable
            rethrow(ME);
        end
        signals.(name) = empty_signal;
        signals.SensorValid.(name) = false;
        signals.SensorStatus.(name) = "invalid_or_unreadable";
        warning('IMPCS:UnavailableSensor', ...
            'Treating unusable sensor as unavailable (%s): %s', ...
            name,ME.message);
    end
end

signals.ConstraintNotes = strings(0,1);
signals.KnownConstraintFlag = false;
signals.IncompleteProtocol = false;
signals.SplitSession = logical(session.IsSplitSession);

if C.Data.ApplyKnownConstraints
    signals = impcs.data.apply_known_constraints(signals,session,C);
end

% Preprocessing is intentionally outside read-error catch: causality failures are fatal.
for i = 1:numel(names)
    if signals.SensorValid.(names(i))
        signals.(names(i)) = impcs.preprocess.condition_signal( ...
            signals.(names(i)),names(i),C);
        if isempty(signals.(names(i)).Value)
            signals.SensorValid.(names(i)) = false;
            signals.SensorStatus.(names(i)) = "empty_after_preprocessing";
        end
    end
end

starts = NaN(numel(names),1);
for i = 1:numel(names)
    if signals.SensorValid.(names(i)) && ...
            isfinite(signals.(names(i)).StartTime)
        starts(i) = signals.(names(i)).StartTime;
    end
end
assert(any(isfinite(starts)),'IMPCS:NoValidSensor', ...
    'No valid sensor remains for %s %s %s.',session.SubjectID, ...
    session.Scenario,session.SessionPart);

% Article offsets are relative to the physical fixed-rate recording.
% Event-derived IBI may have an anomalously early header (F04/AEROBIC).
% Keep IBI as a feature source but exclude it from the core-session origin.
coreStarts = starts(1:5);
assert(any(isfinite(coreStarts)),'IMPCS:NoValidCoreSensor', ...
    'No valid core sensor remains for %s %s %s.',session.SubjectID, ...
    session.Scenario,session.SessionPart);
signals.SessionStart = min(coreStarts(isfinite(coreStarts)));
coreNames = ["ACC","BVP","EDA","TEMP","HR"];
coreValid = false(size(coreNames));
for i = 1:numel(coreNames)
    coreValid(i) = signals.SensorValid.(coreNames(i));
end
signals.ValidCoreSensorCount = sum(coreValid);
allValid = false(size(names));
for i = 1:numel(names)
    allValid(i) = signals.SensorValid.(names(i));
end
signals.ValidSensorCount = sum(allValid);

invalid = strings(0,1);
for i = 1:numel(names)
    if ~signals.SensorValid.(names(i))
        invalid(end+1,1) = names(i); %#ok<AGROW>
    end
end
signals.InvalidSensorList = strjoin(invalid,"|");
end

function signal = empty_signal
signal = struct('Time',zeros(0,1),'Value',zeros(0,1), ...
    'StartTime',NaN,'SampleRate',NaN);
end
