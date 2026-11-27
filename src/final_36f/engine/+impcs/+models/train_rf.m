function M = train_rf(T,names,C)
X=T{:,cellstr(names)}; y=T.StateLabel;
med=median(X,1,'omitnan'); med(~isfinite(med))=0;
X=fillmissing(X,'constant',med);
tree=templateTree('MinLeafSize',C.Model.MinLeafSize, ...
    'MaxNumSplits',C.Model.MaxNumSplits,'Reproducible',true);
opts=statset('UseParallel',logical(C.Model.UseParallel));
model=fitcensemble(X,y,'Method','Bag','NumLearningCycles',C.Model.NumTrees, ...
    'Learners',tree,'Prior',C.Model.Prior,'Options',opts, ...
    'ClassNames',categorical(C.Data.ExpectedClasses,C.Data.ExpectedClasses));
M.Model=model; M.Median=med; M.Names=names;
end

