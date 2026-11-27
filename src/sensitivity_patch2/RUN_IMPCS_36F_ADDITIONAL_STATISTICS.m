function RUN_IMPCS_36F_ADDITIONAL_STATISTICS
% Read-only complementary tests for reviewer: paired subject Wilcoxon,
% per-class Brier decomposition and probability calibration diagnostics.
% The decomposition below uses fixed bins (an APPROXIMATION), not a causal proof.
clc;
root='G:\IMPCS_Calibration_Test';
pack=fileparts(mfilename('fullpath'));
engine=fullfile(pack,'engine');addpath(root,'-end');addpath(pack,'-begin');addpath(engine,'-begin');
L=load(fullfile(root,'impcs_36f_reviewer_outputs','TO_SEND', ...
    'PRIMARY_PREDICTIONS_36F.mat'),'P','C');
P=L.P;C=L.C;
assert(height(P)==8860 && numel(unique(string(P.SubjectID)))==36);
classes=string(C.Data.ExpectedClasses);classes=classes(:);
truth=string(P.StateLabel);truth=truth(:);
subs=unique(string(P.SubjectID),'stable');
models=["Personal","General","Collaborative","P1R"];
subjectAccuracy=zeros(numel(subs),numel(models));
for i=1:numel(subs)
    ix=string(P.SubjectID)==subs(i);
    for k=1:numel(models)
        probs=matrix(P(ix,:),models(k),classes);
        [~,pred]=max(probs,[],2);
        actual=truth(ix); predicted=classes(pred(:));
        assert(numel(predicted)==numel(actual), ...
            'IMPCS:Stats:PredictionCountMismatch', ...
            'Prediction and actual label counts do not match.');
        subjectAccuracy(i,k)=mean(predicted==actual);
    end
end
T=cell(3,1);
for j=1:3
    diff=subjectAccuracy(:,4)-subjectAccuracy(:,j);
    if exist('signrank','file')==2
        p=signrank(diff);method="Wilcoxon_signed_rank";
    else
        p=NaN;method="Unavailable_Statistics_Toolbox";
    end
    T{j}=table("P1R_minus_"+models(j),mean(diff),median(diff), ...
        sum(diff>0),sum(diff<0),sum(diff==0),p,method, ...
        'VariableNames',{'Comparison','MeanSubjectAccuracyDiff', ...
        'MedianSubjectAccuracyDiff','ImprovedSubjects','WorseSubjects', ...
        'TiedSubjects','PairedPExploratory','Method'});
end
T=vertcat(T{:});
out=fullfile(root,'impcs_36f_parameter_sensitivity','tables');
if ~isfolder(out),mkdir(out);end
writetable(T,fullfile(out,'exploratory_subject_paired_tests.csv'));
% Proper-scoring decomposition by class using equal-width predicted-risk bins.
% For coarse bins, REL-RES+UNC may differ from raw Brier; report residual.
B=cell(0,1);j=0; nbins=10;
for m=1:numel(models)
    pred=matrix(P,models(m),classes);
    for c=1:numel(classes)
        prob=pred(:,c);positive=double(truth==classes(c));
        n=numel(prob);pbar=mean(positive);
        totalREL=0;totalRES=0;
        for b=1:nbins
            lo=(b-1)/nbins;hi=b/nbins;
            if b<nbins,ix=prob>=lo & prob<hi;
            else,ix=prob>=lo & prob<=hi;end
            if ~any(ix),continue;end
            avgP=mean(prob(ix));avgY=mean(positive(ix));weight=sum(ix)/n;
            totalREL=totalREL+weight*(avgP-avgY)^2;
            totalRES=totalRES+weight*(avgY-pbar)^2;
        end
        UNC=pbar*(1-pbar);raw=mean((prob-positive).^2);
        j=j+1;
        B{j}=table(models(m),classes(c),n,raw,totalREL,totalRES,UNC, ...
            raw-(totalREL-totalRES+UNC), ...
            'VariableNames',{'Core','Class','N','BrierBinary', ...
            'BinnedReliability','BinnedResolution','Uncertainty', ...
            'BinningResidual'});
    end
end
B=vertcat(B{:});
writetable(B,fullfile(out,'multiclass_ovr_brier_decomposition_10bins.csv'));
fprintf('\nADDITIONAL_STATISTICS_COMPLETE / NO_TRAINING\n');
end
function X=matrix(P,name,classes)
X=zeros(height(P),numel(classes));
for k=1:numel(classes)
    v=char(name+"_P_"+classes(k));
    assert(ismember(v,P.Properties.VariableNames), ...
        'IMPCS:Stats:MissingProbability');
    X(:,k)=P.(v);
end
end
