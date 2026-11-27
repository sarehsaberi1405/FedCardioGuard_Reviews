function [T,profile,audit] = add_personal_features(T,C,calibrationMask,calibrationRows)
% Requires an independently verified mask; NEVER reads StateLabel.
if nargin<3 || isempty(calibrationMask)
    calibrationMask=false(height(T),1);
end
if ~islogical(calibrationMask) || numel(calibrationMask)~=height(T)
    error('IMPCS:CalibrationMask','Expected a logical calibration mask.');
end
baseNames=impcs.features.predictor_names(T,"general",C);
baseNames=setdiff(baseNames,["QualityCoverage","SensorRisk","SensorCaution"],'stable');
rest=find(calibrationMask);
external = nargin>=4 && ~isempty(calibrationRows);
if external
    requiredNames=string(baseNames);
    assert(all(ismember(requiredNames,string(calibrationRows.Properties.VariableNames))), ...
        'IMPCS:CalibrationFeatures','Calibration table lacks general predictors.');
    Xcal=calibrationRows{:,cellstr(baseNames)};
    ncal=height(calibrationRows);
else
    Xcal=T{rest,cellstr(baseNames)};
    ncal=numel(rest);
end
enough=ncal>=max(C.Calibration.MinimumWindows,C.Calibration.InitialRestWindows);
profile=struct('Available',false,'Names',baseNames,'Center',[],'Scale',[]);
if enough
    X=Xcal;
    if C.Calibration.ScaleMethod=="robust"
        center=median(X,1,'omitnan'); scale=iqr(X,1);
    else
        center=mean(X,1,'omitnan'); scale=std(X,0,1,'omitnan');
    end
    good=isfinite(center);
    if any(good)
        center(~good)=0; scale(~isfinite(scale)|scale==0)=1;
        profile=struct('Available',true,'Names',baseNames,'Center',center,'Scale',scale);
    end
end
if profile.Available
    X=T{:,cellstr(baseNames)}; Z=(X-profile.Center)./profile.Scale;
    for j=1:numel(baseNames)
        T.([char(baseNames(j)) '_PersonalZ'])=Z(:,j);
    end
    T.Global_Personal_Deviation=mean(abs(Z),2,'omitnan');
    thermal=find(startsWith(baseNames,"TEMP_"),1);
    if isempty(thermal), T.Thermal_Deviation=NaN(height(T),1);
    else, T.Thermal_Deviation=abs(Z(:,thermal)); end
        % Personal features are available only after calibration ends.
    if external
        calSource=calibrationRows;
    else
        calSource=T(calibrationMask,:);
    end
    assert(ismember('AbsoluteWindowEnd',calSource.Properties.VariableNames), ...
        'IMPCS:CalibrationEndMissing','Calibration rows need AbsoluteWindowEnd.');
    calStart=local_cal_time(calSource.AbsoluteWindowStart);
    calEnd=local_cal_time(calSource.AbsoluteWindowEnd);
    assert(all(~isnat(calStart) & ~isnat(calEnd) & calEnd>calStart), ...
        'IMPCS:CalibrationInvalidInterval','Invalid calibration interval.');
    lastCalibrationTime=max(calEnd);

    beforeCalibration = local_cal_time(T.AbsoluteWindowStart) < lastCalibrationTime;

    for j = 1:numel(baseNames)
       name = [char(baseNames(j)) '_PersonalZ'];
T{beforeCalibration,name} = NaN;
    end

    T.Global_Personal_Deviation(beforeCalibration) = NaN;
    T.Thermal_Deviation(beforeCalibration) = NaN;
    
else
    for j=1:numel(baseNames)
        T.([char(baseNames(j)) '_PersonalZ'])=NaN(height(T),1);
    end
    T.Global_Personal_Deviation=NaN(height(T),1);
    T.Thermal_Deviation=NaN(height(T),1);
end
audit=table(string(T.SubjectID(1)),profile.Available,ncal, ...
    'VariableNames',{'SubjectID','ProfileAvailable','RequestedRestWindows'});
end

function t=local_cal_time(x)
if isdatetime(x), t=x;
elseif isnumeric(x), t=datetime(x,'ConvertFrom','posixtime');
else, t=datetime(string(x),'InputFormat','yyyy-MM-dd HH:mm:ss'); end
if ~isempty(t.TimeZone), t.TimeZone=''; end
end
