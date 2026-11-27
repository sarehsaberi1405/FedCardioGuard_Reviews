function signals = apply_known_constraints(signals,session,C)
% Dataset-specific corrections documented by the dataset authors.
subject = upper(string(session.SubjectID));
scenario = upper(string(session.Scenario));

% S02 STRESS contains a repeated tail. Row numbers below are the documented
% CSV rows where repetition begins. Empatica fixed-rate files have two
% header rows, so the retained sample count is duplicateRow-3.
if subject=="S02" && scenario=="STRESS"
    signals.KnownConstraintFlag = true;
    signals.ConstraintNotes(end+1,1) = ...
        "S02 STRESS: documented repeated tail corrected";

    if C.Data.TruncateKnownDuplicates
        signals = truncate_before_csv_row(signals,"ACC",49545);
        signals = truncate_before_csv_row(signals,"BVP",99091);
        signals = truncate_before_csv_row(signals,"EDA",6195);
        signals = truncate_before_csv_row(signals,"TEMP",6195);

        % The exact repeat boundary is not documented for derived HR/IBI.
        % Masking is safer than retaining possibly duplicated observations.
        signals = invalidate_sensor(signals,"HR", ...
            "repeat_boundary_not_verified");
        signals = invalidate_sensor(signals,"IBI", ...
            "repeat_boundary_not_verified");
    end
end

% f07 STRESS retained the protective cover over PPG and temperature. Only
% ACC and EDA are documented as valid. HR and IBI are PPG-derived.
if subject=="F07" && scenario=="STRESS"
    signals.KnownConstraintFlag = true;
    signals.ConstraintNotes(end+1,1) = ...
        "f07 STRESS: only ACC and EDA are valid";
    if C.Data.MaskKnownInvalidSensors
        invalid = ["BVP","TEMP","HR","IBI"];
        for i = 1:numel(invalid)
            signals = invalidate_sensor(signals,invalid(i), ...
                "documented_invalid_sensor");
        end
    end
end

% Incomplete sessions are retained and labeled only over verified protocol
% intervals. Window coverage prevents extension beyond the recorded data.
incomplete = ...
    (subject=="S03" && scenario=="AEROBIC") || ...
    (subject=="S07" && scenario=="AEROBIC") || ...
    (subject=="S06" && scenario=="ANAEROBIC");

if incomplete
    signals.KnownConstraintFlag = true;
    signals.IncompleteProtocol = true;
    signals.ConstraintNotes(end+1,1) = ...
        "documented_incomplete_protocol_retained_to_last_valid sample";
    if ~C.Data.RetainIncompleteSessions
        error('IMPCS:IncompleteSessionDisabled', ...
            'Incomplete session disabled by configuration: %s %s.', ...
            session.SubjectID,session.Scenario);
    end
end

if session.IsSplitSession
    signals.KnownConstraintFlag = true;
    signals.ConstraintNotes(end+1,1) = ...
        "split recording normalized by participant ID and absolute time";
end
end

function signals = truncate_before_csv_row(signals,name,duplicateRow)
if ~signals.SensorValid.(name)
    return;
end
keepCount = duplicateRow-3;
n = size(signals.(name).Value,1);
if n < keepCount
    warning('IMPCS:DuplicateBoundaryBeyondFile', ...
        '%s has %d samples, below documented boundary %d.',name,n,keepCount);
    return;
end
signals.(name).Value = signals.(name).Value(1:keepCount,:);
signals.(name).Time = signals.(name).Time(1:keepCount,:);
signals.SensorStatus.(name) = "valid_truncated_duplicate";
end

function signals = invalidate_sensor(signals,name,status)
signals.(name).Time = zeros(0,1);
signals.(name).Value = zeros(0,1);
signals.SensorValid.(name) = false;
signals.SensorStatus.(name) = string(status);
end

