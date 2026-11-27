# IMPCS — remaining-reviewer experiment mapping

**Fixed primary study:** 36 held-out subjects, including S02; 8,860 final test windows; EmergencyOnly GRF policy. The archived primary test set is *never* used to select a new parameter value.

| Reviewer issue | Analysis in this package | Scope and remaining caveat |
|---|---|---|
| R4, one-factor ablation | Matched-window rescoring of all nine retrained ablation arms | Differences in *training populations* naturally remain for NoCalibration. Paired held-out windows are identical. |
| R5, P1-R lambda/rho/n0 | Exact lambda replay; independent retrained rho and n0 variants | Exploratory post-hoc stability tests, not nested hyperparameter selection. |
| R6, GRF centers/widths/weights and missing inputs | One-coordinate variations in emergency context, sensor-quality counterfactual | Cannot prove optimality, lack of overfitting, or behavior of physically cleaned raw signals. |
| R7, beta and context thresholds | Single-coordinate normalized beta perturbations and threshold curves; stress threshold and periodic interval | Fixed protective sending can saturate risk thresholds; report that instead of claiming monotonic adaptation. |
| R8, matched communication budget | 60/70/80/90% retrospective risk-rank vs within-fold random budgets, 100 draws | This is a retrospective *diagnostic*, not deployable online budget-matched policy. Original 36F EqualBudget remains primary. |
| R9, statistical uncertainty | Paired subject-level Wilcoxon and 10-bin one-vs-rest Brier decomposition | Binning residual reported; effects/tests are exploratory, not confirmatory. Existing full bootstrap and per-class files remain authoritative. |
| R3, noninterference | Baseline reproduction guards and prior runtime label-invariance audit | These do not prove threshold selection was independent of all historical test results. |
| R1/R2, novelty/related work | Not solvable by a MATLAB experiment | Requires verified current research bibliography and tight, falsifiable claims. |
| R10, graphics/DOI/repo | Not solvable by parameter sweeps | Requires final 300-dpi/vector figures and an actual archived repository DOI, never a placeholder. |

**Interpretation:** All plots and numerical comparisons from this suite must be explicitly labeled *post-hoc sensitivity analyses*. Do not overwrite or silently replace the fixed full-model results.
