function E = environment_info
E.MATLABVersion = string(version);
E.Release = string(version('-release'));
E.Computer = string(computer);
E.TimestampUTC = string(datetime('now','TimeZone','UTC', ...
    'Format','yyyy-MM-dd''T''HH:mm:ss''Z'''));
% Store the function result before dot indexing. MATLAB Online requires
% parentheses for direct function-result indexing (ver().Name), while this
% two-step form is compatible with both older and current releases.
versionInfo = ver;
E.Toolboxes = string({versionInfo.Name});
end
