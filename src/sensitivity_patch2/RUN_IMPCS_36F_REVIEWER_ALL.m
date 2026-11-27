function RUN_IMPCS_36F_REVIEWER_ALL
% One command for remaining reviewer analyses. MATLAB R2021a.
% The original 36F project, feature table and original results are immutable.
clc;
fprintf('\nPHASE 1/3: MATCHED HOLDOUT ABLATIONS (NO TRAINING)\n');
RUN_IMPCS_36F_MATCHED_ABLATIONS;
fprintf('\nPHASE 2/3: ADDITIONAL STATISTICS (NO TRAINING)\n');
RUN_IMPCS_36F_ADDITIONAL_STATISTICS;
fprintf('\nPHASE 3/3: PARAMETER SENSITIVITY (FAST + CHECKPOINTED SLOW)\n');
RUN_IMPCS_36F_SENSITIVITY;
fprintf('\nCOMPLETE: send IMPCS_36F_SENSITIVITY_SEND_THIS.zip\n');
end
