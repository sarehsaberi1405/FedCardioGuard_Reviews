function [P,wG,disagreement] = combine(Pp,Pg,cold,C)
confP=max(Pp,[],2); confG=max(Pg,[],2);
switch upper(C.Fusion.DisagreementMetric)
    case "L1", disagreement=sum(abs(Pp-Pg),2)/2;
    otherwise, disagreement=sqrt(sum((Pp-Pg).^2,2)/2);
end
wG=confG./max(confG+confP,eps);
wG=wG.*(1-0.25*disagreement);
wG=min(max(wG,C.Fusion.WeightFloor),C.Fusion.WeightCeiling);
wG(cold)=1;
P=(1-wG).*Pp+wG.*Pg; P=P./sum(P,2);
end

