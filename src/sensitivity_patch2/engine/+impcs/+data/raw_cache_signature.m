function signature = raw_cache_signature(rawRoot)
%RAW_CACHE_SIGNATURE Fast metadata fingerprint of supported raw data files.
patterns = ["ACC.csv","BVP.csv","EDA.csv","TEMP.csv","HR.csv","IBI.csv","tags.csv"];
records = strings(0,1);
for p=1:numel(patterns)
    files = dir(fullfile(rawRoot,'**',patterns(p)));
    for i=1:numel(files)
        fullPath = fullfile(files(i).folder,files(i).name);
        rel = erase(string(fullPath),string(rawRoot));
        records(end+1,1) = rel + "|" + string(files(i).bytes) + "|" + ...
            string(sprintf('%.12f',files(i).datenum)); %#ok<AGROW,DATNM>
    end
end
records = sort(records);
textValue = char(strjoin(records,sprintf('\n')));
engine = java.security.MessageDigest.getInstance('SHA-256');
engine.update(uint8(textValue));
hash = typecast(engine.digest(),'uint8');
hexMatrix = dec2hex(hash(1:12),2).';
signature = lower(string(hexMatrix(:).'));
end
