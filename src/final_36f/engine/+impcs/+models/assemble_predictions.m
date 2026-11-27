function T=assemble_predictions(source,classes,pP,pG,pC,pR,wG,wR,d,u,cold,fold)
%ASSEMBLE_PREDICTIONS Build a row-aligned prediction table.
% All prediction outputs are normalised to column-oriented table variables.

n=height(source);
classes=string(classes(:));

validateProbabilityMatrix(pP,n,numel(classes),'Personal');
validateProbabilityMatrix(pG,n,numel(classes),'General');
validateProbabilityMatrix(pC,n,numel(classes),'Collaborative');
validateProbabilityMatrix(pR,n,numel(classes),'P1R');

wG=asColumn(wG,n,'GeneralWeightFrozen');
wR=asColumn(wR,n,'GeneralWeightP1R');
d=asColumn(d,n,'CoreDisagreement');
u=asColumn(u,n,'P1RUtility');
cold=logical(asColumn(cold,n,'ColdStart'));

T=source(:,intersect({'SubjectID','Scenario','SessionPart','RawSubjectFolder', ...
    'SessionKey','WindowID','WindowStart','WindowEnd','AbsoluteWindowStart', ...
    'AbsoluteWindowEnd','StateLabel','Global_Personal_Deviation','SensorRisk', ...
    'SensorCaution','KnownConstraintFlag','IncompleteProtocol','SplitSession', ...
    'InvalidSensorList','ConstraintNotes'}, ...
    source.Properties.VariableNames,'stable'));

prefixes=["Personal","General","Collaborative","P1R"];
arrays={pP,pG,pC,pR};
for a=1:numel(arrays)
    for k=1:numel(classes)
        variableName=char(prefixes(a)+"_P_"+classes(k));
        T.(variableName)=arrays{a}(:,k);
    end
end

[T.PersonalPrediction,T.PersonalConfidence]=pred(pP,classes);
[T.GeneralPrediction,T.GeneralConfidence]=pred(pG,classes);
[T.CollaborativePrediction,T.CollaborativeConfidence]=pred(pC,classes);
[T.P1RPrediction,T.P1RConfidence]=pred(pR,classes);

T.PersonalUncertainty=1-T.PersonalConfidence;
T.GeneralUncertainty=1-T.GeneralConfidence;
T.P1RUncertainty=1-T.P1RConfidence;
T.GeneralWeightFrozen=wG;
T.GeneralWeightP1R=wR;
T.CoreDisagreement=d;
T.P1RUtility=u;
T.ColdStart=cold;
T.Fold=repmat(fold,n,1);
end

function [label,confidence]=pred(P,classes)
% max returns column vectors for an N-by-K probability matrix. Explicitly
% reshape the indexed class names because MATLAB preserves the orientation
% of CLASSES during indexed selection in some releases.
[confidence,index]=max(P,[],2);
confidence=confidence(:);
index=index(:);
selected=classes(index);
selected=selected(:);
label=categorical(selected,classes);
label=label(:);
end

function validateProbabilityMatrix(P,n,k,name)
assert(isnumeric(P) && ismatrix(P), ...
    'IMPCS:InvalidPredictionMatrix','%s probabilities must be a numeric matrix.',name);
assert(size(P,1)==n, ...
    'IMPCS:PredictionRowMismatch', ...
    '%s probability rows (%d) do not match source table rows (%d).', ...
    name,size(P,1),n);
assert(size(P,2)==k, ...
    'IMPCS:PredictionClassMismatch', ...
    '%s probability columns (%d) do not match expected classes (%d).', ...
    name,size(P,2),k);
end

function x=asColumn(x,n,name)
x=x(:);
assert(numel(x)==n, ...
    'IMPCS:PredictionMetadataRowMismatch', ...
    '%s length (%d) does not match source table rows (%d).',name,numel(x),n);
end
