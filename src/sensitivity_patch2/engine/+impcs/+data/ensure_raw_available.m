function ensure_raw_available(C)
if ~isempty(dir(fullfile(C.Data.RawRoot,'**','ACC.csv'))), return; end
zips=dir(fullfile(C.Data.RawRoot,'*.zip'));
if isempty(zips) && C.Data.DownloadIfMissing
    zipPath=fullfile(C.Data.RawRoot, ...
        'wearable-device-dataset-from-induced-stress-and-structured-exercise-sessions-1.0.1.zip');
    fprintf('Downloading the official PhysioNet archive...\n');
    websave(zipPath,C.Data.DatasetURL,weboptions('Timeout',600));
    zips=dir(zipPath);
end
assert(~isempty(zips),'IMPCS:RawArchiveMissing', ...
    'No extracted ACC.csv files or dataset ZIP were found under data/raw.');
zipPath=fullfile(zips(1).folder,zips(1).name);
fprintf('Extracting dataset archive: %s\n',zips(1).name);
unzip(zipPath,C.Data.RawRoot);
assert(~isempty(dir(fullfile(C.Data.RawRoot,'**','ACC.csv'))), ...
    'IMPCS:ExtractionFailed','Dataset extraction produced no ACC.csv files.');
end

