function [cacheFile,key] = feature_cache_file(C)
%FEATURE_CACHE_FILE Return cache path for raw-to-window feature preparation.
Spec = struct;
Spec.Data = C.Data;
% Remove cache/storage-only values that do not alter scientific features.
removeData = {'UseExistingFeatureTable','ProcessedFeatureFile','UseRawMATCache', ...
    'RawMATCacheFile','UseAutoFeatureCache','FeatureCacheRoot','DownloadIfMissing', ...
    'DatasetURL'};
for i=1:numel(removeData)
    if isfield(Spec.Data,removeData{i}), Spec.Data=rmfield(Spec.Data,removeData{i}); end
end
Spec.Signal = C.Signal;
Spec.Window = C.Window;
Spec.RawSignature = "";
if isfield(C.Data,'UseRawMATCache') && logical(C.Data.UseRawMATCache) && ...
        isfield(C.Data,'RawMATCacheFile') && isfile(C.Data.RawMATCacheFile)
    try
        rawMeta = load(C.Data.RawMATCacheFile,'RawCacheMeta');
        Spec.RawSignature = string(rawMeta.RawCacheMeta.Signature);
    catch
    end
end
if strlength(Spec.RawSignature)==0
    Spec.RawSignature = impcs.data.raw_cache_signature(C.Data.RawRoot);
end
mode = lower(string(C.Data.ProtocolMode));
if mode=="article-schedule"
    Spec.ProtocolSignature = local_file_signature(C.Data.ArticleWindowScheduleFile);
elseif mode=="manual"
    Spec.ProtocolSignature = local_file_signature(C.Data.ProtocolFile);
else
    Spec.ProtocolSignature = "raw-tags:" + Spec.RawSignature;
end
key = impcs.config_fingerprint(Spec);
root = char(string(C.Data.FeatureCacheRoot));
if ~isfolder(root), mkdir(root); end
cacheFile = fullfile(root,['feature_table_' char(key) '.mat']);
end

function signature = local_file_signature(path)
path = char(string(path));
if ~isfile(path), signature="missing"; return; end
info = dir(path);
textValue = sprintf('%s|%d|%.12f',path,info.bytes,info.datenum); %#ok<DATNM>
engine = java.security.MessageDigest.getInstance('SHA-256');
engine.update(uint8(textValue));
hash = typecast(engine.digest(),'uint8');
hexMatrix = dec2hex(hash(1:8),2).';
signature = lower(string(hexMatrix(:).'));
end
