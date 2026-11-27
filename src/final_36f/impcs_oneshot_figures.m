function impcs_oneshot_figures(C,M,dirPath)
% All figures are generated from verified primary 36-fold output summaries.
labels=cellstr(string(C.Core));
f=figure('Visible','off','Color','w');
bar([C.Accuracy C.MacroF1]);
set(gca,'XTick',1:numel(labels),'XTickLabel',labels);
ylabel('Score');ylim([0 1]);legend({'Accuracy','Macro-F1'},'Location','best');
title('IMPCS 36-subject LOSO: classification performance');
grid on;
print(f,fullfile(dirPath,'fig_classification_36f.png'),'-dpng','-r180');close(f);
contexts=["Normal","Elevated","PublicHealthEmergency"];
selected=["EmergencyOnly","AlwaysOff","AlwaysOn","RandomFoldBudget"];
f=figure('Visible','off','Color','w');
hrr=zeros(numel(contexts),numel(selected));tr=hrr;
for i=1:numel(contexts)
    for j=1:numel(selected)
        q=M(M.ContextMode==contexts(i) & M.Policy==selected(j),:);
        assert(height(q)==1);
        hrr(i,j)=q.HighRiskRetention;
        tr(i,j)=q.TransmissionReduction;
    end
end
bar(hrr);set(gca,'XTick',1:3,'XTickLabel',cellstr(contexts));
ylim([0 1]);ylabel('High-risk retention');
legend(cellstr(selected),'Location','bestoutside');
title('Context-dependent high-risk retention');grid on;
print(f,fullfile(dirPath,'fig_context_hrr_36f.png'),'-dpng','-r180');close(f);
f=figure('Visible','off','Color','w');
for j=1:numel(selected)
    plot(tr(:,j),hrr(:,j),'-o','LineWidth',1.2);hold on;
end
hold off; xlabel('Transmission reduction');ylabel('High-risk retention');
xlim([0 1]);ylim([0 1]);legend(cellstr(selected),'Location','bestoutside');
title('Transmission / high-risk-retention operating points');grid on;
print(f,fullfile(dirPath,'fig_transmission_tradeoff_36f.png'),'-dpng','-r180');close(f);
end
