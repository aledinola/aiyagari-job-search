# Working on this repository

Read README.md and the relevant sections of docs/aiyagari_job_search.tex before changing the model. Section 12 describes the computational design.

- Keep the baseline at fixed prices, without voluntary quits. Use monthly units.
- Use code/main.m as the entry point for parameters, calibration tables, grids and switches. Keep solve_model independent of targets and optimization.
- Keep the employment order [unemployed, employed]. Recompute pi_semiz inside solve_model at every candidate. Supply the same array to the Toolkit solver and distribution routines.
- Preserve the baseline Params when evaluating a candidate. Update a local copy by field name. Keep parameter and moment order independent.
- Treat all calibration inputs as illustrative unless a source is documented. Do not interpret an optimizer exit flag as evidence of identification.
- Keep the VFI Toolkit external. Retain the license with fminsearchbnd.
- After completing and testing a major change, commit and push all relevant changes to GitHub unless explicitly instructed otherwise.
- Commit and push all model outputs under `results/` to GitHub. The only exception is `.mat` files. This applies to new output formats and subfolders, including LaTeX tables and comparative statics figures.
- Recompile and check the PDF when changing the note.
- When testing, start with a single solve and inspect Section 12.8 diagnostics. State which checks ran and whether MATLAB and a compatible GPU were available.

## Running the model and reproducibility

- Apply requested settings directly in `code/main.m`. From `code/`, run that script in MATLAB batch mode with logging enabled.
- Leave the settings used for the run in `main.m`, including after comparative statics, unless the user explicitly asks to restore them.
- Verify that the code and settings you publish reproduce the results from that run. Commit and push `main.m`, the execution log and all relevant model outputs together, excluding `.mat` files.
- Reserve scripts in `scratch/` for debugging, isolated checks and explicitly requested temporary experiments. Keep build files and duplicate verification outputs there as well.

## MATLAB execution logs

- Save a separate log for each baseline solve, calibration, comparative statics exercise, simulation and benchmark. Short inspections, static analysis and small tests may skip logging.
- Create `logs/` at the repository root if needed. From `code/`, use `matlab -wait -logfile "../logs/<exercise>_<yyyyMMdd_HHmmss>.log" -batch "main"` on Windows. Use the actual exercise and timestamp, for example `calibration_20261224_151230.log`. Keep logging outside the MATLAB scripts.
- Check the process exit status, warnings, errors and solution diagnostics. For calibration, check the optimizer exit flag and final fit even when MATLAB exits successfully.
- Review execution logs for sensitive information, commit and push them to GitHub, and include a direct link to each log when reporting the run. Keep previous logs available for comparison.

## Simplicity and refactoring

- Prefer the simplest correct implementation that satisfies the current requirements. Prioritize readability and make the economic and computational logic easy to follow.
- Before extending existing functionality, consider whether the existing implementation can be simplified, replaced or removed.
- Avoid unnecessary abstractions, helper functions, configuration switches, defensive checks and backward-compatibility mechanisms introduced for hypothetical future requirements.
- When replacing an implementation, remove obsolete code, redundant arguments and intermediate variables that are no longer needed.
- During dedicated refactoring sessions, actively reconsider the existing architecture. Question whether each function, argument, data structure and computational step still serves a useful purpose.
- Prefer explicit, straightforward code when it is easier to understand. Simplicity does not necessarily mean fewer lines of code.
- Preserve numerical correctness, economically meaningful validation and required interfaces. Verify that refactoring preserves the intended behavior.

## Consistency between the model note and MATLAB code

- The economic model must be consistent between the note and the code.
  This includes preferences, constraints, timing, state variables,
  decision variables, transition probabilities and moment definitions.
- The general computational and calibration framework must also be
  consistent. In particular, the note and the code must agree on how
  internal parameters, calibration targets, weights and the objective
  function are specified.
- The specific calibration exercise is allowed to differ. The choice
  of internally calibrated parameters, targeted moments, initial
  guesses, parameter bounds, empirical targets and weights may change
  across experiments.
