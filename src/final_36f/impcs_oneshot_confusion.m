function R=impcs_oneshot_confusion(P,C)
cores=["Personal","General","Collaborative","P1R"];
classes=string(C.Data.ExpectedClasses);
rows=cell(numel(cores)*numel(classes)^2,1);z=0;
truth=string(P.StateLabel);
for i=1:numel(cores)
    pred=string(P.(char(cores(i)+"Prediction")));
    for a=1:numel(classes)
        for b=1:numel(classes)
            z=z+1;
            rows{z}=table(cores(i),classes(a),classes(b), ...
                sum(truth==classes(a) & pred==classes(b)), ...
                'VariableNames',{'Core','TrueClass','PredictedClass','Windows'});
        end
    end
end
R=vertcat(rows{:});
end
