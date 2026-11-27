function F = feedback_predictions(train,C,generalNames,personalNames)
subjects=unique(train.SubjectID,'stable');
nFeedback=max(1,round(C.Evaluation.FeedbackSubjectFraction*numel(subjects)));
order=randperm(numel(subjects)); feedbackSubjects=subjects(order(1:nFeedback));
if C.Evaluation.UseNestedOOFFeedback
    pieces=cell(numel(feedbackSubjects),1);
    for i=1:numel(feedbackSubjects)
        fit=train(train.SubjectID~=feedbackSubjects(i),:);
        feedback=train(train.SubjectID==feedbackSubjects(i),:);
        if isempty(fit) || isempty(feedback), pieces{i}=table; continue; end
        g=impcs.models.train_rf(fit,generalNames,C);
        p=impcs.models.train_rf(fit,personalNames,C);
        [pG,classes]=impcs.models.predict_rf(g,feedback,generalNames,C.Data.ExpectedClasses);
        [pP,~]=impcs.models.predict_rf(p,feedback,personalNames,C.Data.ExpectedClasses);
        cold=~isfinite(feedback.Global_Personal_Deviation); pP(cold,:)=pG(cold,:);
        [~,w,d]=impcs.fusion.combine(pP,pG,cold,C);
        pieces{i}=impcs.models.assemble_predictions(feedback,classes,pP,pG,pP,pP, ...
            w,w,d,zeros(height(feedback),1),cold,0);
    end
    pieces=pieces(~cellfun(@isempty,pieces));
    if isempty(pieces), F=table; else, F=vertcat(pieces{:}); end
    return;
end
fit=train(~ismember(train.SubjectID,feedbackSubjects),:);
feedback=train(ismember(train.SubjectID,feedbackSubjects),:);
if isempty(fit) || isempty(feedback)
    F=table; return;
end
g=impcs.models.train_rf(fit,generalNames,C); p=impcs.models.train_rf(fit,personalNames,C);
[pG,classes]=impcs.models.predict_rf(g,feedback,generalNames,C.Data.ExpectedClasses);
[pP,~]=impcs.models.predict_rf(p,feedback,personalNames,C.Data.ExpectedClasses);
cold=~isfinite(feedback.Global_Personal_Deviation); pP(cold,:)=pG(cold,:);
[~,w,d]=impcs.fusion.combine(pP,pG,cold,C);
F=impcs.models.assemble_predictions(feedback,classes,pP,pG,pP,pP,w,w,d,zeros(height(feedback),1),cold,0);
end
