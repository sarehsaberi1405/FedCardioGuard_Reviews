function RUN_IMPCS_36F_SENSITIVITY
% IMPCS 36-subject reviewer-only sensitivity suite; MATLAB R2021a.
% Reads the FINAL 36F predictions, does not modify original code, input or outputs.
% All sweeps are POST-HOC sensitivity/robustness diagnostics, NOT test-set tuning.
% Slow rho / n0 components explicitly retrain internal feedback profiles.
clc;
root='G:\IMPCS_Calibration_Test'; % adjust only if project location differs
pack=fileparts(mfilename('fullpath'));
engine=fullfile(pack,'engine');
assert(isfolder(root) && isfolder(engine),'IMPCS:SENS:MissingRoot');
addpath(root,'-end');addpath(pack,'-begin');addpath(engine,'-begin');
assert(startsWith(lower(string(which('impcs.policy.p2s'))),lower(string(engine))), ...
    'IMPCS:SENS:WrongEngine','The isolated engine is not first on the MATLAB path.');
primary=fullfile(root,'impcs_36f_reviewer_outputs','TO_SEND','PRIMARY_PREDICTIONS_36F.mat');
assert(isfile(primary),'IMPCS:SENS:MissingPrimary','Run final 36-fold package first.');
L=load(primary,'P','F','C'); P=L.P; F=L.F; C=L.C;
assert(istable(P) && height(P)==8860 && height(F)==36 && ...
    numel(unique(string(P.SubjectID)))==36 && any(string(P.SubjectID)=="S02"), ...
    'IMPCS:SENS:WrongProtocol');
assert(C.Features.UseFeatureSelection==0 && C.P1R.GroupByScenario==0, ...
    'IMPCS:SENS:WrongConfig');
% Keep source and checkpoints separate and unchanged.
out=fullfile(root,'impcs_36f_parameter_sensitivity');
ensure_dir(out); tab=fullfile(out,'tables'); ensure_dir(tab);
check=fullfile(out,'checkpoints');ensure_dir(check);
% Fail closed against accidental mixing with other study designs.
protocol='IMPCS_36F_SENSITIVITY_V1_FIXED_HOLDOUT_EMERGENCY_ONLY';
lock=fullfile(out,'protocol_id.txt');
if isfile(lock)
    assert(strcmp(strtrim(fileread(lock)),protocol),'IMPCS:SENS:ProtocolChanged');
else
    write_lines(lock,{protocol});
end
fprintf('\n=== FAST, NO-TRAINING SENSITIVITY ===\n');
classes=string(C.Data.ExpectedClasses);
y=string(P.StateLabel);
assert(all(ismember(y,classes)));
% Lambda replay: exact reconstruction at lambda=1 required before sweeping.
lambdaValues=[0 0.5 1 1.5 2];
R=cell(numel(lambdaValues),1);
for j=1:numel(lambdaValues)
    lam=lambdaValues(j);
    probabilities=replay_lambda(P,C,lam);
    if lam==1
        old=prob_columns(P,'P1R',classes);
        delta=max(abs(probabilities(:)-old(:)));
        fprintf('P1R lambda=1 maximum probability difference: %.3g\n',delta);
        assert(delta<1e-7,'IMPCS:SENS:LambdaReconstructionFailed');
    end
    m=core_metric(probabilities,y,classes);
    R{j}=table(lam, m.Accuracy,m.MacroF1,m.Brier,m.StressRecall, ...
        m.AnaerobicRecall,'VariableNames',{'Lambda','Accuracy','MacroF1', ...
        'Brier','StressRecall','AnaerobicRecall'});
end
writetable(vertcat(R{:}),fullfile(tab,'p1r_lambda_fixed_profile.csv'));
% Baseline GRF must reproduce archived emergency-only decisions.
[g0,~]=impcs.grf.apply(P,C);
contexts=["Normal","Elevated","PublicHealthEmergency"];
baseSend=cell(3,1);
for k=1:3
    isEmergency=contexts(k)=="PublicHealthEmergency";
    baseSend{k}=impcs.policy.p2s(P,C,g0,isEmergency,char(contexts(k)));
