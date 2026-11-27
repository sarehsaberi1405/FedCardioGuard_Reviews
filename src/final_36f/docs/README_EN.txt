IMPCS 36-subject one-command reviewer evidence package — MATLAB R2021a

Primary design:
- Include S02 in ALL original folds: train on S02 when another subject is held out; evaluate S02 in its own 36th subject-level fold, using cold-start if no verified Rest calibration exists.
- EmergencyOnly is the PROPOSED deployment policy. GRF is inactive in Normal/Elevated and active only in PublicHealthEmergency. AlwaysOn/AlwaysOff are counterfactual comparator policies.
- Physical-session causal grouping excludes experimental Scenario. Runtime policy P2S groups by physical identifiers rather than Scenario or test labels.
- Outer LOSO with nested training-only OOF feedback; no feature selection inside the current primary protocol.
- General Core is explicitly prevented from using the Rest-derived Thermal_Deviation feature.
- Use the independently rebuilt 9370-row feature table and verified recovered f14 manifest from the supplied project, without rerunning signal preprocessing.

To run, unzip to G:\IMPCS_Calibration_Test\IMPCS_36F_Reviewer_OneShot then execute:
cd('G:\IMPCS_Calibration_Test\IMPCS_36F_Reviewer_OneShot')
RUN_IMPCS_36F_ALL

Outputs: G:\IMPCS_Calibration_Test\impcs_36f_reviewer_outputs\IMPCS_36F_ALL_RESULTS_SEND_THIS.zip
Per-fold checkpoints allow recovery from interrupted model training. The project original +impcs and earlier experimental results are not modified.

Main deliverables:
- 36-fold held-out predictions and fold audit including S02
- Classification metrics, per-fold and per-class results
- EmergencyOnly P2S/GRF context decisions and baselines, fixed-population analyses
- Label-invariance and scenario-blind runtime-policy assertions
- Per-subject clustered bootstrap intervals and retrained calibration/temporal/sensor feature ablations

Methodological caveats:
- Retrospective per-fold equal-budget random comparator, not an online random controller.
- Context is externally set; no automatic public-health-emergency detection is evaluated.
- High risk is defined using labels ONLY for post-hoc Stress/Anaerobic retention auditing, not for runtime action.
- No energy, bytes, clinical safety or latency claims.
- Sensor predictor-family ablations do not reproduce alternative raw-signal preprocessing.
- This archive is statically constructed but NOT MATLAB runtime-validated in ChatGPT. R2021a execution evidence is needed before publication claims.
