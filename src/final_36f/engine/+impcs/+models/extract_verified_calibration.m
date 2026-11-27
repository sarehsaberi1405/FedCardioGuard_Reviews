function Cal = extract_verified_calibration(C)
% Extract calibration windows only from protocol-authorized Verified=1 intervals.
% The manifest may contain multiple Rest intervals per subject/session.
Cal=table();
if ~C.Calibration.UseCalibration || ~isfield(C.Calibration,'ManifestFile') || ~isfile(C.Calibration.ManifestFile), return; end
M=readtable(C.Calibration.ManifestFile,'TextType','string');
required=["SubjectID","StartTime","EndTime","Verified","StateLabel","ProtocolSource"];
assert(all(ismember(required,string(M.Properties.VariableNames))), ...
    'IMPCS:CalibrationManifest','Verified manifest missing required columns.');
assert(isnumeric(M.Verified)||islogical(M.Verified), ...
    'IMPCS:CalibrationManifest','Verified must be numeric/logical.');
assert(all(ismember(double(M.Verified),[0 1])), ...
    'IMPCS:CalibrationManifest','Verified must be 0 or 1.');
assert(all(string(M.StateLabel) == "Rest" | double(M.Verified)==0), ...
    'IMPCS:CalibrationManifest','Verified intervals must be explicitly labelled Rest.');
allowedSources=["baseline","first rest","second rest","f14 split baseline"];
verifiedRows=logical(M.Verified);
assert(all(ismember(lower(string(M.ProtocolSource(verifiedRows))),allowedSources)), ...
    'IMPCS:CalibrationManifest','Verified interval has an unauthorized protocol source.');
M=M(verifiedRows,:);
if isempty(M), return; end
assert(isfolder(C.Data.RawRoot),'IMPCS:CalibrationRaw','Configured raw root not found.');
S=impcs.data.discover_sessions(C.Data.RawRoot);
allRows=cell(0,1);
for k=1:height(M)
    sid=string(M.SubjectID(k));
    a=cal_time(M.StartTime(k)); b=cal_time(M.EndTime(k));
    assert(~isnat(a)&&~isnat(b)&&b>a,'IMPCS:CalibrationManifest','Invalid interval for %s.',char(sid));
    match=string(S.SubjectID)==sid & string(S.Scenario)=="STRESS";
    if ismember('SessionKey',string(M.Properties.VariableNames)) && strlength(string(M.SessionKey(k)))>0
        match=match & string(S.SessionKey)==string(M.SessionKey(k));
    elseif ismember('SessionPart',string(M.Properties.VariableNames))
        match=match & string(S.SessionPart)==string(M.SessionPart(k));
    end
    
if ismember("RawSubjectFolder",string(M.Properties.VariableNames))
    rawFolder = string(M.RawSubjectFolder(k));
    if ~ismissing(rawFolder) && strlength(strtrim(rawFolder)) > 0
        match = match & ...
            string(S.RawSubjectFolder) == rawFolder;
    end
end
    idx=find(match);
        assert(numel(idx)==1,'IMPCS:CalibrationSessionMap', ...
        'Manifest interval for %s does not map to exactly one raw session.',char(sid));
    session=S(idx,:);
   calibration_debug_log(C,"START load_session_signals | Subject=" + ...
    sid + " | Interval=" + string(k) + "/" + string(height(M)) + ...
    " | Session=" + string(session.SessionKey));

tLoad = tic;
sig = impcs.data.load_session_signals(char(session.Folder),session,C);

calibration_debug_log(C,"END load_session_signals | Subject=" + ...
    sid + " | Interval=" + string(k) + ...
    " | Seconds=" + string(toc(tLoad)));
    au=a; bu=b; au.TimeZone='UTC'; bu.TimeZone='UTC';
    offA=posixtime(au)-sig.SessionStart; offB=posixtime(bu)-sig.SessionStart;
    assert(offA>=0 && offB>offA,'IMPCS:CalibrationTime','Interval outside recording for %s.',char(sid));
    I=table(offA,offB,"Rest",'VariableNames',{'StartOffsetSeconds','EndOffsetSeconds','StateLabel'});
   calibration_debug_log(C,"START extract_session | Subject=" + ...
    sid + " | Interval=" + string(k) + "/" + string(height(M)));

tExtract = tic;

try
    rows = impcs.features.extract_session(sig,I,session,C);
catch ME
    calibration_debug_log(C,"ERROR extract_session | Subject=" + ...
        sid + " | Interval=" + string(k) + ...
        " | Seconds=" + string(toc(tExtract)) + ...
        " | Error=" + string(ME.identifier) + ...
        " | Message=" + string(ME.message));
    rethrow(ME);
end