end
% Validate baseline counts against final saved official policy report.
metricCSV=fullfile(root,'impcs_36f_reviewer_outputs','TO_SEND','policy_metrics_context_36f.csv');
assert(isfile(metricCSV),'IMPCS:SENS:MissingPolicyMetrics');
baseReport=readtable(metricCSV,'TextType','string');
for k=1:3
    q=baseReport(baseReport.ContextMode==contexts(k) & ...
        baseReport.Policy=="EmergencyOnly",:);
    assert(height(q)==1 && q.SentWindows==sum(baseSend{k}.Send), ...
        'IMPCS:SENS:BaselinePolicyNotReproduced');
end
fprintf('Baseline policy reproduction PASS; %d subjects, %d windows.\n',36,height(P));
% GRF variation: centers, widths, evidence weights, blend - one at a time.
GRFrows=cell(0,1); idx=0;
for kind=["Centers","Sigmas","Weights","OutputBlend"]
    if kind=="Centers", factors=[-0.1 0 0.1];
    elseif kind=="Sigmas", factors=[0.75 1 1.25];
    elseif kind=="Weights", factors=[0.8 1 1.2];
    else, factors=[0.25 0.5 0.75]; end
    if kind=="Centers" || kind=="Sigmas" || kind=="Weights"
        factorsToVary=1:numel(C.GRF.Inputs);
    else
        factorsToVary=0;
    end
    for j=factorsToVary
        for f=factors
            D=C;
            if kind=="Centers"
                D.GRF.Centers(j)=max(0,min(1,C.GRF.Centers(j)+f));
            elseif kind=="Sigmas"
                D.GRF.Sigmas(j)=C.GRF.Sigmas(j)*f;
            elseif kind=="Weights"
                D.GRF.Weights(j)=C.GRF.Weights(j)*f;
            else
                D.GRF.OutputBlend=f;
            end
            [score,~]=impcs.grf.apply(P,D);
            decision=impcs.policy.p2s(P,D,score,true,'PublicHealthEmergency');
            idx=idx+1;
            GRFrows{idx}=decision_metric(P,decision.Send, ...
                "GRF_"+kind, j, f, "PublicHealthEmergency"); %#ok<AGROW>
        end
    end
end
writetable(vertcat(GRFrows{:}),fullfile(tab,'grf_emergency_one_factor_sweep.csv'));
% P2S weights beta - one coordinate at a time, normalized to sum one.
betas=C.P2S.ContextRiskWeights;
assert(numel(betas)==8 && all(betas>=0),'IMPCS:SENS:BetaConfig');
Betarows=cell(0,1); idx=0;
for j=1:numel(betas)
    for multiplier=[0.75 1 1.25]
        D=C;
        v=betas;v(j)=betas(j)*multiplier;
        v=v./sum(v);D.P2S.ContextRiskWeights=v;
        for k=1:3
            decision=impcs.policy.p2s(P,D,g0,k==3,char(contexts(k)));
            idx=idx+1;
            Betarows{idx}=decision_metric(P,decision.Send,"Beta",j,multiplier,contexts(k)); %#ok<AGROW>
        end
    end
end
writetable(vertcat(Betarows{:}),fullfile(tab,'p2s_beta_one_factor_sweep.csv'));
% Context thresholds; only one changed at a time. Not selected on test.
Thresholds=cell(0,1); idx=0;
for k=1:3
    ctx=contexts(k);
    value=C.P2S.ContextThreshold.(char(ctx));
    for d=[-0.10 -0.05 0 0.05 0.10]
        D=C;
        D.P2S.ContextThreshold.(char(ctx))=max(0,min(1,value+d));
        dec=impcs.policy.p2s(P,D,g0,k==3,char(ctx));
        idx=idx+1;
        Thresholds{idx}=decision_metric(P,dec.Send,"ContextThreshold",k,value+d,ctx); %#ok<AGROW>
    end
end
writetable(vertcat(Thresholds{:}),fullfile(tab,'context_threshold_one_factor_sweep.csv'));
% Stress protective threshold and aerobic periodic feedback policy.
Other=cell(0,1);idx=0;
for value=[0.175 0.225 0.275]
    D=C;D.P2S.StressSuspicionThreshold=value;
    for k=1:3
        dec=impcs.policy.p2s(P,D,g0,k==3,char(contexts(k)));
        idx=idx+1;
        Other{idx}=decision_metric(P,dec.Send,"StressSuspicionThreshold",0,value,contexts(k)); %#ok<AGROW>
    end
