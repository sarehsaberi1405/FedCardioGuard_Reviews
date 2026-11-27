# IMPCS — final 36-fold reviewer evidence (release candidate; NOT an archived release)

This directory is a **staging package** assembled from the user-executed MATLAB R2021a results and code. It is not a claim that a clean-machine end-to-end rerun or GitHub/Zenodo release has been verified. Keep it on a review branch until inspected.

## Authoritative protocol
- 36 subject-held-out LOSO folds: S01–S18, f01–f18, including **S02 in the primary 36-fold evaluation**, 8,860 held-out windows; 167 S02 test windows with ColdStart.
- All primary classification and communication metrics are in `results/primary_36f/`.
- The **EmergencyOnly** primary communication policy activates GRF only in `PublicHealthEmergency`. GRF is off in `Normal` and `Elevated`; AlwaysOn/AlwaysOff are comparative policies, not the primary deployment setting.
- P1-R OOF feedback excludes the held-out test subject. `Scenario` is not used as a runtime predictor or physical-session grouping key.
- High-risk = Stress or Anaerobic is an **evaluation label**, never used for runtime send decisions. It is not a clinically validated severity endpoint.
- Communication data are window/send proxies, not measured network bytes, latency, energy, packet loss or clinical outcomes.
- No pre-final 35-fold results are included in this release staging package.

## Reproduction
Requires MATLAB **R2021a**, separately downloaded PhysioNet wearable dataset v1.0.1 (DOI: 10.13026/he0v-tf17), and the source-project code/dependencies. `src/final_36f` is the exact reviewer one-shot code package used in this study; `src/sensitivity_patch2` contains the corrected sensitivity scripts. See the `docs/README_EN.txt` under `src/final_36f` for the original run layout. The current runner hardcodes a Windows project directory `G:\IMPCS_Calibration_Test`; adapt it only in an isolated copy if necessary and document that change. The cached feature table under `inputs/` avoids a fresh raw-data build but must be examined for data redistribution conditions prior to public upload.

Run primary: `RUN_IMPCS_36F_ALL` from `src/final_36f` in a compatible project layout. Run secondary: `RUN_IMPCS_36F_REVIEWER_ALL` from `src/sensitivity_patch2` after the main outputs exist. The result CSV files and manifests are authoritative as **recorded outputs**, not evidence of a new rerun by this release assembler.

## Publication checklist (not yet complete)
- [ ] Confirm code dependencies and relative paths on a clean MATLAB R2021a installation.
- [ ] Confirm whether `inputs/feature_table.mat` may be redistributed under PhysioNet conditions; omit it if not licensed for redistribution.
- [ ] Record exact Git commit SHA and release tag only after publishing the audited files.
- [ ] Confirm contributors and citation author names in `CITATION.cff`.
- [ ] Archive the actual immutable tagged release and obtain a real DOI from Zenodo.
- [ ] Confirm that all public metrics in the manuscript match `results/primary_36f`, and that supplementary sensitivity results are labeled correctly.
- [ ] Document trained Random Forest model binaries/checkpoint dependencies if complete cold-start reproduction is claimed.

## Notes
`matched_8860_window_retrained_ablations.csv` is the controlled comparison table. The older `NoCalibration` run in the main output used a different number of windows; do not present it as a same-test-window causal comparison. Retrospective equal-budget comparisons cannot be described as prospective communication controllers. `results/sensitivity` excludes bulky checkpoint files, which must be retained privately for audit and can be supplied on request.
