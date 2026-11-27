function R=impcs_oneshot_random_sweep(P,C)
% Repeated random at EXACT per-fold oracle-matched reference budget.
% Does NOT claim a deployable online controller.
contexts=["Normal","Elevated","PublicHealthEmergency"];
[grf,~]=impcs.grf.apply(P,C);
folds=unique(P.Fold,'stable');
high=ismember(string(P.StateLabel),["Stress","Anaerobic"]);
rows=cell(300,1);k=0;
old=rng;
for ci=1:numel(contexts)
    ctx=contexts(ci); use=ctx=="PublicHealthEmergency";
    ref=impcs.policy.p2s(P,C,grf,use,char(ctx));
    for replicate=1:100
        send=false(height(P),1);
        for fi=1:numel(folds)
            ix=find(P.Fold==folds(fi));
            count=sum(ref.Send(ix));
            rng(C.Policies.RandomBudgetSeed+replicate*10000+ci*100+fi,'twister');
            pick=randperm(numel(ix),count);
            send(ix(pick))=true;
        end
        k=k+1;
        rows{k}=table(ctx,replicate,sum(send),1-mean(send), ...
            sum(send & high)/max(sum(high),1),sum(~send & high), ...
            'VariableNames',{'Context','Replicate','Sent','TR','HRR','MissedHighRisk'});
    end
end
rng(old);
R=vertcat(rows{:});
end
