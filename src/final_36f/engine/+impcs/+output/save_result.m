function save_result(Result,folder,C)
save(fullfile(folder,'result.mat'),'Result','-v7.3');
fid = fopen(fullfile(folder,'config.json'),'w');
cleaner = onCleanup(@() fclose(fid)); %#ok<NASGU>
fprintf(fid,'%s',jsonencode(C,'PrettyPrint',true));
if istable(Result.CoreMetrics), writetable(Result.CoreMetrics,fullfile(folder,'core_metrics.csv')); end
if istable(Result.PolicyMetrics), writetable(Result.PolicyMetrics,fullfile(folder,'policy_metrics.csv')); end
if isfield(Result,'FoldAudit') && istable(Result.FoldAudit)
    writetable(Result.FoldAudit,fullfile(folder,'fold_audit.csv'));
end
end

