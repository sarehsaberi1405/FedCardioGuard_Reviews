function RUN_IMPCS_36F_ALL
% IMPCS 36-fold reproducibility and reviewer evidence package (MATLAB R2021a)
% Executed by typing: RUN_IMPCS_36F_ALL
% No edits to original +impcs project. All code overrides live in engine/.
% No raw preprocessing; uses last independently rebuilt 9370-row feature table.
clc;
projectRoot='G:\IMPCS_Calibration_Test'; % EDIT ONLY IF PROJECT MOVED
packRoot=fileparts(mfilename('fullpath'));
engineRoot=fullfile(packRoot,'engine');
assert(isfolder(projectRoot),'IMPCS:MissingProjectRoot');
assert(isfolder(fullfile(engineRoot,'+impcs')),'IMPCS:MissingEngine');
addpath(projectRoot,'-end');
addpath(packRoot,'-begin');
addpath(engineRoot,'-begin');
resolved=which('impcs.models.run_loso');
assert(contains(lower(resolved),lower(engineRoot)), ...
    'IMPCS:WrongEngine','Patched isolated engine NOT selected: %s',resolved);
% Fresh output root, never touch v3_2_isolated_outputs or legacy outputs.
outRoot=fullfile(projectRoot,'impcs_36f_reviewer_outputs');
checkpoint=fullfile(outRoot,'checkpoints');
deliver=fullfile(outRoot,'TO_SEND');
ensure_dir(outRoot);ensure_dir(checkpoint);ensure_dir(deliver);
primaryCheckpoint=fullfile(checkpoint,'primary');ensure_dir(primaryCheckpoint);
% Prevent mixing a prior run with different configuration or input code.
protocolID='IMPCS_36F_REVIEWER_V1_SCENARIO_FREE_HISTORY_S02_IN_PRIMARY';
lockFile=fullfile(outRoot,'protocol_id.txt');
if isfile(lockFile)
    recorded=strtrim(fileread(lockFile));
    assert(strcmp(recorded,protocolID),'IMPCS:ProtocolMismatch', ...
        'Output folder belongs to a different protocol. Archive it first.');
else
    fid=fopen(lockFile,'w');assert(fid>0);fprintf(fid,'%s\n',protocolID);fclose(fid);
end
% Fixed, audited feature table: same upstream source as final 35-fold run.
featurePath=fullfile(projectRoot,'v3_2_isolated_outputs','processed','feature_table.mat');
manifest=fullfile(projectRoot,'data','protocol', ...
    'verified_calibration_manifest_f14_baseline_recovered_v1.csv');
assert(isfile(featurePath) && isfile(manifest), ...
    'IMPCS:MissingInput','Required saved feature table or manifest missing.');
S=load(featurePath,'FeatureTable');
assert(isfield(S,'FeatureTable') && istable(S.FeatureTable), ...
    'IMPCS:BadFeatureTable');
T=S.FeatureTable;clear S;
assert(height(T)==9370,'IMPCS:UnexpectedFeatures','Expected original 9370 rows.');
ids=string(T.SubjectID);assert(numel(unique(ids))==36 && sum(ids=="S02")==167, ...
    'IMPCS:InvalidCohort','Require 36 subjects including 167 S02 rows.');
assert(height(unique(T(:,{'WindowID'}),'rows'))==height(T), ...
    'IMPCS:DuplicateWindowID');