end
for value=[6 12 18]
    D=C;D.P2S.AerobicPeriodicInterval=value;
    for k=1:3
        dec=impcs.policy.p2s(P,D,g0,k==3,char(contexts(k)));
        idx=idx+1;
        Other{idx}=decision_metric(P,dec.Send,"PeriodicInterval",0,value,contexts(k)); %#ok<AGROW>
    end
end
writetable(vertcat(Other{:}),fullfile(tab,'p2s_other_thresholds_periodic.csv'));
% Missing or low-quality sensor input counterfactual: isolate score and send.
QC=cell(0,1);idx=0;
for var=["SensorRisk","SensorCaution"]
    for value=[0 0.5 1]
        Q=P;Q.(char(var))=repmat(value,height(P),1);
        [score,~]=impcs.grf.apply(Q,C);
        decision=impcs.policy.p2s(Q,C,score,true,'PublicHealthEmergency');
        idx=idx+1;
        QC{idx}=decision_metric(P,decision.Send,"QC_"+var,0,value,"PublicHealthEmergency"); %#ok<AGROW>
    end
end
writetable(vertcat(QC{:}),fullfile(tab,'sensor_quality_counterfactual_emergency.csv'));
% Post-hoc matched risk-rank budgets; RETROSPECTIVE score-ranking diagnostic.
% NO claim this is deployable online: ranking uses all held-out scores in fold.
B=cell(0,1); bi=0;
ref=baseSend{3}.FinalRisk;
folds=unique(P.Fold,'stable');
for fraction=[0.60 0.70 0.80 0.90]
    selected=false(height(P),1);
    for f=folds(:)'
        ix=find(P.Fold==f);
        count=min(numel(ix),round(fraction*numel(ix)));
        [~,order]=sort(ref(ix),'descend');
        selected(ix(order(1:count)))=true;
    end
    bi=bi+1; B{bi}=decision_metric(P,selected,"RetrospectiveRiskRankBudget",0, ...
        fraction,"PublicHealthEmergency"); %#ok<AGROW>
    % Deterministic equal count random, within-fold, 100 seeds.
    for seed=1:100
        rng(C.Policies.RandomBudgetSeed+seed,'twister');
        random=false(height(P),1);
        for f=folds(:)'
            ix=find(P.Fold==f);
            count=sum(selected(ix));
            order=randperm(numel(ix),count);
            random(ix(order))=true;
        end
        bi=bi+1; B{bi}=decision_metric(P,random,"RetrospectiveRandomFoldBudget", ...
            seed,fraction,"PublicHealthEmergency"); %#ok<AGROW>
    end
end
writetable(vertcat(B{:}),fullfile(tab,'retrospective_multi_budget_rank_vs_random.csv'));
% Baseline vs 100-seed random + subject-level paired variation already
% included in main 36F package, retain its official files in the submission.
write_lines(fullfile(tab,'FAST_COMPLETE.txt'), ...
    {'FAST_SENSITIVITY_COMPLETE=1','BASELINE_RECONSTRUCTION=PASS', ...
    'MODEL_RETRAINING=NO','PRIMARY_PROTOCOL=36F_S02_INCLUDED', ...
    'GRF_ACTIVE_PRIMARY=EMERGENCY_ONLY','USE_AS_SENSITIVITY_NOT_TEST_TUNING'});
