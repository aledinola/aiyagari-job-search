# Aiyagari with endogenous job search

A monthly, infinite-horizon model of savings and job search without voluntary quits. The aim is to explore how wealth affects search effort and which empirical moments identify search costs. Prices are fixed in this version.

[Read the model and algorithms (PDF)](docs/aiyagari_job_search.pdf) · [LaTeX source](docs/aiyagari_job_search.tex) · [Main script](code/main.m)

**Baseline calibration.** The [accepted calibration](logs/calibration_20261224_163002.log) estimates `kappa` and `beta` jointly with equal weights on the monthly job-finding rate (0.30, illustrative) and liquid assets relative to annual income (0.32). [Section 11.2 of the model note](docs/aiyagari_job_search.pdf#page=9) documents the U.S. Survey of Consumer Finances calculation.

## Getting started

1. Install MATLAB with Parallel Computing Toolbox and a supported GPU. The infinite-horizon semi-exogenous solver used here requires a GPU.
2. Install the [VFI Toolkit for MATLAB](https://github.com/vfitoolkit/VFIToolkit-matlab) separately. Use a version with the `_InfHorz` routines called in [solve_model.m](code/solve_model.m), including `PolicyInd2Val_InfHorz`. The interfaces were checked against [this revision](https://github.com/vfitoolkit/VFIToolkit-matlab/tree/262d3df22d5581f1f8ecee3d7227f67203ce6344).
3. Place `VFIToolkit-matlab` and `aiyagari-job-search` in the same parent folder. The main script adds the Toolkit, its subfolders and the project's `external` folder to the MATLAB path for the current session.
4. Set MATLAB's current folder to `aiyagari-job-search/code` and run

```matlab
main
```

The default run solves once at the accepted estimates of `kappa` and monthly `beta` and saves the tables in CSV and LaTeX. Calibration, comparative statics and plotting are off.

Every run reports the initial model solution time in seconds. With calibration enabled, the log also reports the optimizer's elapsed time, iteration count, function evaluation count and average seconds per evaluation. The optimizer time excludes the initial and final model solves.

**Baseline results** · [Search effort by assets and productivity (PDF)](results/figures/search_effort.pdf) · [Parameters (CSV)](results/tables/parameters.csv) · [Fit (CSV)](results/tables/fit.csv) · [All model moments (CSV)](results/tables/model_moments.csv)

All three tables describe the solution at the initial parameters, or the final solution when calibration is enabled. `Tables.Parameters` gives internal parameter values and bounds, `Tables.Fit` covers calibration targets, and `Tables.ModelMoments` includes every scalar moment. The first two are also available as `parameter_report` and `fit_table` in `solution.mat`.

| Switch in Section 1 | Default | Effect |
| --- | --- | --- |
| `calibrate` | false | Estimate the internal parameters before any comparative statics |
| `comparative_statics` | false | Vary one parameter at a time using Section 7 |
| `plot_results` | false | Draw the search policy and any comparative statics |
| `save_results` | true | Write three CSVs, `solution.mat`, available PDF figures and any comparative statics array |
| `export_latex` | true | Also write three LaTeX fragments when saving |

Publish every file under [results/](results/) to GitHub except `.mat` files. Keep temporary test runs and build files in the local `scratch/` directory. Saving overwrites the files for the active exercises. Turning an exercise or export off leaves its previous files in place.

**LaTeX tables** · [Parameters](results/latex/parameters.tex) · [Fit](results/latex/fit.tex) · [All model moments](results/latex/model_moments.tex)

## Grid settings

Set the grid bounds in Section 5 of [main.m](code/main.m). The asset grid runs from `a_min` to `a_max`, with more points near the borrowing limit. The baseline sets `a_min = 0`. A negative value allows borrowing. The effort grid is evenly spaced from `h_min` to `h_max`. Keep `h_min = 0` so employed workers can choose zero effort.

`create_grids` builds the asset, effort and employment grids on the CPU. The VFI Toolkit moves them to the GPU when needed. The productivity grid and transition matrix use the Toolkit's default Rouwenhorst settings. The returned value function, policies, stationary distribution and model moments are CPU arrays.

## Asset grid interpolation

Set `Options.vfoptions.gridinterplayer` in Section 6 of [main.m](code/main.m) to 1 (on) or 0 (off, the default). When enabled, `Options.vfoptions.ngridinterp` adds 20 equally spaced choices for next-period assets between each pair of adjacent asset points. This gives 2,521 possible savings choices over the full grid. Current assets and the stationary distribution still use 121 asset points. The effort grid is unchanged.

**Check sensitivity to `maxaprimediff` before interpreting the calibration.** The [infinite-horizon solver](https://github.com/vfitoolkit/VFIToolkit-matlab/blob/262d3df22d5581f1f8ecee3d7227f67203ce6344/ValueFnIter/InfHorz/ValueFnIter_InfHorz.m#L97-L120) searches a window around the coarse-grid optimum. The Toolkit warns that the default window does not guarantee global convergence.

For the current 121-point grid, first solve at fixed parameters with the default window (25 coarse intervals on either side). Then uncomment `Options.vfoptions.maxaprimediff = 40` in `main.m` and solve again with the same parameters and grids. Compare savings and effort policies, the U–E rate and the calibration objective. Save the first results separately before rerunning. Increasing `ngridinterp` refines the spacing within the window, while increasing `maxaprimediff` widens the search.

## Calibration and identification

Edit Part A of [main.m](code/main.m). Section 1 sets the switches and Section 2 fixes external parameters, prices and the search normalization. Edit the `internal` and `targets` cell arrays in Sections 3 and 4. The additional rows are commented out. Sections 5 and 6 set the grids and numerical options.

| Exercise | Changes in main.m |
| --- | --- |
| Solve once | Set `calibrate = false` to solve at the initial guesses. |
| Fit the baseline | Set `calibrate = true` to estimate `kappa` and `beta` jointly. |
| Estimate curvature too | Keep calibration on. Remove the fixed `Params.eta` line and uncomment the `eta`, `pUEpoor` and `pUErich` rows. |
| Change the normalization | In the baseline, replace `Params.lambda = 1` with `Params.kappa = 1` and change the internal parameter name from `'kappa'` to `'lambda'`. |

In Part B, Section 8 calls [set_calibration](code/set_calibration.m) to validate the rows and build `Calibration.Internal` and `Calibration.Targets`. The script adds the optimizer settings and extracts the columns as vectors. The internal parameter table determines the order of the candidate vector, initial guesses and bounds. The target table independently pairs each model moment with its data value and weight. Pass its three columns to the distance function in the same order.

Specify each parameter once, either as a fixed field of `Params` or as a row of `internal`. If a name appears in both places, `set_calibration` stops before solving and lists the conflicting names, even when `calibrate = false`.

Use single quotes for names in both cell arrays, such as `'kappa'` and `'pUE'`. Each `Name` column is a cell array of character vectors. Use `internal_param_names_vec{i}` and `target_names_vec{j}` to retrieve individual field names.

The numeric vector `theta0_vec` holds the initial guesses. The current parameter vector `theta_vec` starts at `theta0_vec` and keeps that value when calibration is off. The bounds `lb_vec` and `ub_vec` follow the same parameter order.

```matlab
Calibration = set_calibration(internal,targets,Params);
Calibration.Optimizer = optimizer_options;

% Internal parameters
internal_param_names_vec = Calibration.Internal.Name;
theta0_vec               = Calibration.Internal.Initial;
lb_vec                   = Calibration.Internal.Lower;
ub_vec                   = Calibration.Internal.Upper;

% Calibration targets
target_names_vec = Calibration.Targets.Name;
data_moments_vec = Calibration.Targets.Target;
weights_vec      = Calibration.Targets.Weight;
[Q,fit_table] = compute_distance(ModelMoments,target_names_vec,data_moments_vec,weights_vec);
```

`compute_distance` reads the named fields of the `ModelMoments` structure into the numeric vector `model_moments_vec`. Its entries follow the same order as `data_moments_vec` and `weights_vec`. The three vectors must have the same length. Relative deviations require nonzero data values. An empty group with positive weight gives an infinite objective.

`fit_table` and `fit.csv` show `Name`, `Target`, `Model`, `RelativeDeviation`, `Weight` and `Contribution` in that order. A relative deviation of `-0.10` means the model value is 10% below a positive target. Each contribution equals the weight times the squared relative deviation.

**Identification.** For a given curvature $\eta$, the two scale parameters enter the model through $\kappa/\lambda^\eta$ when effort is unobserved and its units are unrestricted. When changing the normalization, check the effort grid spacing and upper bound. Keep the wealth cutoff consistent across the model and data. Once both transition rates are matched in steady state, unemployment is an implied moment.

**What stays fixed.** The script builds the asset, effort and productivity grids once. Keep the two parameters of the productivity process external when using this setup. The solver rebuilds the employment transition matrix at each effort point on every call, so changes in `lambda` or `delta` take effect immediately.

## Comparative statics

[View the nine-panel comparative statics figure (PDF)](results/figures/comparative_statics.pdf)

Set `comparative_statics = true` and enable `plot_results` to draw the figure. Section 7 is independent of the calibration lists. Select any scalar parameter from the completed `Params` structure and any scalar moment from `ModelMoments`. For a quick check at the initial guesses, set `calibrate = false` and try

```matlab
CompStat.n_points = 3;
CompStat.param_ranges = {
    'kappa'    0.80    1.20
    'bU'       0.40    0.60
    'rho_s'    0.96    0.98
    };
CompStat.moment_names = {'pUE','wealthToIncome','U'};
```

The ranges are finite levels in model units. An empty `CompStat.moment_names = {}` selects all calibration targets in order. Each point changes one parameter and holds the rest fixed, including benefits when the wage changes. The solver uses the initial or calibrated baseline, without re-estimating any parameters. Varying `rho_s` or `sigma_s` rebuilds the productivity process.

Each sweep runs `n_points × n_params_varied` additional solves, including points that coincide with the baseline. The example above runs nine additional solves. The figure reads the baseline coordinates directly from `Params` and `ModelMoments` in the matching `solution.mat`.

In `results/comparative_statics.mat`, `CompStatResults.moments(i_point,i_mom,i_param)` matches `param_grid(i_point,i_param)`. The example produces a 3 × 3 × 3 array and one figure with three moment rows and three parameter columns. Each row uses the same vertical scale. Only targeted moments have an empirical line. Compare responses over economically meaningful ranges and check grid sensitivity before drawing conclusions about identification.

## Reuse saved results

From `code/`, regenerate reports without solving the model. Use the comparative statics file from the same baseline or leave `CompStatResults` empty.

```matlab
results = fullfile(fileparts(pwd),'results');
load(fullfile(results,'solution.mat'),'Tables','Params','Grids','Policy','ModelMoments')
CompStatResults = [];
% load(fullfile(results,'comparative_statics.mat'),'CompStatResults')
Figures = make_figures(Params,Grids,Policy,ModelMoments,CompStatResults);
write_results(Tables,Figures,results,true)
```

Passing `struct()` instead of figure handles skips PDF export. With LaTeX export enabled, MATLAB writes `parameters.tex`, `fit.tex` and `model_moments.tex` under `results/latex/`. Each contains only a `tabular` environment. Use `\usepackage{booktabs}` in the preamble and set the caption, label and size in your document. For example, from `docs/`

```latex
\begin{table}[htbp]
    \centering
    \caption{Model fit}
    \label{tab:model-fit}
    \small
    \input{../results/latex/fit.tex}
\end{table}
```

## Following the algorithms

[Algorithm 1](code/main.m) solves the model first at the initial guesses. During calibration, [Algorithm 5](code/objective_function.m) calls three functions in order.

1. [update_params](code/update_params.m) copies the baseline and assigns the candidate values by name (Algorithm 3).
2. [solve_model](code/solve_model.m) returns the model moments at that candidate (Algorithm 2).
3. [compute_distance](code/compute_distance.m) compares these moments with the targeted data and returns the scalar objective (Algorithm 4).

After optimization, the main script solves again at the returned parameters to recover the policies, distribution and diagnostics. Part C reports the results from the last solve and handles plotting and saving.

## Project layout

| Path | Role |
| --- | --- |
| [code/main.m](code/main.m) | Configure the exercise, solve, calibrate and report |
| [code/set_calibration.m](code/set_calibration.m) | Validate the rows and build the internal parameter and target tables |
| [code/create_grids.m](code/create_grids.m) | Asset and effort grids, employment states and Rouwenhorst productivity chain |
| [code/solve_model.m](code/solve_model.m) | Toolkit value function iteration, stationary distribution and moment aggregation |
| [code/ReturnFn.m](code/ReturnFn.m) | Consumption utility and cost of effort |
| [code/update_params.m](code/update_params.m) | Map the ordered candidate vector to a local parameter structure |
| [code/objective_function.m](code/objective_function.m) | Evaluate a candidate without changing the baseline |
| [code/compute_distance.m](code/compute_distance.m) | Match moments by name and report each contribution |
| [code/check_solution.m](code/check_solution.m) | Check mass, feasibility, flows, unemployment and grid boundaries |
| [code/run_comparative_statics.m](code/run_comparative_statics.m) | Vary parameters and collect selected moments |
| [code/make_tables.m](code/make_tables.m) | Assemble the three baseline reports |
| [code/make_figures.m](code/make_figures.m) | Plot policy and comparative statics from saved arrays |
| [code/write_results.m](code/write_results.m) | Export CSV files, LaTeX fragments and PDF figures |
| [docs/](docs/) | Model, identification discussion and pseudocode |
| [external/](external/) | Bounded Nelder–Mead optimizer and license |
| [results/](results/) | Published figures, CSV tables, LaTeX fragments and other model outputs. MAT files stay local. |

### Solver interface

```matlab
[ModelMoments,V,Policy,stationary_dist,Diagnostics] = solve_model(Params,Grids,Options);
```

States are ordered by assets, employment (unemployed first) and productivity. Policy contains Toolkit indices plus effort, next assets and consumption in levels. The transition array has dimensions 2 × 2 × number of effort points. The first two dimensions index current and next employment.

Check the mass at the largest asset and effort grid points and repeat with finer grids. The discrete effort policy can make the objective flat over intervals. Inspect individual moment contributions and try several starting values before interpreting an optimizer exit flag.

## Dependencies and attribution

[John D’Errico’s fminsearchbnd](https://www.mathworks.com/matlabcentral/fileexchange/8277-fminsearchbnd-fminsearchcon) is included with its [license](external/fminsearchbnd_License.txt). The source and license were obtained from [HystLab](https://github.com/greigpaterson/HystLab/tree/5d77ee01200ce467768d68c9be48bcba7c38949a). The VFI Toolkit is maintained separately.

To rebuild the note, run `pdflatex aiyagari_job_search.tex` from `docs/` twice, or until references resolve.
