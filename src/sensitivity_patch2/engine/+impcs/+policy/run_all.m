function [D,M,Gdiag] = run_all(T,C)
if C.GRF.UseGRF
    [grfScore,Gdiag]=impcs.grf.apply(T,C);
else
    grfScore=NaN(height(T),1); Gdiag=table;
end
policyNames=["Send-All","Fixed Risk Threshold","Uncertainty-Only", ...
    "Core-Disagreement","Random Equal-Budget","GRF-only", ...
    "P2-S without GRF","P2-S with GRF"];
flags=[C.Policies.SendAll,C.Policies.FixedRiskThreshold,C.Policies.UncertaintyOnly, ...
    C.Policies.CoreDisagreement,C.Policies.RandomEqualBudget,C.Policies.GRFOnly, ...
    C.Policies.P2SWithoutGRF,C.Policies.P2SWithGRF];
parts=cell(0,1); metricParts=cell(0,1);
for cm=1:numel(C.Policies.ContextModes)
    context=C.Policies.ContextModes(cm);
    pNo=impcs.policy.p2s(T,C,grfScore,false,context);
    if C.GRF.UseGRF, pYes=impcs.policy.p2s(T,C,grfScore,true,context); else, pYes=pNo; end
    sendByPolicy=cell(numel(policyNames),1); status=repmat("completed",numel(policyNames),1);
    risk=max([T.P1R_P_Stress,T.P1R_P_Anaerobic],[],2);
    sendByPolicy{1}=true(height(T),1);
    sendByPolicy{2}=risk>=C.Policies.FixedRiskValue;
    sendByPolicy{3}=T.P1RUncertainty>=C.Policies.UncertaintyValue;
    sendByPolicy{4}=string(T.PersonalPrediction)~=string(T.GeneralPrediction) | ...
        T.CoreDisagreement>=C.Policies.DisagreementValue;
    sendByPolicy{6}=grfScore>=C.GRF.SendThreshold;
    sendByPolicy{7}=pNo.Send; sendByPolicy{8}=pYes.Send;
    if ~C.GRF.UseGRF
        status(6)="skipped_grf_disabled"; status(8)="skipped_grf_disabled";
        sendByPolicy{6}=false(height(T),1); sendByPolicy{8}=false(height(T),1);
    end
    if ~C.P2S.UseP2S
        status(7)="skipped_p2s_disabled"; status(8)="skipped_p2s_disabled";
        sendByPolicy{7}=false(height(T),1); sendByPolicy{8}=false(height(T),1);
    end
    ref=find(policyNames==C.Policies.EqualBudgetReference,1);
    assert(~isempty(ref),'IMPCS:BudgetReference','Unknown equal-budget reference.');
    budget=sum(sendByPolicy{ref});
    old=rng; rng(C.Policies.RandomBudgetSeed+cm,'twister'); order=randperm(height(T)); rng(old);
    randomSend=false(height(T),1); randomSend(order(1:budget))=true; sendByPolicy{5}=randomSend;
    for p=1:numel(policyNames)
        if ~flags(p), continue; end
        auditNames={'SubjectID','Scenario','SessionPart','WindowID','StateLabel', ...
            'Fold','KnownConstraintFlag','IncompleteProtocol','SplitSession', ...
            'InvalidSensorList'};
        auditNames=intersect(auditNames,T.Properties.VariableNames,'stable');
        part=T(:,auditNames);
        part.Policy=repmat(policyNames(p),height(T),1);
        part.ContextMode=repmat(context,height(T),1);
        part.Send=sendByPolicy{p}; part.Status=repmat(status(p),height(T),1);
        parts{end+1,1}=part; %#ok<AGROW>
        metricParts{end+1,1}=impcs.evaluation.policy_metrics(part,policyNames(p),context,status(p)); %#ok<AGROW>
    end
end
D=vertcat(parts{:}); M=vertcat(metricParts{:});
end