fprintf('\nFAST SENSITIVITY COMPLETE.\n');
fastZip=fullfile(out,'IMPCS_36F_FAST_SENSITIVITY_SEND_THIS.zip');
if isfile(fastZip),delete(fastZip);end
zip(fastZip,fullfile(tab,'*.csv'));
fprintf('FAST OUTPUT READY: %s\n',fastZip);
% Slow rho and prior n0: only rerun if user requests full sensitivity suite.
% Hardcoded true = one-shot; checkpointed to resume safely.
RUN_SLOW_RHO_N0=true;
if RUN_SLOW_RHO_N0
    fprintf('\n=== SLOW, TRAINING-REQUIRED P1-R SENSITIVITY ===\n');
    featurePath=fullfile(root,'v3_2_isolated_outputs','processed','feature_table.mat');
    assert(isfile(featurePath),'IMPCS:SENS:MissingFeatures');
    raw=load(featurePath,'FeatureTable');X=raw.FeatureTable;clear raw;
    assert(height(X)==9370 && numel(unique(string(X.SubjectID)))==36);
    variants=["rho_010","rho_030","n0_005","n0_020"];
    for i=1:numel(variants)
        variant=variants(i);
        doneFile=fullfile(tab,['p1r_' char(variant) '_metrics.csv']);
        if isfile(doneFile)
            fprintf('Skipping already completed: %s\n',variant);
            continue;
        end
        D=C;
        D.OneShot.FoldCacheDir=fullfile(check,char(variant));
        ensure_dir(char(D.OneShot.FoldCacheDir));
        if startsWith(variant,"rho_")
            if variant=="rho_010",D.Evaluation.FeedbackSubjectFraction=0.10;
            else,D.Evaluation.FeedbackSubjectFraction=0.30;end
        else
            if variant=="n0_005",D.P1R.PriorEquivalentWindows=5;
            else,D.P1R.PriorEquivalentWindows=20;end
        end
        % Strict source+config manifest to protect against accidental reuse.
        signature=sprintf('%s | rho=%.3f | n0=%.4f | seed=%d | 36F | S02', ...
            variant,D.Evaluation.FeedbackSubjectFraction, ...
            D.P1R.PriorEquivalentWindows,D.RandomSeed);
        lock2=fullfile(char(D.OneShot.FoldCacheDir),'variant_config.txt');
        if isfile(lock2)
            assert(strcmp(strtrim(fileread(lock2)),signature), ...
                'IMPCS:SENS:VariantConfigChanged');
        else
            write_lines(lock2,{signature});
        end
        [Q,G,~]=impcs.models.run_loso(X,D);
        assert(height(Q)==height(P) && height(G)==36 && ...
            isequal(string(Q.WindowID),string(P.WindowID)) && ...
            isequal(string(Q.StateLabel),string(P.StateLabel)), ...
            'IMPCS:SENS:NonPairedHoldouts');
        % Personal and General should be identical across these experiments.
        for nm=["Personal","General"]
            d=max(abs(prob_columns(Q,nm,classes)-prob_columns(P,nm,classes)),[], 'all');
            assert(d<1e-7,'IMPCS:SENS:UnexpectedCoreRetrain');
        end
        Z=impcs.evaluation.core_metrics(Q,D);
        Z=Z(Z.Core=="P1R",:);
        Z.Variant=repmat(variant,height(Z),1);
        Z.Rho=repmat(D.Evaluation.FeedbackSubjectFraction,height(Z),1);
        Z.N0=repmat(D.P1R.PriorEquivalentWindows,height(Z),1);
        writetable(Z,doneFile);
        % Per-subject paired stats source for optional independent bootstrap.
        subj=unique(string(Q.SubjectID),'stable');
        W=cell(numel(subj),1);
        for s=1:numel(subj)
            mask=string(Q.SubjectID)==subj(s);
            A=core_metric(prob_columns(Q(mask,:),"P1R",classes), ...
                string(Q.StateLabel(mask)),classes);
            W{s}=table(subj(s),A.Accuracy,A.MacroF1, ...
                'VariableNames',{'SubjectID','Accuracy','MacroF1'});
        end
        writetable(vertcat(W{:}),fullfile(tab,['p1r_' char(variant) '_subjects.csv']));
        fprintf('SLOW VARIANT COMPLETE: %s\n',variant);
    end
end
write_lines(fullfile(tab,'RUN_MANIFEST.txt'), ...
    {['PROTOCOL=' protocol],['PRIMARY_MAT=' primary], ...
    ['MATLAB=' version],'FINAL_FOLDS=36','FINAL_ROWS=8860', ...
    'S02_INCLUDED=TRUE','GRF_PRIMARY=EMERGENCY_ONLY', ...
    'TEST_LABELS_USED_ONLY_FOR_POSTHOC_EVALUATION=TRUE', ...
    'SENSITIVITY_SWEEPS_ARE_POSTHOC_NOT_TUNING=TRUE', ...
    'RHO_N0_VARIANTS_REQUIRE_MODEL_RETRAINING=TRUE', ...
    'MULTI_BUDGET_RANKING_IS_RETROSPECTIVE_NOT_DEPLOYABLE=TRUE', ...
    'CLINICAL_SAFETY_NOT_DEMONSTRATED=TRUE'});
