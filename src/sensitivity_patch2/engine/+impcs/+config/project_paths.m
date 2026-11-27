function P = project_paths(root)
P.Root = string(root);
P.Data = fullfile(root,"data");
P.Raw = fullfile(P.Data,"raw");
P.Interim = fullfile(P.Data,"interim");
P.Processed = fullfile(P.Data,"processed");
P.Outputs = fullfile(root,"outputs");
P.Experiments = fullfile(P.Outputs,"experiments");
P.Tables = fullfile(P.Outputs,"tables");
P.Figures = fullfile(P.Outputs,"figures");
fields = fieldnames(P);
for i = 1:numel(fields)
    if ~ismember(fields{i},{'Root','Data'}) && ~isfolder(P.(fields{i}))
        mkdir(P.(fields{i}));
    end
end
end
