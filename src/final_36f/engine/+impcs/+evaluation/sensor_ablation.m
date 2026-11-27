function A = sensor_ablation(T,C)
families=C.Features.SensorFamilies; parts=cell(numel(families)+1,1);
baseC=C; baseC.Evaluation.RunSensorAblation=0; baseC.Evaluation.RunSHAP=0;
[P,~,~]=impcs.models.run_loso(T,baseC); m=impcs.evaluation.core_metrics(P,baseC);
row=m(m.Core=="P1R",:); row.Configuration="All sensors"; parts{1}=row;
for i=1:numel(families)
    names=string(T.Properties.VariableNames); drop=startsWith(names,families(i)+"_");
    reduced=T(:,~drop); [P,~,~]=impcs.models.run_loso(reduced,baseC);
    row=impcs.evaluation.core_metrics(P,baseC); row=row(row.Core=="P1R",:);
    row.Configuration="Without "+families(i); parts{i+1}=row;
end
A=vertcat(parts{:}); A=movevars(A,'Configuration','Before',1);
end