- Treat calibration specifications in the note as illustrative examples
  unless explicitly stated otherwise. Do not flag differences in these
  specifications as inconsistencies or automatically synchronize them
  between the note and the code.

## Comparative statics and reporting

- Keep Section 7 of `main.m` independent of the calibration lists. Select internal or external parameters by name and use all targets only when the moment list is empty.
- Change one parameter at a time on a local copy of the solved baseline. Hold the remaining parameter values fixed and rebuild dependent grids when needed. Do not recalibrate inside a sweep.
- Preserve array order (grid point, moment, parameter) and plot moments in rows and parameters in columns. Match empirical values by name and omit target lines for untargeted moments.
- Keep table creation, plotting and export independent of the solver. Check that the saved solution and matching comparative statics file suffice to regenerate reports.

## Extending the calibration

Edit the `internal` and `targets` cell arrays in Part A of [main.m](code/main.m). In Part B, [set_calibration.m](code/set_calibration.m) validates the rows and builds `Calibration.Internal` and `Calibration.Targets`. Keep the rows easy to read and edit. Derive vector lengths and ordering from the tables. Avoid parameter-specific switches, hard-coded indices and one-to-one pairings between parameters and moments.

| Requested change | Where to edit |
| --- | --- |
| Estimate an existing parameter or change its initial guess or bounds | `main.m`, Sections 2–3 |
| Target an existing model moment or change a data value or weight | `main.m`, Section 4 |
| Compute a new untargeted moment or revise a moment definition | `solve_model.m`, Sections 5–6 |
| Add a new model moment and target it | `solve_model.m`, then `main.m` |
| Change the distance metric | `compute_distance.m` |

Keep `update_params.m`, `objective_function.m` and `compute_distance.m` generic. Change them only when the calibration method itself requires it.

### Internal parameters

- Use `Calibration.Internal` as the sole list of estimated parameters. Remove the fixed assignment from Section 2 and add one row to `internal` with the exact `Params` field name, initial guess, lower bound and upper bound. Use `-Inf` or `Inf` for an unrestricted side. For example, to estimate `eta`, remove `Params.eta = 2` and uncomment its row.
- Trace how the parameter enters the model. Recompute any dependent quantities for each candidate. For example, `lambda` and `delta` already enter `pi_semiz` inside the solver. Estimating `rho_s` or `sigma_s` also requires initializing the parameter before grid construction and rebuilding the productivity grid and transition matrix for each candidate. Keep unrelated grids fixed.

### Data targets and model moments

- Use `Calibration.Targets` as the sole list of targets and weights. Each row of `targets` contains the exact `ModelMoments` field name, data value and nonnegative weight. Pass the three columns separately to `compute_distance`. Relative deviations require nonzero data values. Document the source, units, frequency, population and any sample restrictions. Never invent empirical values.
- Check [solve_model.m](code/solve_model.m) first. For example, `assets` already exists, so targeting it requires only a new target row. Compute all defined moments independently of which ones are targeted.
- For a new aggregate, add the individual outcome to `FnsToEvaluate` in Section 5. Section 6 copies each Toolkit mean into `ModelMoments` automatically. Form ratios and conditional moments there, **before** `if nargout > 1`. The objective requests only one output.
- For example, to compute mean assets among unemployed workers, add `FnsToEvaluate.assetsU = @(h,ap,a,e,s) a*(1-e);` in Section 5 and `ModelMoments.meanAssetsU = ModelMoments.assetsU / ModelMoments.U;` in Section 6. Check that the group has positive mass. Target `meanAssetsU` only if requested.

### Identification and verification

- Flag redundant targets or weakly identified parameters. Preserve the requested specification and explain the concern. Without observed effort or a restriction fixing its units, only `kappa / lambda^eta` matters for a given `eta`. In the stationary two-state model, the E–U and U–E rates already imply unemployment.
- Check the initial fit by name and inspect each weighted contribution. Verify that new targets are available from a one-output solve and agree with their full-solution values. When assessing identification, vary each new internal parameter and examine how the targeted moments respond. Check grid sensitivity before interpreting a flat response.
