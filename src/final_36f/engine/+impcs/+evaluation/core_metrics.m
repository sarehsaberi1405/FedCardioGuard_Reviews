function M = core_metrics(T,C)
cores=["Personal","General","Collaborative","P1R"];
parts=cell(numel(cores),1); classes=C.Data.ExpectedClasses;
for i=1:numel(cores)
    pred=string(T.(cores(i)+"Prediction")); truth=string(T.StateLabel);
    valid=strlength(pred)>0; pred=pred(valid); truth=truth(valid);
    accuracy=mean(pred==truth); f1=zeros(numel(classes),1); recall=f1;
    for k=1:numel(classes)
        tp=sum(pred==classes(k)&truth==classes(k));
        fp=sum(pred==classes(k)&truth~=classes(k)); fn=sum(pred~=classes(k)&truth==classes(k));
        f1(k)=2*tp/max(2*tp+fp+fn,1); recall(k)=tp/max(tp+fn,1);
    end
    P=zeros(sum(valid),numel(classes)); Y=P;
    for k=1:numel(classes)
        values=T.(cores(i)+"_P_"+classes(k)); P(:,k)=values(valid);
        Y(:,k)=truth==classes(k);
    end
    brier=mean(sum((P-Y).^2,2));
    parts{i}=table(cores(i),sum(valid),accuracy,mean(f1),recall(1),recall(2), ...
        recall(3),recall(4),brier,'VariableNames',{'Core','Windows','Accuracy', ...
        'MacroF1','RestRecall','StressRecall','AerobicRecall','AnaerobicRecall','Brier'});
end
M=vertcat(parts{:});
end
