% Aiyagari with job search and no voluntary quits (Algorithm 1).
% Monthly model at fixed prices. All numerical inputs are illustrative.
%
% INPUTS:
% Edit the switches, parameters, calibration rows, grids and numerical
% settings in Part A (Sections 1-6). The script takes no arguments.
%
% OUTPUTS:
% The workspace contains the solution from solve_model, the scalar objective
% Q and the tables fit_table and parameter_report. With save_results enabled,
% the script writes solution.mat and CSV tables under results. Enabling
% plot_results as well saves the search effort figure.

%% ================================================================
%  PART A. MODEL SPECIFICATION AND COMPUTATIONAL SETTINGS
%  ================================================================

%% 1. Initialization and switches
clear,clc,close all

% Run from code. The VFI Toolkit and this repository share a parent folder.
root = fileparts(pwd);
addpath(fullfile(root,'external'))
addpath(genpath(fullfile(fileparts(root),'VFIToolkit-matlab')))

calibrate    = false;    % true to fit the internal parameters
plot_results = true;
save_results = true;

%% 2. External parameters and normalization
Params.beta    = 0.96^(1/12);       % remove this line to estimate beta below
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
% Row i corresponds to theta(i).
% Use -Inf or Inf for an unrestricted bound.
% The upper bound for beta keeps beta*(1+r) at or below 0.9995.
internal = {
    % Name       Initial        Lower          Upper
    'kappa'      1.00           1e-6           Inf
    % 'beta'     0.96^(1/12)    0.90^(1/12)    0.9995/(1+Params.r)
    % 'eta'      2.00           1.01           5.00
    };

%% 4. Calibration targets
% Each name is a field of ModelMoments.
Params.wealthCut = 1;    % wealth-poor if current assets do not exceed this value
targets = {
    % Name           Target    Weight
    'pUE'             0.30      1.00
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

%% ================================================================
%  PART B. SOLUTION AND CALIBRATION
%  ================================================================

%% 7. Prepare calibration inputs
Calibration = set_calibration(internal,targets,Params);
Calibration.Optimizer = optimizer_options;

internal_param_names = Calibration.Internal.Name;
theta0               = Calibration.Internal.Initial;
lb                   = Calibration.Internal.Lower;
ub                   = Calibration.Internal.Upper;

target_names_vec = Calibration.Targets.Name;
data_moments_vec = Calibration.Targets.Target;
weights_vec      = Calibration.Targets.Weight;

%% 8. Construct grids
Grids = create_grids(Params,Grids);    % the productivity process is fixed here

%% 9. Solve at initial parameter values
theta = theta0;
Params = update_params(Params,theta,internal_param_names);
[ModelMoments,V,Policy,stationary_dist,Diagnostics] = solve_model(Params,Grids,Options);
[Q,fit_table] = compute_distance(ModelMoments,target_names_vec,data_moments_vec,weights_vec);

%% 10. Optional calibration
exitflag = [];
if calibrate
    disp('Initial fit')
    disp(fit_table)
    if ~isfinite(Q)
        error('Check the initial fit and the mass of each targeted group.')
    end
    objective = @(x) objective_function(x,Params,Grids,Options,Calibration);
    [theta,q_min,exitflag] = fminsearchbnd(objective,theta0,lb,ub,Calibration.Optimizer);
    fprintf('Optimizer exit flag = %d, objective = %.6g\n',exitflag,q_min)
    if exitflag <= 0
        warning('The optimizer did not converge. The results below are provisional.')
    end

    % Recover the policies and distribution at the returned parameter vector.
    Params = update_params(Params,theta,internal_param_names);
    [ModelMoments,V,Policy,stationary_dist,Diagnostics] = solve_model(Params,Grids,Options);
    [Q,fit_table] = compute_distance(ModelMoments,target_names_vec,data_moments_vec,weights_vec);
end

%% ================================================================
%  PART C. RESULTS
%  ================================================================

%% 11. Display parameters, moments and diagnostics
parameter_report = Calibration.Internal;
parameter_report.FinalValue = theta;
disp(parameter_report)
disp(fit_table)
disp(Diagnostics)
fprintf('Q = %.6g, unemployment = %.4f, implied = %.4f\n', ...
    Q,ModelMoments.U,Diagnostics.impliedU)

%% 12. Generate figures
if plot_results
    effort_figure = figure('Color','w');
    plot(Grids.a_grid,squeeze(Policy.h(:,1,:)),'LineWidth',1.4)
    xlabel('Assets')
    ylabel('Search effort when unemployed')
    legend(compose('s = %.2f',gather(Grids.s_grid)),'Location','best')
end

%% 13. Save results
results = fullfile(root,'results');
if save_results
    if plot_results
        exportgraphics(effort_figure,fullfile(results,'figures','search_effort.pdf'))
    end
    writetable(parameter_report,fullfile(results,'tables','parameters.csv'))
    writetable(fit_table,fullfile(results,'tables','fit.csv'))
    save(fullfile(results,'solution.mat'),'Params','Grids','Options','Calibration', ...
        'ModelMoments','V','Policy','stationary_dist','Diagnostics','Q','fit_table','parameter_report','exitflag')
end
