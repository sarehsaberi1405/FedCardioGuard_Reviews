function CFG = default_config(projectRoot)
%DEFAULT_CONFIG Return the complete default IMPCS configuration.
% This function is the single source used by the GUI. main.m remains
% available for script-based reproducibility.

if nargin < 1 || strlength(string(projectRoot)) == 0
    projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
end
projectRoot = char(projectRoot);

CFG.ExperimentName = "article_reference";
CFG.RandomSeed = 20260806;
CFG.FailOnWarning = 0;
CFG.ResumeExisting = 1;
CFG.ContinueOnError = 1;
CFG.SaveModels = 0;
CFG.SavePredictions = 1;
CFG.SaveIntermediateTables = 1;
CFG.Verbose = 1;

CFG.Data.RawRoot = fullfile(projectRoot,"data","raw");
CFG.Data.UseRawMATCache = 1;
CFG.Data.RawMATCacheFile = fullfile(projectRoot,"data","processed","raw_data_cache.mat");
CFG.Data.UseAutoFeatureCache = 1;
CFG.Data.FeatureCacheRoot = fullfile(projectRoot,"data","processed","scenario_feature_cache");
CFG.Data.ProcessedFeatureFile = fullfile(projectRoot,"data","processed","feature_table.mat");
CFG.Data.ProtocolFile = fullfile(projectRoot,"data","protocol","protocol_intervals.csv");
CFG.Data.ArticleWindowScheduleFile = fullfile(projectRoot,"data","protocol","article_window_schedule.csv");
CFG.Data.ProtocolMode = "article-schedule";
CFG.Data.ExpectedArticleWindows = 9370;
CFG.Data.UseOfficialFourStateSegments = 1;
CFG.Data.RestUseSecondHalf = 1;
CFG.Data.ExerciseMiddleSegmentSeconds = 60;
CFG.Data.UseExistingFeatureTable = 0;
CFG.Data.DownloadIfMissing = 0;
CFG.Data.DatasetURL = "https://physionet.org/content/wearable-device-dataset/get-zip/1.0.1/";
CFG.Data.ExpectedClasses = ["Rest","Stress","Aerobic","Anaerobic"];
CFG.Data.ApplyKnownConstraints = 1;
CFG.Data.TruncateKnownDuplicates = 1;
CFG.Data.MaskKnownInvalidSensors = 1;
CFG.Data.RetainIncompleteSessions = 1;
CFG.Data.StrictSplitProtocolParts = 1;
CFG.Data.MinimumValidCoreSensors = 2;
CFG.Data.AllowMissingOrEmptySignals = 1;
CFG.Data.ResolveDuplicateWindowIDs = 1;

CFG.Signal.UseRecordingStartTrim = 1;
CFG.Signal.RecordingStartSeconds = 0;
CFG.Signal.UseResampling = 0;
CFG.Signal.TargetHz.ACC = 32;
CFG.Signal.TargetHz.BVP = 64;
CFG.Signal.TargetHz.EDA = 4;
CFG.Signal.TargetHz.TEMP = 4;
CFG.Signal.TargetHz.HR = 1;
CFG.Signal.UseNoiseFiltering = 1;
CFG.Signal.Filter.ACC = "movmedian";
CFG.Signal.Filter.BVP = "bandpass";
CFG.Signal.Filter.EDA = "movmedian";
CFG.Signal.Filter.TEMP = "movmean";
CFG.Signal.Filter.HR = "movmedian";
CFG.Signal.FilterWindowSeconds = 1;
CFG.Signal.BVPBandHz = [0.5 8.0];
CFG.Signal.RemoveNonFinite = 1;
CFG.Signal.ClipOutliers = 0;
CFG.Signal.OutlierMAD = 6;

CFG.Window.UseWindowing = 1;
CFG.Window.LengthSeconds = 30;
CFG.Window.StepSeconds = 15;
CFG.Window.PreventUnexpectedOverlap = 1;
CFG.Window.AllowIntentionalOverlap = 1;
CFG.Window.MinimumCoverage = 0.80;
CFG.Window.DropBoundaryMixedLabels = 1;
CFG.Window.RemoveDevelopmentTestOverlap = 1;

CFG.Calibration.UseCalibration = 1;
CFG.Calibration.InitialRestWindows = 20; % strict target; 18 is a separate sensitivity run
CFG.Calibration.ManifestFile = fullfile(projectRoot,'data','protocol','verified_calibration_manifest.csv');
CFG.Calibration.RequireRestOnly = 1;
CFG.Calibration.ScaleMethod = "robust";
CFG.Calibration.MinimumWindows = 5;
CFG.Calibration.ColdStartIfInsufficient = 1;

CFG.Features.UseFeatureSelection = 0;
CFG.Features.SelectionPolicy = "mrmr";
CFG.Features.NumberSelected = 30;
CFG.Features.SelectionInsideTrainingOnly = 1;
CFG.Features.UseTemporalFeatures = 1;
CFG.Features.CausalHistoryWindows = [3 5];
CFG.Features.UseSensorQualityFeatures = 1;
CFG.Features.SensorFamilies = ["ACC","BVP","EDA","TEMP","HR","IBI"];

