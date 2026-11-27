function S = set_nested(S,path,value)
%SET_NESTED Set a dotted field path in a nested struct.
parts = cellstr(split(string(path),'.'));
S = setrec(S,parts,value,char(string(path)));
end

function S = setrec(S,parts,value,fullPath)
name = parts{1};
if numel(parts)==1
    S.(name) = value;
    return;
end
if ~isstruct(S) || ~isfield(S,name)
    error('IMPCS:UnknownConfigPath','Unknown configuration path: %s',fullPath);
end
S.(name) = setrec(S.(name),parts(2:end),value,fullPath);
end
