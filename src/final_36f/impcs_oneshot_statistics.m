function [B,PerFold,PerClass] = impcs_oneshot_statistics(P,D,C)
% Pooled metrics and subject-cluster bootstrap. Any repeats of a subject in
% bootstrap retain ALL its windows (not independent-window resampling).
classes=string(C.Data.ExpectedClasses);
cores=["Personal","General","Collaborative","P1R"];
folds=unique(P.Fold,'stable');
rows=cell(0,1);
for fi=1:numel(folds)
    ix=P.Fold==folds(fi);
    a=impcs.evaluation.core_metrics(P(ix,:),C);
    a.Fold=repmat(folds(fi),height(a),1);
    a.HeldSubject=repmat(string(P.SubjectID(find(ix,1))),height(a),1);
    rows{end+1,1}=a; %#ok<AGROW>
end
PerFold=vertcat(rows{:});
cs=cell(0,1);
for z=1:numel(cores)
    pred=string(P.(cores(z)+"Prediction")); truth=string(P.StateLabel);
    for j=1:numel(classes)
        tp=sum(pred==classes(j)&truth==classes(j));
        fp=sum(pred==classes(j)&truth~=classes(j));
        fn=sum(pred~=classes(j)&truth==classes(j));
        cs{end+1,1}=table(cores(z),classes(j),sum(truth==classes(j)), ...
            tp,fp,fn,tp/max(tp+fn,1),2*tp/max(2*tp+fp+fn,1), ...
            'VariableNames',{'Core','Class','Support','TP','FP','FN','Recall','F1'}); %#ok<AGROW>
    end
end
PerClass=vertcat(cs{:});
% Paired bootstrap: estimate remains original all-window point estimate.
refCore=impcs.evaluation.core_metrics(P,C);
A=struct();
for j=1:numel(cores)
    ix=refCore.Core==cores(j);
    A.(char(cores(j)))=refCore.Accuracy(ix);
end
comp=["P1R_minus_Personal","P1R_minus_General", ...
    "P1R_minus_Collaborative","Collaborative_minus_General", ...
    "Emergency_HRR_minus_NoGRF","Normal_HRR_minus_Random", ...
    "P1R_minus_Personal_MacroF1","P1R_minus_General_MacroF1", ...
    "P1R_minus_Collaborative_MacroF1"];
point=zeros(numel(comp),1);
point(1)=A.P1R-A.Personal;
point(2)=A.P1R-A.General;
point(3)=A.P1R-A.Collaborative;
point(4)=A.Collaborative-A.General;
for j=5:6
    if j==5,ctx="PublicHealthEmergency";first="EmergencyOnly";second="AlwaysOff";
    else,ctx="Normal";first="EmergencyOnly";second="RandomFoldBudget";end
    x=D(D.Context==ctx & D.Policy==first,:);
    y=D(D.Context==ctx & D.Policy==second,:);
    risk=ismember(string(x.StateLabel),["Stress","Anaerobic"]);
    point(j)=sum(x.Send & risk)/max(sum(risk),1) - ...
             sum(y.Send & risk)/max(sum(risk),1);
end
getF=@(name)refCore.MacroF1(refCore.Core==name);
point(7)=getF("P1R")-getF("Personal");
point(8)=getF("P1R")-getF("General");
point(9)=getF("P1R")-getF("Collaborative");
S=unique(string(P.SubjectID),'stable'); nS=numel(S);
% Pre-aggregate correct/total for exact subject-resampled weighted accuracy.
nRows=zeros(nS,1); correct=zeros(nS,4);
tp=zeros(nS,4,numel(classes));
fp=tp;fn=tp;
hr=zeros(nS,1); ret=zeros(nS,4);
for i=1:nS
    s=S(i);ix=string(P.SubjectID)==s;
    nRows(i)=sum(ix);
    for j=1:4
        predCol=string(P.(char(cores(j)+"Prediction")));
        truthCol=string(P.StateLabel(ix));
        pj=predCol(ix);
        correct(i,j)=sum(pj==truthCol);
        for kk=1:numel(classes)
            tp(i,j,kk)=sum(pj==classes(kk) & truthCol==classes(kk));
            fp(i,j,kk)=sum(pj==classes(kk) & truthCol~=classes(kk));
            fn(i,j,kk)=sum(pj~=classes(kk) & truthCol==classes(kk));
        end
    end
    m=string(D.SubjectID)==s;
    z=D(m & D.Context=="PublicHealthEmergency" & D.Policy=="EmergencyOnly",:);
    off=D(m & D.Context=="PublicHealthEmergency" & D.Policy=="AlwaysOff",:);
    normal=D(m & D.Context=="Normal" & D.Policy=="EmergencyOnly",:);
    rnd=D(m & D.Context=="Normal" & D.Policy=="RandomFoldBudget",:);
    high=ismember(string(z.StateLabel),["Stress","Anaerobic"]);
    hr(i)=sum(high);
    ret(i,:)=[sum(z.Send & high),sum(off.Send & high), ...
        sum(normal.Send & high),sum(rnd.Send & high)];
end
numIter=3000;
rep=NaN(numIter,numel(comp));
old=rng;rng(C.RandomSeed+417,'twister');
for b=1:numIter
    ix=randi(nS,nS,1);
    acc=sum(correct(ix,:),1)/sum(nRows(ix));
    rep(b,1)=acc(4)-acc(1);
    rep(b,2)=acc(4)-acc(2);
    rep(b,3)=acc(4)-acc(3);
    rep(b,4)=acc(3)-acc(2);
    v=sum(ret(ix,:),1)/max(sum(hr(ix)),1);
    rep(b,5)=v(1)-v(2);
    rep(b,6)=v(3)-v(4);
    f1=zeros(4,1);
    for cj=1:4
        tpk=reshape(sum(tp(ix,cj,:),1),[],1);
        fpk=reshape(sum(fp(ix,cj,:),1),[],1);
        fnk=reshape(sum(fn(ix,cj,:),1),[],1);
        f1(cj)=mean(2*tpk./max(2*tpk+fpk+fnk,1));
    end
    rep(b,7)=f1(4)-f1(1);
    rep(b,8)=f1(4)-f1(2);
    rep(b,9)=f1(4)-f1(3);
end
rng(old);
low=prctile(rep,2.5,1)'; hi=prctile(rep,97.5,1)';
B=table(comp(:),point,low,hi,repmat(numIter,numel(comp),1), ...
    'VariableNames',{'Comparison','PointDifference','Lower95','Upper95','Iterations'});
end