zipFile=fullfile(out,'IMPCS_36F_SENSITIVITY_SEND_THIS.zip');
if isfile(zipFile),delete(zipFile);end
files=dir(fullfile(tab,'*.csv'));
fn=cell(numel(files)+2,1);
for i=1:numel(files),fn{i}=fullfile(tab,files(i).name);end
fn{end-1}=fullfile(tab,'RUN_MANIFEST.txt');
fn{end}=fullfile(tab,'FAST_COMPLETE.txt');
zip(zipFile,fn,out);
fprintf('\nALL SENSITIVITY COMPLETE. SEND ZIP:\n%s\n',zipFile);
end
function X=prob_columns(T,name,classes)
N=cell(1,numel(classes));
for k=1:numel(classes),N{k}=char(name+"_P_"+classes(k));end
assert(all(ismember(N,T.Properties.VariableNames)),'IMPCS:SENS:MissingProbabilityColumns');
X=zeros(height(T),numel(classes));
for k=1:numel(classes),X(:,k)=T.(N{k});end
end
function Y=replay_lambda(T,C,lambda)
classes=string(C.Data.ExpectedClasses);
pp=prob_columns(T,"Personal",classes);pg=prob_columns(T,"General",classes);
w=min(max(double(T.GeneralWeightFrozen),eps),1-eps);
u=double(T.P1RUtility);
logit=log(w./(1-w));
w2=1./(1+exp(-(logit+lambda*u)));
w2=min(max(w2,C.Fusion.WeightFloor),C.Fusion.WeightCeiling);
Y=(1-w2).*pp+w2.*pg;
Y=Y./sum(Y,2);
cold=logical(T.ColdStart);
Y(cold,:)=pg(cold,:);
end
function m=core_metric(p,y,classes)
y=string(y);y=y(:);
classes=string(classes);classes=classes(:);
n=numel(y);[~,ip]=max(p,[],2);pred=classes(ip(:));
assert(numel(pred)==n && size(p,1)==n, ...
    'IMPCS:SENS:MetricShapeMismatch', ...
    'Prediction shape does not match the test window count.');
precision=zeros(numel(classes),1);recall=precision;f1=precision;
for i=1:numel(classes)
    t=y==classes(i);s=pred==classes(i);
    tp=sum(t&s);precision(i)=tp/max(sum(s),1);
    recall(i)=tp/max(sum(t),1);
    f1(i)=2*precision(i)*recall(i)/max(precision(i)+recall(i),eps);
end
onehot=double(y==reshape(classes,1,[])); % N-by-K labels, R2021a
m.Accuracy=mean(pred==y);m.MacroF1=mean(f1);
m.Brier=mean(sum((p-onehot).^2,2));
m.StressRecall=recall(classes=="Stress");
m.AnaerobicRecall=recall(classes=="Anaerobic");
assert(n>0);
end
function R=decision_metric(P,send,kind,parameter,value,ctx)
send=logical(send(:));
assert(numel(send)==height(P));
risk=ismember(string(P.StateLabel),["Stress","Anaerobic"]);
h=sum(risk);assert(h>0);
sent=sum(send);retained=sum(send & risk);missed=sum(~send & risk);
R=table(string(kind),parameter,value,string(ctx),height(P),sent, ...
    1-sent/height(P),retained/h,missed, ...
    'VariableNames',{'Sweep','ParameterIndex','Value','Context', ...
    'Windows','Sent','TransmissionReduction','HighRiskRetention','MissedHighRisk'});
end
function ensure_dir(d)
if ~isfolder(d),[ok,msg]=mkdir(d);assert(ok,'IMPCS:SENS:mkdir','%s',msg);end
end
function write_lines(fname,lines)
fid=fopen(fname,'w');assert(fid>0,'IMPCS:SENS:CannotWrite');
for i=1:numel(lines),fprintf(fid,'%s\n',char(lines{i}));end
fclose(fid);
end
