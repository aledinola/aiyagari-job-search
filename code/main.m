% Aiyagari model with endogenous search, no voluntary quits, fixed prices.
% Open this script and run it. All numbers are illustrative monthly inputs.
clearvars
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'code'), fullfile(root,'external'));
toolkit = getenv('VFI_TOOLKIT_PATH');
if ~isempty(toolkit)
    addpath(genpath(toolkit));
end

%% Exercise
calibrate = false;         % false solves once at the initial guesses
estimateEta = false;       % add curvature and wealth-specific targets
plotResults = true;
saveResults = true;

%% Economic parameters (including starting values for internal parameters)
Params.beta = 0.96^(1/12);
Params.sigma = 2;
Params.r = 1.02^(1/12)-1;
Params.w = 1;
Params.bU = 0.50 * Params.w;
Params.delta = 0.02;
Params.lambda = 1;         % normalization of search units
Params.kappa = 1;
Params.eta = 2;
Params.rho_s = 0.97;
Params.sigma_s = 0.05;
Params.wealthCut = 1;      % poor if assets <= one benchmark monthly wage

%% Calibration tables (Sections 11-12)
% Columns: parameter field name, initial guess, lower and upper bounds.
% Use -Inf or Inf for an unrestricted side. Row order defines theta.
internal = table("kappa", Params.kappa, 1e-6, Inf, ...
    'VariableNames', {'Name','Initial','Lower','Upper'});
% Columns: field in ModelMoments, empirical target, weight.
targets = table("pUE", 0.30, 1, 'VariableNames', {'Name','Target','Weight'});
if estimateEta
    internal(end+1,:) = {"eta", Params.eta, 1.01, 5};
    targets(end+1,:) = {"pUEpoor", 0.40, 0.5};
    targets(end+1,:) = {"pUErich", 0.20, 0.5};
end
Calibration.Internal = internal;
Calibration.Targets = targets;
Calibration.Optimizer = optimset(optimset('fminsearch'),'Display','iter', ...
    'MaxIter',150,'MaxFunEvals',300,'TolX',1e-4,'TolFun',1e-8);
InternalParamNames = internal.Name;
theta0 = internal.Initial;
lb = internal.Lower;
ub = internal.Upper;
assert(all(lb <= theta0 & theta0 <= ub) && all(isfinite(theta0)), ...
    'Check the initial guesses and bounds.');
assert(~any(ismember(InternalParamNames,["rho_s","sigma_s"])), ...
    'Rebuild the productivity grid within solve_model before estimating its process.');

%% Fixed grids and numerical settings
GridSpec = struct('na',121,'amax',60,'nh',41,'hmax',2,'ns',5);
Grids = create_grids(Params,GridSpec);
Options.vfoptions = struct('parallel',2,'tolerance',1e-8,'maxiter',10000);
Options.simoptions = struct('parallel',2,'tolerance',1e-11,'maxit',100000);
Options.checkTolerance = 1e-6;
Options.boundaryTolerance = 1e-3;

%% Initial solution
Params = update_params(Params,theta0,InternalParamNames);
[ModelMoments,V,Policy,StationaryDist,Diagnostics] = solve_model(Params,Grids,Options);
[Q,Fit] = compute_distance(ModelMoments,targets);
disp('Initial fit'); disp(Fit)
disp(Diagnostics)
Optimization = struct('ran',calibrate);
theta = theta0;

%% Internal calibration. Each candidate starts from the same Params.
if calibrate
    objective = @(x) objective_function(x,Params,Grids,Options,Calibration);
    [theta,Optimization.Q,Optimization.exitflag,Optimization.output] = ...
        fminsearchbnd(objective,theta0,lb,ub,Calibration.Optimizer);
    if Optimization.exitflag <= 0
        warning('Optimizer stopped without convergence. Inspect the final candidate.');
    end
    Params = update_params(Params,theta,InternalParamNames);
    [ModelMoments,V,Policy,StationaryDist,Diagnostics] = solve_model(Params,Grids,Options);
    [Q,Fit] = compute_distance(ModelMoments,targets);
    disp('Final fit'); disp(Fit)
    disp(Diagnostics)
end
ParameterReport = internal;
ParameterReport.Value = theta;
disp(ParameterReport)
fprintf('Q = %.8g, unemployment = %.4f, implied = %.4f\n', ...
    Q,ModelMoments.U,Diagnostics.impliedU);
if max(Diagnostics.massAtAssetMax,Diagnostics.shareAtEffortMax) > Options.boundaryTolerance
    warning('Check the grid upper bounds and refine the grids before interpreting results.');
end

%% Output
out = fullfile(root,'results');
if saveResults
    if ~isfolder(fullfile(out,'tables')), mkdir(fullfile(out,'tables')); end
    if ~isfolder(fullfile(out,'figures')), mkdir(fullfile(out,'figures')); end
    writetable(Fit,fullfile(out,'tables','fit.csv'));
    writetable(ParameterReport,fullfile(out,'tables','parameters.csv'));
    save(fullfile(out,'solution.mat'),'Params','Grids','Options','Calibration', ...
        'ModelMoments','V','Policy','StationaryDist','Diagnostics','Optimization','Q','Fit');
end
if plotResults
    fig = figure('Color','w');
    plot(Grids.a,squeeze(Policy.h(:,1,:)),'LineWidth',1.4);
    xlabel('Assets'); ylabel('Search effort when unemployed');
    legend(compose('s = %.2f',Grids.s),'Location','best'); grid on
    if saveResults
        exportgraphics(fig,fullfile(out,'figures','search_effort.pdf'));
    end
end
