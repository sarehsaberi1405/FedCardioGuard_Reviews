function values = read_tags_cached(path,C)
%READ_TAGS_CACHED Read tag timestamps from the persistent raw MAT cache.
if ~isfield(C.Data,'UseRawMATCache') || ~logical(C.Data.UseRawMATCache)
    values = impcs.data.read_tags(path);
    return;
end
cacheFile = char(string(C.Data.RawMATCacheFile));
if ~isfile(cacheFile)
    values = impcs.data.read_tags(path);
    return;
end
RawCache = impcs.data.get_raw_cache(cacheFile);
idx = find(RawCache.Paths==string(path) & RawCache.Kinds=="tags",1);
if isempty(idx) || ~RawCache.Valid(idx)
    values = impcs.data.read_tags(path);
else
    values = RawCache.Payloads{idx};
end
end