C=impcs.config.default_config(projectRoot);
C.ExperimentName="36f_s02_restored_emergency_grf";
C.RandomSeed=20260806;
C.ResumeExisting=0;
C.SavePredictions=1;
C.Data.UseExistingFeatureTable=1;
C.Data.ProcessedFeatureFile=featurePath;
C.Data.UseRawMATCache=0;
C.Data.UseAutoFeatureCache=0;
C.Data.DownloadIfMissing=0;
% Match the actual v3_2 independent feature-table preprocessing configuration
% when extracting external Rest calibration from raw sessions.
C.Signal.Filter.BVP="none";
C.Signal.ClipOutliers=0;
C.Signal.UseResampling=0;
C.Data.AllowMissingOrEmptySignals=1;
C.Calibration.UseCalibration=1;
C.Calibration.ManifestFile=manifest;
C.Calibration.EnableDebugLog=false;
C.Features.UseFeatureSelection=0; % fail-closed inner OOF provenance
C.Features.UseTemporalFeatures=1;
C.Features.UseSensorQualityFeatures=1;
C.Fusion.UseCollaborativeCore=1;
C.P1R.UseP1R=1;
C.P1R.GroupByScenario=0;
C.P1R.GroupByTransition=1;
C.Evaluation.UseNestedOOFFeedback=1;
C.Evaluation.RefinedFinalTest=1;
C.Window.RemoveDevelopmentTestOverlap=1;
C.Evaluation.RunSHAP=0;
C.Evaluation.RunSensorAblation=0;
C.Model.UseParallel=0; % deterministic, robust local execution
C.GRF.UseGRF=1; % enables scoring; primary blending ONLY in Emergency
C.Paths.Outputs=string(outRoot);
C.Paths.Interim=string(fullfile(outRoot,'interim'));
C.Paths.Processed=string(fullfile(outRoot,'processed'));
C.Paths.Tables=string(deliver);
C.Paths.Experiments=string(fullfile(outRoot,'experiments'));
C.Paths.Figures=string(fullfile(outRoot,'figures'));
for f=string(fieldnames(C.Paths))'
    x=C.Paths.(char(f));
    if ischar(x)||isstring(x)
        if startsWith(lower(string(x)),lower(string(outRoot)))
            ensure_dir(char(x));
        end
    end
end
C.OneShot.FoldCacheDir=primaryCheckpoint;
C.OneShot.ProtocolID=protocolID;
% Full ablations train fresh RFs; do NOT alter the fixed primary predictions.
% Set false before first run only if omitting full expensive training arms.
RUN_FULL_ABLATIONS=true;
assert(C.Features.UseFeatureSelection==0);
impcs.config.validate(C);
validate_engine_temporal(C);
% Re-run independently controlled 36-fold LOSO including S02 as outer test.
primaryFile=fullfile(outRoot,'primary_36f_complete.mat');
if isfile(primaryFile)
    L=load(primaryFile,'Predictions','FoldAudit','SelectedFeatureTable');
    P=L.Predictions; F=L.FoldAudit; Features=L.SelectedFeatureTable;
else
    fprintf('\n=== PRIMARY 36-fold LOSO, including S02 ===\n');
    [P,F,Features]=impcs.models.run_loso(T,C);
    assert(numel(unique(P.Fold))==36 && ...
        numel(unique(string(P.SubjectID)))==36 && ...
        any(string(P.SubjectID)=="S02"), 'IMPCS:36FoldFailed');
    Predictions=P; FoldAudit=F; SelectedFeatureTable=Features; %#ok<NASGU>
    save(primaryFile,'Predictions','FoldAudit','SelectedFeatureTable','C', ...
        'featurePath','manifest','protocolID','-v7.3');
end
assert(numel(unique(P.Fold))==36 && any(string(P.SubjectID)=="S02"));
assert(sum(string(F.HeldSubject)=="S02")==1);
assert(height(F)==36 && sum(F.FinalTestRows)==height(P));
% Strictly no labels or scenario identifiers among selected predictors.
for forbidden=["StateLabel","Scenario","SubjectID","Fold","SessionKey"]
    assert(~any(string(Features.Feature)==forbidden), ...
        'IMPCS:ForbiddenPredictor','Forbidden predictor: %s',forbidden);
end
save(fullfile(deliver,'PRIMARY_PREDICTIONS_36F.mat'),'P','F','C','-v7.3');
writetable(F,fullfile(deliver,'fold_audit_36f.csv'));
writetable(P,fullfile(deliver,'heldout_predictions_all_36f.csv'));
subjectSummary=table;
subjectSummary.SubjectID=string(F.HeldSubject);
subjectSummary.FinalTestRows=F.FinalTestRows;
subjectSummary.HasPersonalRestProfile=logical(F.PersonalProfileAvailable);
subjectSummary.ColdStartRows=zeros(height(F),1);
for si=1:height(F)
    subj=subjectSummary.SubjectID(si);
    ix=string(P.SubjectID)==subj;
    subjectSummary.ColdStartRows(si)=sum(P.ColdStart(ix));
