# Working on this repository

Read README.md and the relevant sections of docs/aiyagari_job_search.tex before changing the model. Section 12 describes the computational design.

- Keep the baseline at fixed prices, without voluntary quits. Use monthly units.
- Use code/main.m as the entry point for parameters, calibration tables, grids and switches. Keep solve_model independent of targets and optimization.
- Keep the employment order [unemployed, employed]. Recompute pi_semiz inside solve_model at every candidate. Supply the same array to the Toolkit solver and distribution routines.
- Preserve the baseline Params when evaluating a candidate. Update a local copy by field name. Keep parameter and moment order independent.
- Treat all calibration inputs as illustrative unless a source is documented. Do not interpret an optimizer exit flag as evidence of identification.
- Keep the VFI Toolkit external. Retain the license with fminsearchbnd.
- Keep generated results out of Git. Recompile and check the PDF when changing the note.
- When testing, start with a single solve and inspect Section 12.8 diagnostics. State which checks ran and whether MATLAB and a compatible GPU were available.
