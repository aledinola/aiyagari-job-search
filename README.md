# Aiyagari with endogenous job search

A monthly, infinite-horizon model of savings and job search without voluntary quits. The aim is to explore how wealth affects search effort and which empirical moments identify search costs. Prices are fixed in this version.

[Read the model and algorithms (PDF)](docs/aiyagari_job_search.pdf) · [LaTeX source](docs/aiyagari_job_search.tex) · [Main script](code/main.m)

**Status.** Initial MATLAB implementation. The numerical inputs are illustrative. The solver and calibration have not yet been run in MATLAB.

## Getting started

1. Install MATLAB with Parallel Computing Toolbox and a supported GPU. The infinite-horizon semi-exogenous solver used here requires a GPU.
2. Install the [VFI Toolkit for MATLAB](https://github.com/vfitoolkit/VFIToolkit-matlab) separately. Use a version with the three `_InfHorz` routines called in [solve_model.m](code/solve_model.m). The interfaces were checked against [this revision](https://github.com/vfitoolkit/VFIToolkit-matlab/tree/262d3df22d5581f1f8ecee3d7227f67203ce6344).
3. Add the Toolkit and its subfolders to your MATLAB path, or set the environment variable `VFI_TOOLKIT_PATH` to its root folder.
4. In MATLAB, from the repository root, run

```matlab
run('code/main.m')
```

The default run solves once at the initial parameter vector. Inspect the numerical diagnostics before fitting any targets. Each run with saving enabled replaces the previous local output. Generated results are ignored by Git.

## Calibration and identification

Edit the switches and two tables at the top of [main.m](code/main.m).

| Exercise | calibrate | estimateEta | Parameters and targets |
| --- | --- | --- | --- |
| Initial solution | false | false | Evaluate the baseline guess |
| Baseline calibration | true | false | Fit kappa to the aggregate monthly U–E rate |
| Two-parameter exercise | true | true | Fit kappa and eta using aggregate and wealth-specific U–E rates |

The parameter table specifies the field name, initial guess and bounds. The moment table specifies the model field name, data target and weight. Its rows can be reordered independently of the parameters. The objective sums weighted squared relative deviations. For zero targets add a positive entry in a Scale column. An empty targeted wealth group yields an infinite objective. Check group masses and use a consistent wealth cutoff in model and data.

In the baseline, lambda equals one and eta equals two. Without measured effort, only kappa divided by lambda raised to eta is identified for a given curvature. To change the normalization, fix kappa, replace its row in the parameter table with lambda and check sensitivity to the effort grid. The solver rebuilds the transition array for every candidate. In a stationary two-state model matching both transition rates already pins down unemployment.

## Project layout

| Path | Role |
| --- | --- |
| [code/main.m](code/main.m) | Configure the exercise, solve, calibrate and report |
| [code/create_grids.m](code/create_grids.m) | Asset and effort grids, employment states and Rouwenhorst productivity chain |
| [code/solve_model.m](code/solve_model.m) | Toolkit value function iteration, stationary distribution and moment aggregation |
| [code/ReturnFn.m](code/ReturnFn.m) | Consumption utility and cost of effort |
| [code/update_params.m](code/update_params.m) | Map the ordered candidate vector to a local parameter structure |
| [code/objective_function.m](code/objective_function.m) | Evaluate a candidate without changing the baseline |
| [code/compute_distance.m](code/compute_distance.m) | Match moments by name and report each contribution |
| [code/check_solution.m](code/check_solution.m) | Check mass, feasibility, flows, unemployment and grid boundaries |
| [docs/](docs/) | Model, identification discussion and pseudocode |
| [external/](external/) | Bounded Nelder–Mead optimizer and license |
| [results/](results/) | Local solution, figures and CSV tables |

### Solver interface

```matlab
[ModelMoments,V,Policy,StationaryDist,Diagnostics] = solve_model(Params,Grids,Options);
```

States are ordered by assets, employment (unemployed first) and productivity. Policy contains Toolkit indices plus effort, next assets and consumption in levels. The transition array has dimensions 2 × 2 × number of effort points. The first two dimensions index current and next employment.

Check the mass at the largest asset and effort grid points and repeat with finer grids. The discrete effort policy can make the objective flat over intervals. Inspect individual moment contributions and try several starting values before interpreting an optimizer exit flag.

## Dependencies and attribution

[John D’Errico’s fminsearchbnd](https://www.mathworks.com/matlabcentral/fileexchange/8277-fminsearchbnd-fminsearchcon) is included with its [license](external/fminsearchbnd_License.txt). The source and license were obtained from [HystLab](https://github.com/greigpaterson/HystLab/tree/5d77ee01200ce467768d68c9be48bcba7c38949a). The VFI Toolkit is maintained separately.

To rebuild the note, run `pdflatex aiyagari_job_search.tex` from `docs/` twice, or until references resolve.
