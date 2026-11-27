function CI = bootstrap_subjects(P,D,C)
B=C.Evaluation.BootstrapIterations;
if B<=0, CI=table; return; end
subjects=unique(P.SubjectID); n=numel(subjects);
values=NaN(B,4); old=rng; rng(C.RandomSeed+991,'twister');
for b=1:B
    sample=subjects(randi(n,n,1)); rowIndex=[];
    for j=1:n, rowIndex=[rowIndex; find(P.SubjectID==sample(j))]; end %#ok<AGROW>
    part=P(rowIndex,:); truth=string(part.StateLabel); pred=string(part.P1RPrediction);
    values(b,1)=mean(truth==pred);
    classes=C.Data.ExpectedClasses; f1=zeros(numel(classes),1);
    for k=1:numel(classes)
        tp=sum(pred==classes(k)&truth==classes(k)); fp=sum(pred==classes(k)&truth~=classes(k));
        fn=sum(pred~=classes(k)&truth==classes(k)); f1(k)=2*tp/max(2*tp+fp+fn,1);
    end
    values(b,2)=mean(f1);
    target=D(D.Policy=="P2-S with GRF" & D.ContextMode=="Normal" & D.Status=="completed",:);
    if isempty(target)
        target=D(D.Policy=="P2-S without GRF" & D.ContextMode=="Normal" & D.Status=="completed",:);
    end
    rowIndexD=[];
    for j=1:n, rowIndexD=[rowIndexD; find(target.SubjectID==sample(j))]; end %#ok<AGROW>
    target=target(rowIndexD,:); risk=ismember(string(target.StateLabel),["Stress","Anaerobic"]);
    values(b,3)=1-mean(target.Send); values(b,4)=sum(target.Send & risk)/max(sum(risk),1);
end
rng(old);
names=["P1R Accuracy","P1R Macro-F1","Normal Transmission Reduction","High-Risk Retention"]';
estimate=[mean(string(P.StateLabel)==string(P.P1RPrediction)); NaN; NaN; NaN];
estimate(2)=mean(values(:,2),'omitnan'); estimate(3)=mean(values(:,3),'omitnan');
estimate(4)=mean(values(:,4),'omitnan');
lower=prctile(values,2.5,1)'; upper=prctile(values,97.5,1)';
CI=table(names,estimate,lower,upper,repmat(B,4,1), ...
    'VariableNames',{'Metric','Estimate','Lower95','Upper95','BootstrapIterations'});
end
