function signal = read_empatica_cached(path,name,C)
%READ_EMPATICA_CACHED Read a sensor from the persistent raw MAT cache.
if ~isfield(C.Data,'UseRawMATCache') || ~logical(C.Data.UseRawMATCache)
    signal = impcs.data.read_empatica(path,name);
    return;
end
cacheFile = char(string(C.Data.RawMATCacheFile));
if ~isfile(cacheFile)
    signal = impcs.data.read_empatica(path,name);
    return;
end
RawCache = impcs.data.get_raw_cache(cacheFile);
idx = find(RawCache.Paths==string(path) & RawCache.Kinds==string(name),1);
if isempty(idx) || ~RawCache.Valid(idx)
    signal = impcs.data.read_empatica(path,name);
else
    signal = RawCache.Payloads{idx};
end
end
