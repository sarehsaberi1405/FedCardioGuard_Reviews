function RawCacheMeta = build_raw_cache(C,logFcn)
%BUILD_RAW_CACHE Parse supported raw CSV files once and store one MAT cache.
if nargin<2 || isempty(logFcn), logFcn=@(s)fprintf('%s\n',s); end
rawRoot = char(string(C.Data.RawRoot));
cacheFile = char(string(C.Data.RawMATCacheFile));
cacheFolder = fileparts(cacheFile);
if ~isfolder(cacheFolder), mkdir(cacheFolder); end

names = ["ACC","BVP","EDA","TEMP","HR","IBI","tags"];
fileNames = names + ".csv";
paths = strings(0,1);
kinds = strings(0,1);
payloads = cell(0,1);
valid = false(0,1);
errors = strings(0,1);

logFcn(['Building raw MAT cache: ' cacheFile]);
for n=1:numel(fileNames)
    files = dir(fullfile(rawRoot,'**',fileNames(n)));
    for i=1:numel(files)
        path = fullfile(files(i).folder,files(i).name);
        paths(end+1,1) = string(path); %#ok<AGROW>
        kinds(end+1,1) = names(n); %#ok<AGROW>
        try
            if names(n)=="tags"
                payloads{end+1,1} = impcs.data.read_tags(path); %#ok<AGROW>
            else
                payloads{end+1,1} = impcs.data.read_empatica(path,names(n)); %#ok<AGROW>
            end
            valid(end+1,1) = true; %#ok<AGROW>
            errors(end+1,1) = ""; %#ok<AGROW>
        catch ME
            payloads{end+1,1} = []; %#ok<AGROW>
            valid(end+1,1) = false; %#ok<AGROW>
            errors(end+1,1) = string(ME.message); %#ok<AGROW>
        end
        if mod(numel(paths),25)==0
            logFcn(sprintf('Cached %d raw files...',numel(paths)));
        end
    end
end

RawCache = struct;
RawCache.Version = "1.0.0";
RawCache.Root = string(rawRoot);
RawCache.Signature = impcs.data.raw_cache_signature(rawRoot);
RawCache.Paths = paths;
RawCache.Kinds = kinds;
RawCache.Payloads = payloads;
RawCache.Valid = valid;
RawCache.Errors = errors;
RawCache.CreatedUTC = string(datetime('now','TimeZone','UTC','Format','yyyyMMdd_HHmmss'));

RawCacheMeta = rmfield(RawCache,{'Payloads'});
save(cacheFile,'RawCache','RawCacheMeta','-v7.3');
logFcn(sprintf('Raw MAT cache ready: %d files (%d valid).',numel(paths),sum(valid)));
end
