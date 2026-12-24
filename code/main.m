% Aiyagari with job search and no voluntary quits (Algorithm 1).
% Monthly model at fixed prices. Section 11.2 of the note documents the targets.
%
% INPUTS:
% Edit the switches, parameters, calibration rows, grids and numerical
% settings in Part A (Sections 1-7). The script takes no arguments.
%
% OUTPUTS:
% The workspace contains the solution from solve_model, the scalar objective
% Q and the three reports in Tables. With save_results enabled, the script
% writes solution.mat and CSV tables under results. Enabling plot_results
% as well saves the figures. Optional comparative statics return
% CompStatResults and save comparative_statics.mat when saving is on.

%% ================================================================
%  PART A. MODEL SPECIFICATION AND COMPUTATIONAL SETTINGS
%  ================================================================

%% 1. Initialization and switches
clear,clc,close all

% Run from code. The VFI Toolkit and this repository share a parent folder.
root = fileparts(pwd);
addpath(fullfile(root,'external'))
addpath(genpath(fullfile(fileparts(root),'VFIToolkit-matlab')))

% Computational exercises
calibrate           = false;
comparative_statics = false;

% Reporting
plot_results = false;
save_results = true;
export_latex = true;    % also write tabular environments when saving

%% 2. External parameters and normalization
Params.sigma   = 2;                 % relative risk aversion
Params.r       = 1.02^(1/12) - 1;   % net interest rate
Params.w       = 1;                 % wage per efficiency unit
Params.bU      = 0.50 * Params.w;   % unemployment benefit
Params.delta   = 0.02;              % monthly E-U probability
Params.rho_s   = 0.97;              % persistence of log productivity
Params.sigma_s = 0.05;              % innovation standard deviation
Params.lambda  = 1;                 % units of search effort
Params.eta     = 2;                 % remove this line to estimate eta below

%% 3. Internal parameters
% Row i corresponds to theta_vec(i).
% Use -Inf or Inf for an unrestricted bound.
% Initial values come from the accepted calibration (commit dbe313b).
% The upper bound for beta keeps beta*(1+r) at or below 0.9995.
internal = {
    % Name       Initial                Lower          Upper
    'kappa'      6.1601436928850859     1e-6           Inf
    'beta'       0.99566903816962393    0.90^(1/12)    0.9995/(1+Params.r)
    % 'eta'      2.00                   1.01           5.00
    };

%% 4. Calibration targets
% Each name is a field of ModelMoments.
Params.wealthCut = 1;    % wealth-poor if current assets do not exceed this value
targets = {
    % Name           Target    Weight
    'pUE'             0.30      1.00    % illustrative monthly job-finding rate
    'wealthToIncome'  0.32      1.00    % U.S. SCF, 2016-2025
    % 'pUEpoor'       0.40      0.50
    % 'pUErich'       0.20      0.50
    };

%% 5. Grid specifications
% Assets
Grids.n_a   = 121;
Grids.a_min = 0;     % borrowing limit
Grids.a_max = 60;

% Search effort
Grids.n_h   = 41;
Grids.h_min = 0;     % employed workers must be able to choose zero effort
Grids.h_max = 2;

% Productivity
Grids.n_s = 5;

%% 6. Numerical and optimization options
Options.vfoptions.tolerance  = 1e-8;
Options.vfoptions.maxiter    = 10000;

% Grid interpolation for next-period assets (a prime)
Options.vfoptions.gridinterplayer = 0;   % 1 = on, 0 = off
Options.vfoptions.ngridinterp     = 20;  % extra points per coarse asset interval

% The Toolkit's default search window does not guarantee global convergence.
% Check sensitivity to maxaprimediff before interpreting calibration results.
% Options.vfoptions.maxaprimediff = 40;  % wider window for the 121-point grid

Options.simoptions.tolerance = 1e-11;
Options.simoptions.maxit     = 100000;
Options.checkTolerance       = 1e-6;
Options.boundaryTolerance    = 1e-3;

optimizer_options = optimset('fminsearch');
optimizer_options.Display     = 'iter';
optimizer_options.MaxIter     = 150;
optimizer_options.MaxFunEvals = 300;
optimizer_options.TolX        = 1e-4;
optimizer_options.TolFun      = 1e-8;

