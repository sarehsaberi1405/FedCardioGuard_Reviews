function signal = condition_signal(signal,name,C)
% Candidate only. No source replacement. MATLAB R2021a.
name = string(name);
if isempty(signal.Value), return; end
% Fail closed even when a problematic option would otherwise be skipped.
assert(~C.Signal.ClipOutliers, 'IMPCS:NonCausalClip', ...
    'ClipOutliers uses full-record statistics and is forbidden.');
assert(~C.Signal.UseResampling, 'IMPCS:NonCausalResampling', ...
    'Linear resampling may use future samples and is forbidden.');
if C.Signal.UseNoiseFiltering && name ~= "IBI"
    method = lower(string(C.Signal.Filter.(char(name))));
    assert(method ~= "bandpass", 'IMPCS:NonCausalBandpass', ...
        'bandpass is forbidden in independent causal preprocessing.');
end
if C.Signal.RemoveNonFinite
    keep = isfinite(signal.Time) & all(isfinite(signal.Value),2);
    signal.Time = signal.Time(keep);
    signal.Value = signal.Value(keep,:);
end
if ~isempty(signal.Time)
    assert(isvector(signal.Time) && size(signal.Value,1)==numel(signal.Time), ...
        'IMPCS:SignalShape','Time and Value row counts differ.');
    assert(all(isfinite(signal.Time)), 'IMPCS:NonFiniteTime', ...
        'Nonfinite timestamps are forbidden.');
    assert(all(diff(signal.Time)>=0), 'IMPCS:NonMonotonicTime', ...
        'Timestamps must be nondecreasing before deduplication.');
    [signal.Time,uniqueIndex] = unique(signal.Time,'stable');
    signal.Value = signal.Value(uniqueIndex,:);
end
if C.Signal.UseRecordingStartTrim && C.Signal.RecordingStartSeconds>0
    keep = signal.Time >= C.Signal.RecordingStartSeconds;
    signal.Time = signal.Time(keep);
    signal.Value = signal.Value(keep,:);
end
if isempty(signal.Value), return; end
if C.Signal.UseNoiseFiltering && name ~= "IBI"
    n = max(1,round(C.Signal.FilterWindowSeconds*signal.SampleRate));
    assert(isfinite(n) && n>=1, 'IMPCS:InvalidWindow','Invalid filter window.');
    method = lower(string(C.Signal.Filter.(char(name))));
    switch method
        case "movmedian"
            signal.Value = movmedian(signal.Value,[n-1 0],1,'omitnan');
        case "movmean"
            signal.Value = movmean(signal.Value,[n-1 0],1,'omitnan');
        case "none"
        otherwise
            error('IMPCS:UnknownFilter','Unknown or forbidden filter %s.',char(method));
    end
end
end
