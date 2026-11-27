function id = config_fingerprint(C)
textValue = jsonencode(C);
engine = java.security.MessageDigest.getInstance('SHA-256');
engine.update(uint8(textValue));
hash = typecast(engine.digest(),'uint8');
% Use only character/numeric operations here. In some MATLAB releases,
% compose/join can receive or return a cell array and fail before an
% experiment directory and diagnostic log have been created.
hexMatrix = dec2hex(hash(1:6),2).';
id = lower(string(hexMatrix(:).'));
end
