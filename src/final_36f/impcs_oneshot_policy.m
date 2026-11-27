function [D,M,Audit] = impcs_oneshot_policy(T,C)
% Fixed policies on the SAME held-out predictions, no classifier training.
% EmergencyOnly is the primary proposed policy; AlwaysOn is an ablation.
assert(height(T)>0 && numel(unique(string(T.SubjectID)))==36);
[score,~]=impcs.grf.apply(T,C);
contexts=["Normal","Elevated","PublicHealthEmergency"];
n=height(T);
risk=ismember(string(T.StateLabel),["Stress","Anaerobic"]);
pnames=["EmergencyOnly","AlwaysOff","AlwaysOn", ...
        "RandomFoldBudget","GRFOnly","FixedRisk","UncertaintyOnly", ...
        "Disagreement","SendAll"];
Dparts=cell(numel(contexts)*numel(pnames),1);
Mparts=cell(size(Dparts));
row=0;
for ci=1:numel(contexts)
    ctx=contexts(ci);
    off=impcs.policy.p2s(T,C,score,false,char(ctx));
    on=impcs.policy.p2s(T,C,score,true,char(ctx));
    if ctx=="PublicHealthEmergency", primary=on; else, primary=off; end
    if ctx=="PublicHealthEmergency"
        assert(isequal(primary.Send,on.Send));
    else
        assert(isequal(primary.Send,off.Send));
    end
    % This baseline matches the proposed number of sends WITHIN EACH FOLD.
    % Retrospective oracle-budget benchmark, not deployable online random policy.
    rnd=false(n,1); folds=unique(T.Fold,'stable');
    for fi=1:numel(folds)
        ix=find(T.Fold==folds(fi)); budget=sum(primary.Send(ix));
        old=rng; rng(C.Policies.RandomBudgetSeed+ci*10000+fi,'twister');
        pick=randperm(numel(ix),budget); rng(old);
        rnd(ix(pick))=true;
    end
    send={primary.Send,off.Send,on.Send,rnd,score>=C.GRF.SendThreshold, ...
        max([T.P1R_P_Stress,T.P1R_P_Anaerobic],[],2)>=C.Policies.FixedRiskValue, ...
        T.P1RUncertainty>=C.Policies.UncertaintyValue, ...
        string(T.PersonalPrediction)~=string(T.GeneralPrediction) | ...
          T.CoreDisagreement>=C.Policies.DisagreementValue, true(n,1)};
    for pi=1:numel(pnames)
        row=row+1;
        U=table(string(T.SubjectID),T.Fold,string(T.WindowID), ...
            string(T.StateLabel),repmat(ctx,n,1),repmat(pnames(pi),n,1), ...
            logical(send{pi}),repmat(ctx=="PublicHealthEmergency" && pi==1,n,1), ...
            'VariableNames',{'SubjectID','Fold','WindowID','StateLabel', ...
            'Context','Policy','Send','GRFActivePrimary'});
        Dparts{row}=U;
        Mparts{row}=impcs.evaluation.policy_metrics( ...
            rename_for_policy(U),pnames(pi),ctx,"completed");
    end
    a=Dparts{row-numel(pnames)+1};
    b=Dparts{row-numel(pnames)+4};
    assert(sum(a.Send)==sum(b.Send),'IMPCS:EqualBudgetFailure');
    for fi=1:numel(folds)
        fa=a.Fold==folds(fi); fb=b.Fold==folds(fi);
        assert(sum(a.Send(fa))==sum(b.Send(fb)),'IMPCS:FoldBudgetMismatch');
    end
end
D=vertcat(Dparts{:}); M=vertcat(Mparts{:});
assert(height(D)==n*numel(contexts)*numel(pnames));
assert(all(M.SentWindows+M.LocalWindows==M.TotalWindows));
% Test-label invariance: runtime score and actions do not read StateLabel.
Q=T; old=rng; rng(C.RandomSeed+8712,'twister');
Q.StateLabel=Q.StateLabel(randperm(n));rng(old);
[g2,~]=impcs.grf.apply(Q,C);
assert(isequaln(score,g2),'IMPCS:GRFLabelLeakage');
for ci=1:numel(contexts)
    ctx=char(contexts(ci)); flag=strcmp(ctx,'PublicHealthEmergency');
    orig=impcs.policy.p2s(T,C,score,flag,ctx);
    perm=impcs.policy.p2s(Q,C,g2,flag,ctx);
    assert(isequal(orig.Send,perm.Send),'IMPCS:LabelInvarianceFailed');
end
% Runtime Scenario blinding (does NOT prove earlier feature extraction is blind).
Z=T; Z.Scenario=repmat("UNKNOWN",n,1);
for ci=1:numel(contexts)
    ctx=char(contexts(ci)); flag=strcmp(ctx,'PublicHealthEmergency');
    a=impcs.policy.p2s(T,C,score,flag,ctx);
    z=impcs.policy.p2s(Z,C,score,flag,ctx);
    assert(isequal(a.Send,z.Send),'IMPCS:ScenarioPolicyDependence');
end
Audit=table(36,n,height(D),true,true,true, ...
    'VariableNames',{'FoldCount','WindowCount','DecisionRows', ...
    'TestLabelInvariance','RuntimeScenarioBlind','FoldBudgetMatched'});
assert(sum(risk)>0);
end
function U=rename_for_policy(T)
U=T; U.ContextMode=U.Context; U=removevars(U,'Context');
end
