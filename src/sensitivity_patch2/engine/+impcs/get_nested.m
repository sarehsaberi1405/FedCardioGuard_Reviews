function value = get_nested(S,path)
%GET_NESTED Read a dotted field path from a nested struct.
parts = cellstr(split(string(path),'.'));
value = S;
for i = 1:numel(parts)
    name = parts{i};
    if ~isstruct(value) || ~isfield(value,name)
        error('IMPCS:UnknownConfigPath','Unknown configuration path: %s',char(string(path)));
    end
    value = value.(name);
end
end
