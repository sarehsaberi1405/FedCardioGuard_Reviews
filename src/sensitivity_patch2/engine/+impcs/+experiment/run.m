function Result = run(C)
rng(C.RandomSeed,'twister');
stamp = string(datetime('now','TimeZone','UTC','Format','yyyyMMdd_HHmmss'));
fingerprint = impcs.config_fingerprint(C);
experimentName = char(string(C.ExperimentName));
experimentRoot = char(string(C.Paths.Experiments));
if C.ResumeExisting
    existingPattern = ['*_' char(fingerprint)];
    existing=dir(fullfile(experimentRoot,existingPattern));
    for e=1:numel(existing)
        prior=fullfile(existing(e).folder,existing(e).name,'result.mat');
        if isfile(prior)
            loaded=load(prior,'Result'); Result=loaded.Result;
            fprintf('Reused completed experiment: %s\n',Result.ExperimentID);
            return;
        end
    end
end
experimentID = sprintf('%03d_%s_%s_%s',C.ExperimentIndex, ...
    matlab.lang.makeValidName(experimentName),char(stamp),char(fingerprint));
experimentDir = fullfile(experimentRoot,experimentID);
if ~isfolder(experimentDir), mkdir(experimentDir); end
logFile = fullfile(experimentDir,'execution.log');
diary(logFile); cleanupDiary = onCleanup(@() diary('off')); %#ok<NASGU>
fprintf('\nExperiment %d/%d: %s\n',C.ExperimentIndex,C.NumberOfExperiments,experimentID);

Result = struct;
Result.SchemaVersion = "1.0.0";
Result.ExperimentID = string(experimentID);
Result.Config = C;
Result.Environment = impcs.environment_info;
Result.Status = "running";
Result.StartedUTC = stamp;
try
    FeatureTable = impcs.data.prepare(C);
    Result.DataSummary = impcs.data.summarize(FeatureTable,C);
    [Predictions,FoldAudit,SelectedFeatures] = impcs.models.run_loso(FeatureTable,C);
    Result.FoldAudit = FoldAudit;
    Result.SelectedFeatures = SelectedFeatures;
    [PolicyDecisions,PolicyMetrics,GRFDiagnostics] = ...
        impcs.policy.run_all(Predictions,C);
    Result.CoreMetrics = impcs.evaluation.core_metrics(Predictions,C);
    Result.PolicyMetrics = PolicyMetrics;
    Result.GRFDiagnostics = GRFDiagnostics;
    Result.CalibrationAudit = impcs.evaluation.calibration_audit(FoldAudit,C);
    Result.ConfidenceIntervals = impcs.evaluation.bootstrap_subjects( ...
        Predictions,PolicyDecisions,C);
    if C.Evaluation.RunSensorAblation
        Result.SensorAblation = impcs.evaluation.sensor_ablation(FeatureTable,C);
    else
        Result.SensorAblation = table;
    end
    if C.Evaluation.RunSHAP
        Result.SHAPResults = impcs.explain.run_development_shap(FeatureTable,C);
    else
        Result.SHAPResults = table;
    end
    if C.SavePredictions
        Result.Predictions = Predictions;
        Result.PolicyDecisions = PolicyDecisions;
    end
    Result.Status = "completed";
    Result.CompletedUTC = string(datetime('now','TimeZone','UTC', ...
        'Format','yyyyMMdd_HHmmss'));
    impcs.output.save_result(Result,experimentDir,C);
    fprintf('Saved: %s\n',fullfile(experimentDir,'result.mat'));
catch ME
    Result.Status = "failed";
    Result.ErrorIdentifier = string(ME.identifier);
    Result.ErrorMessage = string(ME.message);
    Result.ErrorReport = string(getReport(ME,'extended','hyperlinks','off'));
    save(fullfile(experimentDir,'failed_result.mat'),'Result','-v7.3');
    fprintf(2,'%s\n',Result.ErrorReport);
    rethrow(ME);
end
end