calibration_debug_log(C,"END extract_session | Subject=" + ...
    sid + " | Interval=" + string(k) + ...
    " | Seconds=" + string(toc(tExtract)) + ...
    " | Windows=" + string(numel(rows)));
   if ~isempty(rows)
        calibration_debug_log(C,"START vertcat_rows | Subject=" + ...
            sid + " | Interval=" + string(k) + ...
            " | Windows=" + string(numel(rows)));

        tMerge = tic;
        U = vertcat(rows{:});

        calibration_debug_log(C,"END vertcat_rows | Subject=" + ...
            sid + " | Interval=" + string(k) + ...
            " | Seconds=" + string(toc(tMerge)));

        allRows{end+1,1} = U;
       
    end
end
if isempty(allRows), return; end
calibration_debug_log(C,"START final_vertcat | Tables=" + ...
    string(numel(allRows)));

tFinalMerge = tic;
Cal = vertcat(allRows{:});
Cal = struct2table(Cal);

calibration_debug_log(C,"END final_vertcat | Seconds=" + ...
    string(toc(tFinalMerge)) + ...
    " | Windows=" + string(height(Cal)));
% Keep only unique windows and first N chronologically for each subject.
calibration_debug_log(C,"START sortrows | Windows=" + ...
    string(height(Cal)));

tSort = tic;
fprintf('CAL_TYPE=%s | SIZE=%s | IS_TABLE=%d\n',class(Cal),mat2str(size(Cal)),istable(Cal));
Cal = sortrows(Cal,["SubjectID","AbsoluteWindowStart"]);
calibration_debug_log(C,"END sortrows | Seconds=" + ...
    string(toc(tSort)));
calibration_debug_log(C,"START dedup | Windows=" + ...
    string(height(Cal)));

tDedup = tic;

key = string(Cal.SubjectID) + "|" + ...
    string(Cal.AbsoluteWindowStart);

Cal = Cal(~duplicated(key),:);

calibration_debug_log(C,"END dedup | Seconds=" + ...
    string(toc(tDedup)) + ...
    " | Windows=" + string(height(Cal)));
sids=unique(string(Cal.SubjectID),'stable'); keep=false(height(Cal),1);
N=C.Calibration.InitialRestWindows;
for i=1:numel(sids)
    ix=find(string(Cal.SubjectID)==sids(i));
    if numel(ix)>=N, keep(ix(1:N))=true; end
end
calibration_debug_log(C,"START final_selection | Windows=" + ...
    string(height(Cal)) + ...
    " | RequiredPerSubject=" + string(N));

tSelection = tic;

Cal = Cal(keep,:);

calibration_debug_log(C,"END final_selection | Seconds=" + ...
    string(toc(tSelection)) + ...
    " | FinalWindows=" + string(height(Cal)));
calibration_debug_log(C,"FUNCTION_COMPLETE | FinalWindows=" + string(height(Cal)));
end
function tf=duplicated(x)
[~,ia]=unique(x,'stable'); tf=true(size(x)); tf(ia)=false;
end
function t = cal_time(x)
    if isdatetime(x)
        t = x;
    elseif isnumeric(x)
        t = datetime(x,'ConvertFrom','posixtime','TimeZone','UTC');
    else
        t = datetime(string(x), ...
            'InputFormat','yyyy-MM-dd HH:mm:ss', ...
            'TimeZone','UTC');
    end

    if isempty(t.TimeZone)
        t.TimeZone = 'UTC';
    end
end
function calibration_debug_log(C,message)
% Optional independent debug diagnostics. Disabled unless explicitly opted in.
% NEVER write to the project root or legacy output directories.
if ~isfield(C.Calibration,'EnableDebugLog') || ...
        ~logical(C.Calibration.EnableDebugLog)
    return;
end
assert(isfield(C,'Paths') && isfield(C.Paths,'Outputs') && ...
       isfield(C.Paths,'Interim'), 'IMPCS:DebugLogPath', ...
       'Isolated output and interim paths are required for debug logging.');
base=char(C.Paths.Outputs);
interim=char(C.Paths.Interim);
assert(startsWith(lower([interim filesep]),lower([base filesep])), ...
    'IMPCS:DebugLogPath', ...
    'Debug log destination must be within the configured isolated output directory.');
assert(isfolder(interim),'IMPCS:DebugLogPath', ...
    'Isolated interim output directory does not exist.');
logFile=fullfile(interim,'calibration_extraction_debug.log');
[fid,msg]=fopen(logFile,'a');
assert(fid>0,'IMPCS:DebugLogOpen', ...
    'Cannot open isolated calibration debug log: %s',msg);
try
    fprintf(fid,'[%s] %s\n', ...
        datestr(now,'yyyy-mm-dd HH:MM:SS'),char(message));
    fclose(fid);
catch ME
    fclose(fid);
    rethrow(ME);
end
end
