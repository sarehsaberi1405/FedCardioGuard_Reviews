function values = read_tags(path)
%READ_TAGS Read absolute tag timestamps from tags.csv.
if ~isfile(path)
    values = zeros(0,1);
    return;
end
lines = strip(readlines(path));
lines = lines(strlength(lines)>0);
if isempty(lines)
    values = zeros(0,1);
    return;
end
values = NaN(numel(lines),1);
for i=1:numel(lines)
    numericValue = str2double(lines(i));
    if isfinite(numericValue)
        values(i) = numericValue;
    else
        parsed = datetime(lines(i),'InputFormat','yyyy-MM-dd HH:mm:ss', ...
            'TimeZone','UTC');
        values(i) = posixtime(parsed);
    end
end
assert(all(isfinite(values)) && all(diff(values)>0), ...
    'IMPCS:TagTimes','Invalid or unordered tag times in %s.',path);
end
