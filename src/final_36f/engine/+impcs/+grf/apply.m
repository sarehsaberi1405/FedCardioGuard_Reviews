function [score,diagnostics] = apply(T,C)
n=height(T); X=zeros(n,numel(C.GRF.Inputs));
risk=max([T.P1R_P_Stress,T.P1R_P_Anaerobic],[],2);
for j=1:numel(C.GRF.Inputs)
    switch C.GRF.Inputs(j)
        case "RiskProbability", X(:,j)=risk;
        case "Uncertainty", X(:,j)=T.P1RUncertainty;
        case "CoreDisagreement", X(:,j)=T.CoreDisagreement;
        case "PersonalDeviation"
            x=T.Global_Personal_Deviation; x(~isfinite(x))=1; X(:,j)=min(1,x/3);
        case "SensorRisk", X(:,j)=T.SensorRisk;
        case "SensorCaution", X(:,j)=T.SensorCaution;
        otherwise, error('IMPCS:GRFInput','Unknown GRF input %s.',C.GRF.Inputs(j));
    end
end
X=min(max(X,0),1); centers=C.GRF.Centers; sigmas=C.GRF.Sigmas;
membership=exp(-0.5*(max(0,centers-X)./sigmas).^2); % high-risk Gaussian shoulder
switch lower(C.GRF.Aggregation)
    case "weighted-mean", score=(membership*C.GRF.Weights(:))/sum(C.GRF.Weights);
    case "maximum", score=max(membership.*C.GRF.Weights,[],2)/max(C.GRF.Weights);
    otherwise, error('IMPCS:GRFAggregation','Unknown GRF aggregation.');
end
if C.GRF.ClipOutput, score=min(max(score,0),1); end
diagnostics=table(mean(X,1)',mean(membership,1)',C.GRF.Centers(:), ...
    C.GRF.Sigmas(:),C.GRF.Weights(:),'VariableNames', ...
    {'MeanInput','MeanMembership','Center','Sigma','Weight'}, ...
    'RowNames',cellstr(C.GRF.Inputs));
end