CFG.Model.Type = "RandomForest";
CFG.Model.NumTrees = 80;
CFG.Model.MinLeafSize = 5;
CFG.Model.MaxNumSplits = 100;
CFG.Model.Prior = "uniform";
CFG.Model.UseParallel = 1;
CFG.Model.Imputation = "training-median";
CFG.Model.Standardize = 0;

CFG.Evaluation.UseLOSO = 1;
CFG.Evaluation.UseNestedOOFFeedback = 1;
CFG.Evaluation.FeedbackSubjectFraction = 0.20;
CFG.Evaluation.ValidationSubjectFraction = 0.20;
CFG.Evaluation.BootstrapIterations = 5000;
CFG.Evaluation.RefinedFinalTest = 1;
CFG.Evaluation.RunSensorAblation = 1;
CFG.Evaluation.RunSHAP = 1;
CFG.Evaluation.SHAPQueriesPerFold = 8;
CFG.Evaluation.ExcludeFinalTestFromSHAP = 1;

CFG.Fusion.UseCollaborativeCore = 1;
CFG.Fusion.WeightFloor = 0.02;
CFG.Fusion.WeightCeiling = 0.98;
CFG.Fusion.DisagreementMetric = "L1";
CFG.P1R.UseP1R = 1;
CFG.P1R.Lambda = 1.0;
CFG.P1R.PriorEquivalentWindows = 10;
CFG.P1R.GroupByScenario = 1;
CFG.P1R.GroupByTransition = 1;

CFG.GRF.UseGRF = 1;
CFG.GRF.OutputBlend = 0.50;
CFG.GRF.SendThreshold = 0.50;
CFG.GRF.Aggregation = "weighted-mean";
CFG.GRF.Inputs = ["RiskProbability","Uncertainty","CoreDisagreement","PersonalDeviation","SensorRisk","SensorCaution"];
CFG.GRF.Centers = [0.60 0.50 0.35 0.50 0.50 0.50];
CFG.GRF.Sigmas = [0.20 0.20 0.20 0.25 0.25 0.25];
CFG.GRF.Weights = [0.30 0.20 0.15 0.15 0.10 0.10];
CFG.GRF.ClipOutput = 1;

CFG.P2S.UseP2S = 1;
CFG.P2S.StressSuspicionThreshold = 0.225;
CFG.P2S.AerobicPeriodicInterval = 12;
CFG.P2S.ProtectAnaerobic = 1;
CFG.P2S.ProtectColdStart = 1;
CFG.P2S.ProtectHighRiskPrediction = 1;
CFG.P2S.HighRiskClasses = ["Stress","Anaerobic"];
CFG.P2S.ContextRiskWeights = [0.30 0.20 0.15 0.10 0.10 0.05 0.05 0.05];
CFG.P2S.ContextThreshold.Normal = 0.70;
CFG.P2S.ContextThreshold.Elevated = 0.55;
CFG.P2S.ContextThreshold.PublicHealthEmergency = 0.35;

CFG.Policies.SendAll = 1;
CFG.Policies.FixedRiskThreshold = 1;
CFG.Policies.UncertaintyOnly = 1;
CFG.Policies.CoreDisagreement = 1;
CFG.Policies.RandomEqualBudget = 1;
CFG.Policies.GRFOnly = 1;
CFG.Policies.P2SWithoutGRF = 1;
CFG.Policies.P2SWithGRF = 1;
CFG.Policies.FixedRiskValue = 0.50;
CFG.Policies.UncertaintyValue = 0.40;
CFG.Policies.DisagreementValue = 0.50;
CFG.Policies.EqualBudgetReference = "P2-S with GRF";
CFG.Policies.RandomBudgetSeed = 314159;
CFG.Policies.ContextModes = ["Normal","Elevated","PublicHealthEmergency"];

CFG.Grid.Enable = 0;
CFG.Grid.WindowLengthSeconds = 30;
CFG.Grid.WindowStepSeconds = 15;
CFG.Grid.InitialRestWindows = 20;
CFG.Grid.UseNoiseFiltering = 1;
CFG.Grid.UseCalibration = 1;
CFG.Grid.UseFeatureSelection = 0;
CFG.Grid.UseGRF = 1;
CFG.Grid.GRFSendThreshold = 0.50;
CFG.Grid.GRFOutputBlend = 0.50;
CFG.Grid.P2SStressThreshold = 0.225;

CFG.Paths = localProjectPaths(projectRoot);
end


function P = localProjectPaths(root)
%LOCALPROJECTPATHS Avoid package dispatch for maximum MATLAB compatibility.
root = char(root);
P = struct();
P.Root = string(root);
P.Data = fullfile(root,'data');
P.Raw = fullfile(P.Data,'raw');
P.Interim = fullfile(P.Data,'interim');
P.Processed = fullfile(P.Data,'processed');
P.Outputs = fullfile(root,'outputs');
P.Experiments = fullfile(P.Outputs,'experiments');
P.Tables = fullfile(P.Outputs,'tables');
P.Figures = fullfile(P.Outputs,'figures');
fields = fieldnames(P);
for i = 1:numel(fields)
    if ~ismember(fields{i},{'Root','Data'}) && ~isfolder(P.(fields{i}))
        mkdir(P.(fields{i}));
    end
end
end