end
writetable(subjectSummary,fullfile(deliver,'subject_calibration_coldstart_audit.csv'));
writetable(Features,fullfile(deliver,'selected_features_by_fold.csv'));
core=impcs.evaluation.core_metrics(P,C);
writetable(core,fullfile(deliver,'classification_core_metrics.csv'));
S02=P(string(P.SubjectID)=="S02",:);
assert(height(S02)==167,'IMPCS:S02PredictionCount');
writetable(impcs.evaluation.core_metrics(S02,C), ...
    fullfile(deliver,'S02_in_main_fold_metrics.csv'));
% Full core and policy analytics on aligned predictions.
[D,M,PolicyAudit]=impcs_oneshot_policy(P,C);
writetable(M,fullfile(deliver,'policy_metrics_context_36f.csv'));
writetable(D,fullfile(deliver,'policy_decisions_all_context_36f.csv'));
writetable(PolicyAudit,fullfile(deliver,'policy_invariance_audit.csv'));
writetable(impcs_oneshot_random_sweep(P,C), ...
    fullfile(deliver,'random_equal_budget_100_seeds.csv'));
writetable(impcs_oneshot_probability_calibration(P,C), ...
    fullfile(deliver,'reliability_bins_ECE_inputs.csv'));
[boot,perFold,perClass]=impcs_oneshot_statistics(P,D,C);
writetable(boot,fullfile(deliver,'paired_subject_bootstrap_95ci.csv'));
writetable(perFold,fullfile(deliver,'per_fold_core_metrics.csv'));
writetable(perClass,fullfile(deliver,'per_class_precision_recall_f1.csv'));
writetable(impcs_oneshot_confusion(P,C), ...
    fullfile(deliver,'confusion_matrices_36f.csv'));
try
    impcs_oneshot_figures(core,M,deliver);
catch figErr
    fid=fopen(fullfile(deliver,'figure_generation_warning.txt'),'w');
    if fid>0,fprintf(fid,'%s\n',getReport(figErr,'extended'));fclose(fid);end
    warning('IMPCS:FiguresNotGenerated','Figures failed, CSV outputs remain valid.');
end
% Explicit ablation of collaborative versus P1R predictions:
% no further training, exact same held-out subjects/windows.
write_core_ablations(core,deliver);
% Context mode and GRF change: primary EmergencyOnly == AlwaysOff in
% Normal/Elevated, == AlwaysOn in PublicHealthEmergency by construction.
write_context_interactions(M,deliver);
% Full independent one-factor retraining. Each arm checkpoints every fold.
if RUN_FULL_ABLATIONS
    fprintf('\n=== FULL RETRAINED SINGLE-FACTOR ABLATIONS ===\n');
    ablationNames=["NoCalibration","NoTemporal","NoQuality", ...
        "Remove_ACC","Remove_BVP","Remove_EDA","Remove_TEMP", ...
        "Remove_HR","Remove_IBI"];
    A=cell(numel(ablationNames),1);
    for j=1:numel(ablationNames)
        label=ablationNames(j);
        cacheFolder=fullfile(checkpoint,char(label));ensure_dir(cacheFolder);
        matName=fullfile(outRoot,['ablation_' char(label) '.mat']);
        if isfile(matName)
            L=load(matName,'AblationMetric'); A{j}=L.AblationMetric;
            continue;
        end
        fprintf('\nAblation %d/%d: %s\n',j,numel(ablationNames),label);
        B=C; X=T;
        B.OneShot.FoldCacheDir=cacheFolder;
        switch label
            case "NoCalibration", B.Calibration.UseCalibration=0;
            case "NoTemporal", B.Features.UseTemporalFeatures=0;
            case "NoQuality", B.Features.UseSensorQualityFeatures=0;
            otherwise
                sensor=erase(label,"Remove_");
                cols=string(X.Properties.VariableNames);
                drop=startsWith(upper(cols),upper(sensor)+"_");
                assert(any(drop),'IMPCS:AblationMissingFamily');
                X=X(:,~drop);
        end
        [AP,AF,~]=impcs.models.run_loso(X,B);
        assert(height(AF)==36 && numel(unique(string(AP.SubjectID)))==36);
        mm=impcs.evaluation.core_metrics(AP,B);
        mm=mm(mm.Core=="P1R",:);
        mm.Ablation=repmat(label,height(mm),1);
        mm=movevars(mm,'Ablation','Before',1);
        A{j}=mm;
        AblationMetric=mm; %#ok<NASGU>
        save(matName,'AblationMetric','AF','-v7.3');
        writetable(vertcat(A{~cellfun(@isempty,A)}), ...
            fullfile(deliver,'retrained_ablations_partial.csv'));
    end
    writetable(vertcat(A{:}),fullfile(deliver,'retrained_ablations_complete.csv'));
