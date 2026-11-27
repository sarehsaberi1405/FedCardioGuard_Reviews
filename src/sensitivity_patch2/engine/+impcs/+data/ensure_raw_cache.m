function ensure_raw_cache(C,logFcn)
%ENSURE_RAW_CACHE Reuse raw MAT cache when source files have not changed.
if nargin<2 || isempty(logFcn), logFcn=@(s)fprintf('%s\n',s); end
if ~isfield(C.Data,'UseRawMATCache') || ~logical(C.Data.UseRawMATCache)
    return;
end
cacheFile = char(string(C.Data.RawMATCacheFile));
currentSignature = impcs.data.raw_cache_signature(C.Data.RawRoot);
needsBuild = true;
if isfile(cacheFile)
    try
        loaded = load(cacheFile,'RawCacheMeta');
        if isfield(loaded,'RawCacheMeta') && ...
                isfield(loaded.RawCacheMeta,'Signature') && ...
                string(loaded.RawCacheMeta.Signature)==string(currentSignature)
            needsBuild = false;
        end
    catch
        needsBuild = true;
    end
end
if needsBuild
    impcs.data.build_raw_cache(C,logFcn);
else
    logFcn(['Reusing raw MAT cache: ' cacheFile]);
end
end
