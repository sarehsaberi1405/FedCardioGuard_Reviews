function T = validate_feature_table(T,C)
assert(istable(T),'IMPCS:FeatureType','FeatureTable must be a MATLAB table.');
aliases = {
    'Subject_ID','SubjectID'; 'Person_ID','SubjectID'; 'Scenario_Name','Scenario';
    'Window_ID','WindowID'; 'Window_Start','WindowStart'; 'Window_End','WindowEnd';
    'State_Label','StateLabel'; 'sensorRisk','SensorRisk';
    'sensorCaution','SensorCaution'; 'Global_Personal_Deviation','Global_Personal_Deviation'};
for i=1:size(aliases,1)
    if ismember(aliases{i,1},T.Properties.VariableNames) && ...
            ~ismember(aliases{i,2},T.Properties.VariableNames)
        aliasIndex=find(strcmp(T.Properties.VariableNames,aliases{i,1}),1);
        T.Properties.VariableNames{aliasIndex}=aliases{i,2};
    end
end
required = ["SubjectID","Scenario","WindowID","WindowStart", ...
    "WindowEnd","StateLabel"];
missing = setdiff(required,string(T.Properties.VariableNames));
assert(isempty(missing),'IMPCS:FeatureColumns','Missing columns: %s',strjoin(missing,', '));
T.SubjectID = string(T.SubjectID);
T.Scenario = string(T.Scenario);
T.StateLabel = categorical(string(T.StateLabel),C.Data.ExpectedClasses,'Ordinal',false);
assert(~any(isundefined(T.StateLabel)),'IMPCS:UnknownClass','Unknown state label found.');
assert(numel(unique(T.SubjectID)) >= 2,'IMPCS:TooFewSubjects','LOSO needs at least two subjects.');
assert(all(T.WindowEnd > T.WindowStart),'IMPCS:WindowOrder','Invalid window timestamps.');
if ~ismember('SensorRisk',T.Properties.VariableNames)
    T.SensorRisk=zeros(height(T),1);
end
if ~ismember('SensorCaution',T.Properties.VariableNames)
    T.SensorCaution=zeros(height(T),1);
end
if ~ismember('SessionPart',T.Properties.VariableNames)
    T.SessionPart=repmat("",height(T),1);
end
if ~ismember('AbsoluteWindowStart',T.Properties.VariableNames)
    T.AbsoluteWindowStart=T.WindowStart;
    T.AbsoluteWindowEnd=T.WindowEnd;
end
T.WindowID=string(T.WindowID);
T.SessionPart=string(T.SessionPart);
assert(all(T.AbsoluteWindowEnd>T.AbsoluteWindowStart), ...
    'IMPCS:AbsoluteWindowOrder','Invalid absolute window timestamps.');
idVars = impcs.features.identifier_variables(T);
predictorNames = setdiff(string(T.Properties.VariableNames),idVars,'stable');
numericMask = varfun(@isnumeric,T(:,cellstr(predictorNames)),'OutputFormat','uniform');
assert(any(numericMask),'IMPCS:NoPredictors','No numeric predictors found.');
end