end
% Audit provenance; dates and full output log retained.
fid=fopen(fullfile(deliver,'RUN_MANIFEST.txt'),'w');assert(fid>0);
fprintf(fid,'PROTOCOL=%s\n',protocolID);
fprintf(fid,'MATLAB_VERSION=%s\n',version);
fprintf(fid,'PRIMARY_SUBJECTS=36\nPRIMARY_FOLDS=36\n');
fprintf(fid,'PRIMARY_WINDOWS=%d\nS02_HELD_WINDOWS=%d\n',height(P),height(S02));
fprintf(fid,'S02_IN_PRIMARY_TRAIN_AND_TEST=YES\n');
fprintf(fid,'GRF_PRIMARY_ONLY_WHEN=PublicHealthEmergency\n');
fprintf(fid,'FEATURE_SOURCE=%s\n',featurePath);
fprintf(fid,'CALIBRATION_MANIFEST=%s\n',manifest);
fprintf(fid,'FEATURE_SELECTION=OFF\nP1R_SCENARIO_GROUPING=OFF\n');
fprintf(fid,'TEMPORAL_GROUPING=PHYSICAL_SESSION_NO_SCENARIO\n');
fprintf(fid,'RANDOM_FOLD_BUDGET=RETROSPECTIVE_NOT_DEPLOYABLE\n');
fprintf(fid,'NO_RAW_REBUILD=TRUE\n');
fprintf(fid,'FULL_RETRAIN_ABLATIONS=%d\n',RUN_FULL_ABLATIONS);
fprintf(fid,'CAUTION=Clinical safety, joules, bytes, latency not measured.\n');
fclose(fid);
zipFile=fullfile(outRoot,'IMPCS_36F_ALL_RESULTS_SEND_THIS.zip');
if isfile(zipFile), delete(zipFile); end
zip(zipFile,fullfile(deliver,'*'));
fprintf('\nALL COMPLETE. SEND ONLY THIS ZIP:\n%s\n',zipFile);
end
function ensure_dir(d)
if ~isfolder(d),[ok,msg]=mkdir(d);assert(ok,'IMPCS:Mkdir','%s',msg);end
end
function validate_engine_temporal(C)
% Synthetic physical-session grouping test: scenario changes within a
% physical session must NOT reset causal feature history.
T=table(["S01";"S01"],["rec";"rec"],["";""],["folder";"folder"], ...
    ["STRESS";"AEROBIC"],[100;115],[1;3],[0;0],[0;0], ...
    'VariableNames',{'SubjectID','SessionKey','SessionPart','RawSubjectFolder', ...
    'Scenario','AbsoluteWindowStart','Global_Personal_Deviation', ...
    'SensorRisk','SensorCaution'});
R=impcs.temporal.add_causal(T,C);
assert(abs(R.Global_Personal_Deviation_CausalMean3(2)-2)<1e-12, ...
    'IMPCS:ScenarioOracleNotRemoved');
end
function write_core_ablations(core,dest)
% Direct P1R vs Collaborative and Personal comparison; same predictions.
c=core(:,{'Core','Windows','Accuracy','MacroF1','Brier'});
writetable(c,fullfile(dest,'controlled_core_stages.csv'));
end
function write_context_interactions(M,dest)
ctx=["Normal","Elevated","PublicHealthEmergency"];
rows=cell(numel(ctx),1);
for i=1:numel(ctx)
    q=M(M.ContextMode==ctx(i),:);
    on=q(q.Policy=="AlwaysOn",:);
    off=q(q.Policy=="AlwaysOff",:);
    primary=q(q.Policy=="EmergencyOnly",:);
    rows{i}=table(ctx(i),primary.SentWindows, ...
        primary.HighRiskRetention,on.SentWindows-off.SentWindows, ...
        on.HighRiskRetention-off.HighRiskRetention, ...
        'VariableNames',{'Context','PrimarySent','PrimaryHRR', ...
        'DeltaGRFAlwaysOnSent','DeltaGRFAlwaysOnHRR'});
end
writetable(vertcat(rows{:}),fullfile(dest,'grf_context_switch_effects.csv'));
end
