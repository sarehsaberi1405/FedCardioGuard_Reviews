function [Predictions,FoldAudit,SelectedFeatureTable] = run_loso(T,C)
% Reviewer-1 conservative, fail-closed evaluation mode.
% No StateLabel-derived calibration and no scenario-conditioned P1-R.
% Calibration is controlled by C.Calibration.UseCalibration and a verified manifest.
C.P1R.GroupByScenario=0;
% New paper protocol: S02 participates in BOTH training and outer testing.
% Its personal profile may be unavailable; the existing ColdStart path applies.
assert(istable(T) && ismember('SubjectID',T.Properties.VariableNames), ...
    'IMPCS:MissingSubjectID','Feature table must contain SubjectID.');
subjectIDs=string(T.SubjectID);
assert(~any(ismissing(subjectIDs)),'IMPCS:MissingSubjectID');
assert(any(subjectIDs=="S02"),'IMPCS:S02Missing','S02 must be present.');
Cal=impcs.models.extract_verified_calibration(C);
subjects=unique(subjectIDs,'stable');
assert(numel(subjects)==36 && any(subjects=="S02"), ...
    'IMPCS:Expected36Subjects','Expected 36 held-out subjects including S02.');
allPred=cell(numel(subjects),1); audits=cell(numel(subjects),1);
selectedRows=cell(0,1);
for f=1:numel(subjects)
    held=subjects(f);
    fprintf('LOSO fold %d/%d: %s\n',f,numel(subjects),held);
    cacheFile='';
    if isfield(C,'OneShot') && isfield(C.OneShot,'FoldCacheDir')
        cacheFile=fullfile(char(C.OneShot.FoldCacheDir), ...
            sprintf('primary_fold_%02d_%s.mat',f,char(held)));
        if isfile(cacheFile)
            K=load(cacheFile,'FoldPrediction','FoldAuditRow','FoldFeatures');
            assert(isequal(unique(string(K.FoldPrediction.SubjectID)),held), ...
                'IMPCS:InvalidFoldCache','Fold cache subject mismatch');
            assert(height(K.FoldAuditRow)==1 && ...
                string(K.FoldAuditRow.HeldSubject)==held, ...
                'IMPCS:InvalidFoldAudit','Fold audit cache mismatch');
            allPred{f}=K.FoldPrediction;
            audits{f}=K.FoldAuditRow;
            for zz=1:height(K.FoldFeatures)
                selectedRows{end+1,1}=K.FoldFeatures(zz,:); %#ok<AGROW>
            end
            fprintf('  RESUMED verified fold from checkpoint\n');
            continue;
        end
    end
    % Independent deterministic inner feedback subject sampling per fold.
    % This enables exact checkpoint resume, without relying on skipped RNG.
    rng(C.RandomSeed+1009*f,'twister');
    trainRaw=T(T.SubjectID~=held,:); testRaw=T(T.SubjectID==held,:);
    assert(~any(trainRaw.SubjectID==held),'IMPCS:SubjectLeakage','Held subject entered training.');
    [train,trainCalibrationMask,trainAudit]=impcs.models.personalize_groups(trainRaw,C,Cal);
    [test,testCalibrationMask,testAudit]=impcs.models.personalize_groups(testRaw,C,Cal);
    trainExclude=trainCalibrationMask; testExclude=testCalibrationMask;
    if C.Evaluation.RefinedFinalTest && C.Window.RemoveDevelopmentTestOverlap
        trainExclude=impcs.preprocess.expand_overlap_exclusion(train,trainCalibrationMask);
        testExclude=impcs.preprocess.expand_overlap_exclusion(test,testCalibrationMask);
    end
    removedOverlap=sum(testExclude & ~testCalibrationMask);
    train=train(~trainExclude,:); test=test(~testExclude,:);
    train=impcs.temporal.add_causal(train,C); test=impcs.temporal.add_causal(test,C);
    generalNames=impcs.features.predictor_names(train,"general",C);
    personalNames=impcs.features.predictor_names(train,"personal",C);
    generalNames=impcs.features.select_training_features(train,generalNames,C);
    personalNames=impcs.features.select_training_features(train,personalNames,C);
    generalModel=impcs.models.train_rf(train,generalNames,C);
    personalModel=impcs.models.train_rf(train,personalNames,C);
    [pG,classes]=impcs.models.predict_rf(generalModel,test,generalNames,C.Data.ExpectedClasses);
    [pP,~]=impcs.models.predict_rf(personalModel,test,personalNames,C.Data.ExpectedClasses);
    cold=~isfinite(test.Global_Personal_Deviation);
    pP(cold,:)=pG(cold,:);
    if C.Fusion.UseCollaborativeCore
        [pC,wG,disagreement]=impcs.fusion.combine(pP,pG,cold,C);
    else
        pC=pP; pC(cold,:)=pG(cold,:); wG=zeros(height(test),1); wG(cold)=1;
        disagreement=sum(abs(pP-pG),2)/2;
    end
    feedback=impcs.models.feedback_predictions(train,C,generalNames,personalNames);
    profile=impcs.feedback.fit_p1r(feedback,C);
    [pR,wR,utility]=impcs.feedback.apply_p1r(pP,pG,wG,test,profile,C);
    wG(cold)=1;
    wR(cold)=1;
    pR(cold,:)=pG(cold,:);
    utility(cold)=0;
    P=impcs.models.assemble_predictions(test,classes,pP,pG,pC,pR,wG,wR, ...
        disagreement,utility,cold,f);
    allPred{f}=P;
    audits{f}=table(held,height(train),height(test),sum(trainAudit.RequestedRestWindows), ...
        sum(testAudit.RequestedRestWindows),sum(trainAudit.OverlappingMainRows), ...
        sum(testAudit.OverlappingMainRows),sum(testAudit.PersonalizedPredictionRows), ...
        removedOverlap,testAudit.ProfileAvailable(1), ...
        'VariableNames',{'HeldSubject','TrainingRows','FinalTestRows', ...
        'TrainingCalibrationRows','HeldCalibrationRows','TrainingCalibrationOverlapRows', ...
        'HeldCalibrationOverlapRows','PersonalizedPredictionRows','RemovedOverlapRows', ...
        'PersonalProfileAvailable'});
    foldFeatures=cell(0,1);
    for n=generalNames(:)', foldFeatures{end+1,1}=table(held,"General",n); end %#ok<AGROW>
    for n=personalNames(:)', foldFeatures{end+1,1}=table(held,"Personal",n); end %#ok<AGROW>
    if ~isempty(foldFeatures)
        FoldFeatures=vertcat(foldFeatures{:});
        for zz=1:height(FoldFeatures)
            selectedRows{end+1,1}=FoldFeatures(zz,:); %#ok<AGROW>
        end
    else
        FoldFeatures=table;
    end
    if ~isempty(cacheFile)
        FoldPrediction=P; FoldAuditRow=audits{f};
        tempFile=[cacheFile '.incomplete.mat'];
        save(tempFile,'FoldPrediction','FoldAuditRow','FoldFeatures','-v7.3');
        [ok,msg]=movefile(tempFile,cacheFile,'f');
        assert(ok,'IMPCS:CheckpointSave','%s',msg);
    end
end
Predictions=vertcat(allPred{:}); FoldAudit=vertcat(audits{:});
if isempty(selectedRows)
    SelectedFeatureTable=table;
else
    SelectedFeatureTable=vertcat(selectedRows{:});
    SelectedFeatureTable.Properties.VariableNames={'HeldSubject','Core','Feature'};
end
end
