function [Tout,calibrationMask,audit] = personalize_groups(T,C,Cal)
% Apply subject-specific profiles from external, protocol-authorized Rest rows.
% Calibration rows are never added to the labelled training/evaluation table.
% Predictions before the final calibration window remain cold-start; later
% predictions may use the profile. Main-table windows overlapping selected
% calibration windows are marked for exclusion by run_loso.
if ~ismember('AbsoluteWindowStart',T.Properties.VariableNames)
    error('IMPCS:CalibrationTime','AbsoluteWindowStart required.');
end
if nargin<3, Cal=table(); end
if C.Calibration.UseCalibration && isempty(Cal)
    warning('IMPCS:CalibrationColdStart', ...
        'No extracted protocol-authorized Rest windows; using general cold-start model.');
end
subjects=unique(string(T.SubjectID),'stable');
parts=cell(numel(subjects),1); masks=cell(numel(subjects),1);
auditParts=cell(numel(subjects),1);
for k=1:numel(subjects)
    sid=subjects(k); part=T(string(T.SubjectID)==sid,:);
    [~,ord]=sort(localTime(part.AbsoluteWindowStart)); part=part(ord,:);
    mask=false(height(part),1); available=false; used=0;
    ext=table();
    if C.Calibration.UseCalibration && ~isempty(Cal)
        ext=Cal(string(Cal.SubjectID)==sid,:);
        if ~isempty(ext)
            [~,eo]=sort(localTime(ext.AbsoluteWindowStart)); ext=ext(eo,:);
            N=C.Calibration.InitialRestWindows;
            tt=localTime(ext.AbsoluteWindowStart);
            if height(ext)>=N && numel(unique(tt))>=N
                ext=ext(1:N,:);
                [part,profile,~]=impcs.features.add_personal_features( ...
                    part,C,false(height(part),1),ext);
                available=profile.Available;
                if available
                    used=N;
                    calStart=localTime(ext.AbsoluteWindowStart);
                    if ismember('AbsoluteWindowEnd',ext.Properties.VariableNames)
                        calEnd=localTime(ext.AbsoluteWindowEnd);
                    else
                        calEnd=calStart+seconds(C.Window.LengthSeconds);
                    end
                    predStart=localTime(part.AbsoluteWindowStart);
                    if ismember('AbsoluteWindowEnd',part.Properties.VariableNames)
                        predEnd=localTime(part.AbsoluteWindowEnd);
                    else
                        predEnd=predStart+seconds(C.Window.LengthSeconds);
                    end
                    % Exclude any labelled row overlapping an actual calibration row.
                    for q=1:numel(calStart)
                        mask=mask | (predStart<calEnd(q) & predEnd>calStart(q));
                    end
                end
            end
        end
    end
    if ~available
        [part,~,~]=impcs.features.add_personal_features( ...
            part,C,false(height(part),1));
        used=0; mask(:)=false;
    end
    usableRows=0;
    if ismember('Global_Personal_Deviation',part.Properties.VariableNames)
        usableRows=sum(isfinite(part.Global_Personal_Deviation));
    end
    parts{k}=part; masks{k}=mask;
    auditParts{k}=table(sid,available,used,sum(mask),usableRows, ...
        'VariableNames',{'SubjectID','ProfileAvailable','RequestedRestWindows', ...
        'OverlappingMainRows','PersonalizedPredictionRows'});
end
Tout=vertcat(parts{:}); calibrationMask=vertcat(masks{:}); audit=vertcat(auditParts{:});
end
function t=localTime(x)
if isdatetime(x), t=x;
elseif isnumeric(x), t=datetime(x,'ConvertFrom','posixtime','TimeZone','UTC');
else, t=datetime(string(x),'InputFormat','yyyy-MM-dd HH:mm:ss','TimeZone','UTC'); end
if isempty(t.TimeZone), t.TimeZone='UTC'; end
end
