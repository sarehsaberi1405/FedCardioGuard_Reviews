function [cacheFile,key] = loso_cache_file(C)
%LOSO_CACHE_FILE Fingerprint only inputs that affect LOSO core.
Spec=struct;
try
    [~,featureKey]=impcs.data.feature_cache_file(C);
catch
    featureKey="feature-key-unavailable";
end
Spec.FeatureKey=featureKey;
Spec.Calibration=C.Calibration;
Spec.Features=C.Features;
Spec.Model=C.Model;
% Keep UseParallel in the fingerprint for conservative reproducibility.
Spec.Evaluation=struct;
fields={'UseNestedOOFFeedback','FeedbackSubjectFraction','RefinedFinalTest'};
for i=1:numel(fields)
    if isfield(C.Evaluation,fields{i})
        Spec.Evaluation.(fields{i})=C.Evaluation.(fields{i});
    end
end
Spec.Fusion=C.Fusion;
Spec.P1R=C.P1R;
Spec.ExpectedClasses=C.Data.ExpectedClasses;
Spec.RandomSeed=C.RandomSeed;
key=impcs.config_fingerprint(Spec);
root=fullfile(char(string(C.Paths.Processed)),'loso_cache');
if ~isfolder(root), mkdir(root); end
cacheFile=fullfile(root,['loso_' char(key) '.mat']);
end
