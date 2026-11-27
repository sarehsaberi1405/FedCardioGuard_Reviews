function R = run_development_shap(T,C)
% Fold-wise SHAP uses only subject-disjoint development/validation data.
subjects=unique(T.SubjectID,'stable'); rows=cell(0,1);
if exist('shapley','file')~=2
    R=table(0,"","","","",NaN,false,"shapley_unavailable", ...
        'VariableNames',{'Fold','HeldSubject','QuerySubject','Core','Feature', ...
        'MeanAbsSHAP','FromFinalTest','Status'});
    return;
end
for f=1:numel(subjects)
    held=subjects(f);
    available=subjects(subjects~=held);
    querySubject=available(mod(f-1,numel(available))+1);
    fitRaw=T(T.SubjectID~=held & T.SubjectID~=querySubject,:);
    queryRaw=T(T.SubjectID==querySubject,:);
    [fitData,fitCal,~]=impcs.models.personalize_groups(fitRaw,C);
    [queryData,queryCal,~]=impcs.models.personalize_groups(queryRaw,C);
    fitData=impcs.temporal.add_causal(fitData(~fitCal,:),C);
    queryData=impcs.temporal.add_causal(queryData(~queryCal,:),C);
    q=min(C.Evaluation.SHAPQueriesPerFold,height(queryData));
    if q==0, continue; end
    queryIndex=unique(round(linspace(1,height(queryData),q)));
    modes=["General","Personal"];
    for c=1:numel(modes)
        try
            names=impcs.features.predictor_names(fitData,lower(modes(c)),C);
            names=impcs.features.select_training_features(fitData,names,C);
            model=impcs.models.train_rf(fitData,names,C);
            Xfit=fitData{:,cellstr(names)}; Xquery=queryData{queryIndex,cellstr(names)};
            Xfit=fillmissing(Xfit,'constant',model.Median);
            Xquery=fillmissing(Xquery,'constant',model.Median);
            explainer=shapley(model.Model,Xfit,QueryPoints=Xquery,Method="interventional");
            summary=explainer.MeanAbsoluteShapley;
            numeric=varfun(@isnumeric,summary,'OutputFormat','uniform');
            values=mean(summary{:,numeric},2,'omitnan');
            for j=1:numel(names)
                rows{end+1,1}=table(f,held,querySubject,modes(c),names(j),values(j), ...
                    false,"completed",'VariableNames',{'Fold','HeldSubject', ...
                    'QuerySubject','Core','Feature','MeanAbsSHAP','FromFinalTest','Status'}); %#ok<AGROW>
            end
        catch ME
            rows{end+1,1}=table(f,held,querySubject,modes(c),"",NaN,false, ...
                "failed: "+string(ME.identifier),'VariableNames',{'Fold','HeldSubject', ...
                'QuerySubject','Core','Feature','MeanAbsSHAP','FromFinalTest','Status'}); %#ok<AGROW>
        end
    end
end
if isempty(rows), R=table; else, R=vertcat(rows{:}); end
if ~isempty(R)
    assert(~any(R.FromFinalTest),'IMPCS:SHAPLeakage','Final-test query entered SHAP.');
end
end

