function [P,wNew,utility] = apply_p1r(Pp,Pg,w,T,profile,C)
utility=zeros(height(T),1);
if C.P1R.UseP1R && ~isempty(profile)
    classes=C.Data.ExpectedClasses;
    [~,ip]=max(Pp,[],2); [~,ig]=max(Pg,[],2);
    scenario=string(T.Scenario); if ~C.P1R.GroupByScenario, scenario(:)="ALL"; end
    transition=classes(ip)+">"+classes(ig);
    if ~C.P1R.GroupByTransition, transition(:)="ALL"; end
    for i=1:height(T)
        hit=profile.Scenario==scenario(i)&profile.Transition==transition(i);
        if any(hit), utility(i)=profile.Utility(find(hit,1)); end
    end
end
logit=log(max(w,eps)./max(1-w,eps));
wNew=1./(1+exp(-(logit+C.P1R.Lambda*utility)));
wNew=min(max(wNew,C.Fusion.WeightFloor),C.Fusion.WeightCeiling);
P=(1-wNew).*Pp+wNew.*Pg; P=P./sum(P,2);
end
