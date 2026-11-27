function names = predictor_names(T,mode,C)
allNames=string(T.Properties.VariableNames);
names=setdiff(allNames,impcs.features.identifier_variables(T),'stable');
isNum=varfun(@isnumeric,T(:,cellstr(names)),'OutputFormat','uniform');
names=names(isNum);
if mode=="general"
    names=names(~contains(names,["Personal","DeviationZ","BaselineZ"]));
    % Thermal_Deviation is computed from the subject's Rest baseline.
    % It must NEVER be an input to the population-only General Core.
    names=names(~ismember(names,["Thermal_Deviation","Global_Personal_Deviation"]));
elseif mode=="personal"
    % Personal core may use absolute and personalized features.
else
    error('IMPCS:PredictorMode','Unknown predictor mode.');
end
if ~C.Features.UseSensorQualityFeatures
    names=names(~(startsWith(names,"SensorRisk") | ...
        startsWith(names,"SensorCaution") | ...
        contains(names,"QualityCoverage")));
end
end

