function T = prepare(C)
if C.Data.UseExistingFeatureTable
    loaded = load(C.Data.ProcessedFeatureFile);
    assert(isfield(loaded,'FeatureTable'),'IMPCS:FeatureVariable', ...
        'The MAT file must contain a table named FeatureTable.');
    T = loaded.FeatureTable;
else
    impcs.data.ensure_raw_available(C);

    if isfield(C.Data,'UseRawMATCache') && logical(C.Data.UseRawMATCache)
        impcs.data.ensure_raw_cache(C);
    end

    useAutoFeatureCache = isfield(C.Data,'UseAutoFeatureCache') && ...
        logical(C.Data.UseAutoFeatureCache);
    cacheFile = '';
    if useAutoFeatureCache
        [cacheFile,cacheKey] = impcs.data.feature_cache_file(C); %#ok<ASGLU>
        if isfile(cacheFile)
            loaded = load(cacheFile,'FeatureTable');
            if isfield(loaded,'FeatureTable')
                fprintf('Reusing scenario feature cache: %s\n',cacheFile);
                T = loaded.FeatureTable;
                T = impcs.data.validate_feature_table(T,C);
                return;
            end
        end
    end

    T = impcs.data.build_from_raw(C);
    FeatureTable = T; %#ok<NASGU>
    save(C.Data.ProcessedFeatureFile,'FeatureTable','-v7.3');
    if useAutoFeatureCache
        save(cacheFile,'FeatureTable','-v7.3');
        fprintf('Saved scenario feature cache: %s\n',cacheFile);
    end
end
T = impcs.data.validate_feature_table(T,C);
end
