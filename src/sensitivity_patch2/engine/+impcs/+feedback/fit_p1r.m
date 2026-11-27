function profile = fit_p1r(F,C)
profile=table;
if isempty(F) || ~C.P1R.UseP1R, return; end
personal=string(F.PersonalPrediction); general=string(F.GeneralPrediction);
truth=string(F.StateLabel); disagree=personal~=general;
scenario=string(F.Scenario);
if ~C.P1R.GroupByScenario, scenario(:)="ALL"; end
transition=personal+">"+general;
if ~C.P1R.GroupByTransition, transition(:)="ALL"; end
[group,Scenario,Transition]=findgroups(scenario,transition);
B=splitapply(@(p,g,t,d)sum(d & p~=t & g==t),personal,general,truth,disagree,group);
H=splitapply(@(p,g,t,d)sum(d & p==t & g~=t),personal,general,truth,disagree,group);
N=splitapply(@(d)sum(d),disagree,group);
Utility=(B-H)./max(N+C.P1R.PriorEquivalentWindows,1);
profile=table(Scenario,Transition,B,H,N,Utility);
end

