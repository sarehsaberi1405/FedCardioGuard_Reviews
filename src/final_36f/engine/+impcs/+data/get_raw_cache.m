function RawCache = get_raw_cache(cacheFile)
%GET_RAW_CACHE Load the raw MAT cache once per MATLAB session.
persistent loadedFile loadedStamp cached
cacheFile = char(string(cacheFile));
info = dir(cacheFile);
stamp = NaN;
if ~isempty(info), stamp=info.datenum; end %#ok<DATNM>
if isempty(cached) || ~strcmp(loadedFile,cacheFile) || ~isequaln(loadedStamp,stamp)
    S = load(cacheFile,'RawCache');
    assert(isfield(S,'RawCache'),'IMPCS:RawCacheVariable', ...
        'Raw cache file does not contain RawCache: %s',cacheFile);
    cached = S.RawCache;
    loadedFile = cacheFile;
    loadedStamp = stamp;
end
RawCache = cached;
end
