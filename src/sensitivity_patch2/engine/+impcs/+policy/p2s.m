function O = p2s(T,C,grfScore,useGRF,contextMode)
n=height(T);
pStress=T.P1R_P_Stress;
pAna=T.P1R_P_Anaerobic;

% Causal temporal policy state MUST be isolated by physical recording.
% Do not use StateLabel or Scenario to define this state.
required = ["SubjectID","SessionKey","SessionPart","RawSubjectFolder"];
assert(all(ismember(required,string(T.Properties.VariableNames))), ...
    'IMPCS:P2S:MissingSessionIdentity', ...
    'P2-S requires subject and physical-session identifiers.');
if ismember('AbsoluteWindowStart',T.Properties.VariableNames)
    timeName='AbsoluteWindowStart';
else
    error('IMPCS:P2S:MissingAbsoluteTime', ...
        'P2-S requires AbsoluteWindowStart for causal session state.');
end
times=T.(timeName);
assert(isnumeric(times) && isvector(times) && numel(times)==n && ...
    all(isfinite(times)), 'IMPCS:P2S:InvalidTime', ...
    'Expected finite numeric POSIX timestamps.');
keys=cell(1,numel(required));
for j=1:numel(required)
    keys{j}=strip(string(T.(required(j))));
    % SessionPart is legitimately blank for recordings that are not split.
    if required(j)=="SessionPart"
        assert(all(~ismissing(keys{j})), ...
            'IMPCS:P2S:MissingSessionIdentity', ...
            'Physical-session SessionPart contains missing values.');
    else
        assert(all(~ismissing(keys{j}) & strlength(keys{j})>0), ...
            'IMPCS:P2S:MissingSessionIdentity', ...
            'Physical-session identity contains empty or missing values.');
    end
end
suspicion=zeros(n,1);
periodic=false(n,1);
interval=C.P2S.AerobicPeriodicInterval;
assert(isscalar(interval) && isfinite(interval) && interval>=1 && ...
    interval==floor(interval),'IMPCS:P2S:PeriodicInterval', ...
    'Invalid P2-S periodic interval.');
% findgroups does not depend on how different sessions are interleaved.
groups=findgroups(keys{:});
for g=unique(groups(:))'
    idx=find(groups==g);
    [sortedTime,ix]=sort(times(idx));
    idx=idx(ix);  % Preserve original T row positions in all outputs.
    assert(all(diff(sortedTime)>0),'IMPCS:P2S:DuplicateTime', ...
        'Repeated or non-increasing timestamp within a physical session.');
    recentStress=NaN(3,1);
    count=0;
    for j=1:numel(idx)
        i=idx(j);
        if j==1 || sortedTime(j)-sortedTime(j-1)>600
            count=0;
            recentStress(:)=NaN;
        end
        count=count+1;
        recentStress=[recentStress(2:3);pStress(i)];
        suspicion(i)=mean(recentStress,'omitnan');
        periodic(i)=mod(count,interval)==0;
    end
end

predicted=string(T.P1RPrediction);
sendStress=suspicion>=C.P2S.StressSuspicionThreshold;
sendAna=C.P2S.ProtectAnaerobic & pAna>=0.50;
sendCold=C.P2S.ProtectColdStart & T.ColdStart;
sendPred=C.P2S.ProtectHighRiskPrediction & ...
    ismember(predicted,C.P2S.HighRiskClasses);

deviation=T.Global_Personal_Deviation;
deviation(~isfinite(deviation))=1;
deviation=min(1,deviation/3);
highPred=double(ismember(predicted,C.P2S.HighRiskClasses));
caution=double(T.SensorCaution>0);
w=C.P2S.ContextRiskWeights;
baseRisk=min(1,w(1)*suspicion+w(2)*T.P1RUncertainty+ ...
    w(3)*pStress+w(4)*pAna+w(5)*deviation+ ...
    w(6)*T.SensorRisk+w(7)*highPred+w(8)*caution);

if useGRF
    risk=(1-C.GRF.OutputBlend)*baseRisk+C.GRF.OutputBlend*grfScore;
else
    risk=baseRisk;
end

threshold=C.P2S.ContextThreshold.(contextMode);
contextPromotion=risk>=threshold;
protect=sendStress|sendAna|sendCold|sendPred;
send=protect|periodic|contextPromotion;
level=zeros(n,1);
level(periodic)=1;
level(send)=2;
level(periodic & ~protect & ~contextPromotion)=1;

O=table(send,level,suspicion,baseRisk,risk,protect,periodic,contextPromotion, ...
    'VariableNames',{'Send','ActionLevel','StressSuspicion', ...
    'BaseContextRisk','FinalRisk','ProtectivePath', ...
    'PeriodicPath','ContextPromotion'});
end
