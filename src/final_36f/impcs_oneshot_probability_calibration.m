function R=impcs_oneshot_probability_calibration(P,C)
% Predictive probability audit on held-out LOSO test windows: diagnostic ONLY.
% No post-hoc recalibration model is fit on these labels.
cores=["Personal","General","Collaborative","P1R"];
cl=string(C.Data.ExpectedClasses);
bins=linspace(0,1,11);
parts=cell(numel(cores)*10,1); k=0;
for ci=1:numel(cores)
    core=cores(ci); n=height(P);
    probs=zeros(n,numel(cl));
    for j=1:numel(cl)
        probs(:,j)=P.(char(core+"_P_"+cl(j)));
    end
    [conf,ix]=max(probs,[],2);
    predicted=cl(ix);
    correct=predicted(:)==string(P.StateLabel);
    for b=1:10
        if b==10, mask=conf>=bins(b) & conf<=bins(b+1);
        else,mask=conf>=bins(b) & conf<bins(b+1);end
        N=sum(mask);
        if N>0
            meanConf=mean(conf(mask)); obsAccuracy=mean(correct(mask));
        else
            meanConf=NaN;obsAccuracy=NaN;
        end
        k=k+1;
        parts{k}=table(core,b,bins(b),bins(b+1),N,meanConf,obsAccuracy, ...
            'VariableNames',{'Core','Bin','LowerConfidence','UpperConfidence', ...
            'N','MeanConfidence','ObservedAccuracy'});
    end
end
R=vertcat(parts{:});
end
