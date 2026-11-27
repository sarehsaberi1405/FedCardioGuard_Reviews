function names = select_training_features(T,names,C)
if ~C.Features.UseFeatureSelection || C.Features.SelectionPolicy=="none"
    return;
end
X=T{:,cellstr(names)}; y=T.StateLabel;
X=fillmissing(X,'constant',median(X,1,'omitnan'));
k=min(C.Features.NumberSelected,numel(names));
switch lower(C.Features.SelectionPolicy)
    case "mrmr", idx=fscmrmr(X,y); idx=idx(1:k);
    case "relieff", idx=relieff(X,y,10); idx=idx(1:k);
    case "importance"
        temp=fitcensemble(X,y,'Method','Bag','NumLearningCycles',50);
        [~,idx]=sort(predictorImportance(temp),'descend'); idx=idx(1:k);
    otherwise, error('IMPCS:FeaturePolicy','Unknown feature-selection policy.');
end
names=names(idx);
end

