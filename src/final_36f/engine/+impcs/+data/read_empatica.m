function signal = read_empatica(path,name)
fid=fopen(path,'r');
assert(fid>=0,'IMPCS:SignalOpen','Cannot open signal: %s',path);
cleaner=onCleanup(@()fclose(fid)); %#ok<NASGU>
firstLine=fgetl(fid); secondLine=fgetl(fid);
assert(ischar(firstLine),'IMPCS:EmptySignal','Empty signal: %s',path);
startToken=string(strtrim(split(string(firstLine),','))); startToken=startToken(1);
startTime=parse_start(startToken);
if name=="IBI"
    values=readmatrix(path,'NumHeaderLines',1);
    values=values(:,1:min(2,size(values,2)));
    values=values(all(isfinite(values),2),:);
    signal.StartTime=startTime; signal.SampleRate=NaN;
    if size(values,2)<2
        signal.Time=zeros(0,1); signal.Value=zeros(0,1);
    else
        signal.Time=values(:,1); signal.Value=values(:,2);
    end
else
    rateToken=string(strtrim(split(string(secondLine),','))); sampleRate=str2double(rateToken(1));
    assert(isfinite(sampleRate)&&sampleRate>0,'IMPCS:SampleRate','Invalid sample rate: %s',path);
    values=readmatrix(path,'NumHeaderLines',2);
    values=values(:,any(isfinite(values),1));
    signal.StartTime=startTime; signal.SampleRate=sampleRate;
    signal.Time=(0:size(values,1)-1)'/sampleRate; signal.Value=values;
end
end

function value=parse_start(token)
value=str2double(token);
if isfinite(value), return; end
formats=["yyyy-MM-dd HH:mm:ss","yyyy-MM-dd'T'HH:mm:ss", ...
    "dd-MMM-yyyy HH:mm:ss","MM/dd/yyyy HH:mm:ss"];
for f=formats
    try
        d=datetime(token,'InputFormat',f,'TimeZone','UTC'); value=posixtime(d);
        if isfinite(value), return; end
    catch
    end
end
error('IMPCS:StartTime','Unrecognized recording start time: %s',token);
end

