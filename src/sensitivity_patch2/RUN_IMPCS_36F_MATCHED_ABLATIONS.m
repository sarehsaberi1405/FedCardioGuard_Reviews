function RUN_IMPCS_36F_MATCHED_ABLATIONS
% Re-score existing retrained ablations on EXACT SAME 8,860 held-out windows.
% Does NOT retrain any model. R2021a. Never changes primary results.
clc;
root='G:\IMPCS_Calibration_Test';
pack=fileparts(mfilename('fullpath'));
engine=fullfile(pack,'engine');addpath(root,'-end');addpath(pack,'-begin');addpath(engine,'-begin');
base=fullfile(root,'impcs_36f_reviewer_outputs');
L=load(fullfile(base,'TO_SEND','PRIMARY_PREDICTIONS_36F.mat'),'P','C');
P=L.P;C=L.C;
assert(height(P)==8860 && numel(unique(string(P.SubjectID)))==36, ...
    'IMPCS:Matched:WrongPrimary');
classes=string(C.Data.ExpectedClasses);
ids=string(P.SubjectID)+"#"+string(P.WindowID);
assert(numel(unique(ids))==height(P),'IMPCS:Matched:DuplicateIDs');
arms=["NoCalibration","NoTemporal","NoQuality", ...
    "Remove_ACC","Remove_BVP","Remove_EDA","Remove_TEMP","Remove_HR","Remove_IBI"];
allrows=cell(numel(arms)+1,1);
allrows{1}=metric(P,C,"BaselineFull");
for a=1:numel(arms)
    arm=arms(a);
    folder=fullfile(base,'checkpoints',char(arm));
    assert(isfolder(folder),'IMPCS:Matched:MissingCheckpoint', ...
        'Missing saved fold checkpoints for %s',arm);
    files=dir(fullfile(folder,'primary_fold_*.mat'));
    assert(numel(files)==36,'IMPCS:Matched:IncompleteArm', ...
        'Expected 36 completed fold files in %s',folder);
    q=cell(36,1);
    for f=1:36
        A=load(fullfile(folder,files(f).name),'FoldPrediction');
        assert(isfield(A,'FoldPrediction'),'IMPCS:Matched:MissingPrediction');
        q{f}=A.FoldPrediction;
    end
    Q=vertcat(q{:});key=string(Q.SubjectID)+"#"+string(Q.WindowID);
    assert(numel(unique(key))==height(Q),'IMPCS:Matched:DuplicateArmIDs');
    [found,index]=ismember(ids,key);
    assert(all(found),'IMPCS:Matched:MissingCommonWindows', ...
        'One or more baseline windows missing from %s',arm);
    Q=Q(index,:);
    assert(isequal(string(P.SubjectID),string(Q.SubjectID)) && ...
        isequal(string(P.StateLabel),string(Q.StateLabel)) && ...
        isequal(string(P.WindowID),string(Q.WindowID)), ...
        'IMPCS:Matched:AlignmentFailed');
    allrows{a+1}=metric(Q,C,arm);
    fprintf('MATCHED ABLATION %d/%d COMPLETE: %s | %d rows\n', ...
        a,numel(arms),arm,height(Q));
end
result=vertcat(allrows{:});
out=fullfile(root,'impcs_36f_parameter_sensitivity','tables');
if ~isfolder(out),mkdir(out);end
writetable(result,fullfile(out,'matched_8860_window_retrained_ablations.csv'));
fprintf('\nMATCHED_ABLATIONS_COMPLETE / NO_TRAINING / SAME_TEST_WINDOWS=8860\n');
end
function T=metric(P,C,label)
m=impcs.evaluation.core_metrics(P,C);
m=m(m.Core=="P1R",:);
assert(height(m)==1);
m.Ablation=repmat(string(label),height(m),1);
m=movevars(m,'Ablation','Before',1);
T=m;
end