%% 7. Comparative statics settings
CompStat.n_points = 11;

% Vary any internal or external parameter. Bounds are in model units.
CompStat.param_ranges = {
    % Name       Lower       Upper
    'kappa'       0.50        1.50
    % 'beta'      0.9930      0.9978
    % 'sigma'     1.00        4.00
    % 'bU'        0.30        0.70
    % 'eta'       1.20        3.00
    };

% Leave empty to plot all calibration targets in their original order.
CompStat.moment_names = {
    % 'pUE'
    % 'wealthToIncome'
    % 'U'
    % 'consumption'
    % 'meanSearchU'
    };

%% ================================================================
%  PART B. SOLUTION AND CALIBRATION
%  ================================================================

%% 8. Prepare calibration inputs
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

%% 9. Construct grids
Grids = create_grids(Params,Grids);    % the productivity process is fixed here

%% 10. Solve at initial parameter values
theta_vec = theta0_vec;
Params = update_params(Params,theta_vec,internal_param_names_vec);

timer = tic;
[ModelMoments,V,Policy,stationary_dist,Diagnostics] = solve_model(Params,Grids,Options);
solve_time = toc(timer);
fprintf('Model solution time = %.2f seconds\n',solve_time)

[Q,fit_table] = compute_distance(ModelMoments,target_names_vec,data_moments_vec,weights_vec);

%% 11. Optional calibration
exitflag = [];
if calibrate
    disp('Initial fit')
    disp(fit_table)
    if ~isfinite(Q)
        error('Check the initial fit and the mass of each targeted group.')
    end
    objective = @(theta_vec) objective_function( ...
        theta_vec,Params,Grids,Options,Calibration);

    timer = tic;
    [theta_vec,q_min,exitflag,Output] = fminsearchbnd( ...
        objective,theta0_vec,lb_vec,ub_vec,Calibration.Optimizer);
    calibration_time = toc(timer);

    fprintf('Calibration time = %.2f seconds\n',calibration_time)
    fprintf('Number of iterations = %d\n',Output.iterations)
    fprintf('Number of function evaluations = %d\n',Output.funcCount)
    fprintf('Average time per evaluation = %.2f seconds\n', ...
        calibration_time/Output.funcCount)
    fprintf('Optimizer exit flag = %d, objective = %.6g\n',exitflag,q_min)
    if exitflag <= 0
        warning('The optimizer did not converge. The results below are provisional.')
    end

    % Recover the policies and distribution at the returned parameter vector.
    Params = update_params(Params,theta_vec,internal_param_names_vec);
    [ModelMoments,V,Policy,stationary_dist,Diagnostics] = solve_model(Params,Grids,Options);
    [Q,fit_table] = compute_distance(ModelMoments,target_names_vec,data_moments_vec,weights_vec);
end

%% 12. Optional comparative statics
CompStatResults = [];
if comparative_statics
    CompStatResults = run_comparative_statics(Params,Grids,Options,Calibration,CompStat);
end

%% ================================================================
%  PART C. RESULTS
%  ================================================================

%% 13. Generate and display tables
Tables = make_tables(Calibration,theta_vec,ModelMoments,fit_table);
disp(Tables.Parameters)
disp(Tables.Fit)
disp(Diagnostics)
fprintf('Q = %.6g, unemployment = %.4f, implied = %.4f\n', ...
    Q,ModelMoments.U,Diagnostics.impliedU)

%% 14. Generate figures
Figures = struct();
if plot_results
    Figures = make_figures(Params,Grids,Policy,ModelMoments,CompStatResults);
end

%% 15. Save results
results = fullfile(root,'results');
if save_results
    write_results(Tables,Figures,results,export_latex)

    % Keep the original table names available to existing MAT-file readers.
    parameter_report = Tables.Parameters;
    save(fullfile(results,'solution.mat'),'Params','Grids','Options','Calibration', ...
        'ModelMoments','V','Policy','stationary_dist','Diagnostics','Q', ...
        'Tables','fit_table','parameter_report','exitflag')
    if comparative_statics
        save(fullfile(results,'comparative_statics.mat'),'CompStatResults')
    end
end
