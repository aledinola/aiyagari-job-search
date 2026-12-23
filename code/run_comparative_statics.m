function CompStatResults = run_comparative_statics(Params,Grids,Options,Calibration,CompStat,ModelMoments)
% RUN_COMPARATIVE_STATICS Vary one parameter at a time without recalibrating.
%
% INPUTS:
% Params:       Complete baseline parameters after the optional calibration.
% Grids:        Grids and productivity transitions at the baseline.
% Options:      Numerical settings for solve_model.
% Calibration:  Structure with the target table and empirical values.
% CompStat:     Settings with n_points, param_ranges [n_params_varied,3]
%               (name, lower, upper) and moment_names (empty for targets).
% ModelMoments: Scalar moments from the baseline solution.
%
% OUTPUTS:
% CompStatResults: Structure with moments [n_points,n_mom,n_params_varied],
%                  param_grid [n_points,n_params_varied], param_names and
%                  moment_names, baseline_params and baseline_moments, and
%                  data_moments in selected order (NaN for untargeted rows).

%% 1. Validate the specification before starting any solves
n_points = CompStat.n_points;
ranges = CompStat.param_ranges;
moment_names = CompStat.moment_names;
if ~isnumeric(n_points) || ~isreal(n_points) || ~isscalar(n_points) || ...
        ~isfinite(n_points) || n_points < 2 || n_points ~= fix(n_points)
    error('CompStat.n_points must be an integer of at least two.')
end
if ~iscell(ranges) || ~ismatrix(ranges) || isempty(ranges) || size(ranges,2) ~= 3
    error('CompStat.param_ranges must have rows containing name, lower and upper.')
end

param_names = ranges(:,1);
n_params_varied = numel(param_names);
valid_name = @(x) ischar(x) && isrow(x) && isvarname(x);
if ~all(cellfun(valid_name,param_names)) || numel(unique(param_names)) ~= n_params_varied
    error('Use unique, single-quoted parameter names.')
end
finite_scalar = @(x) isnumeric(x) && isreal(x) && isscalar(x) && isfinite(x);
if ~all(cellfun(finite_scalar,ranges(:,2:3)),'all')
    error('Comparative statics bounds must be finite real scalars.')
end

if isempty(moment_names)
    moment_names = Calibration.Targets.Name;
end
if ~iscell(moment_names) || ~isvector(moment_names) || ~all(cellfun(valid_name,moment_names)) ...
        || numel(unique(moment_names)) ~= numel(moment_names)
    error('Use a list of unique, single-quoted moment names.')
end
moment_names = moment_names(:);
n_mom = numel(moment_names);
baseline_moments = zeros(n_mom,1);
for i_mom = 1:n_mom
    name = moment_names{i_mom};
    if ~isfield(ModelMoments,name) || ~isnumeric(ModelMoments.(name)) || ~isscalar(ModelMoments.(name))
        error('Expected a scalar model moment named %s.',name)
    end
    baseline_moments(i_mom) = ModelMoments.(name);
end

% A selected moment may have no empirical target.
[is_target,target_row] = ismember(moment_names,Calibration.Targets.Name);
data_moments = nan(n_mom,1);
data_moments(is_target) = Calibration.Targets.Target(target_row(is_target));

%% 2. Construct the parameter grids independently of the optimizer bounds
param_grid = zeros(n_points,n_params_varied);
baseline_params = zeros(n_params_varied,1);
for i_param = 1:n_params_varied
    name = param_names{i_param};
    if ~isfield(Params,name) || ~finite_scalar(Params.(name))
        error('Expected a finite scalar parameter named %s.',name)
    end
    lower_bound = double(ranges{i_param,2});
    upper_bound = double(ranges{i_param,3});
    if lower_bound >= upper_bound
        error('The lower bound for %s must be smaller than the upper bound.',name)
    end

    switch name
        case 'beta'
            if lower_bound <= 0 || upper_bound >= 1 || upper_bound*(1+Params.r) >= 1
                error('Require 0 < beta < 1 and beta*(1+r) < 1 throughout the range.')
            end
        case 'r'
            if lower_bound <= -1 || Params.beta*(1+upper_bound) >= 1
                error('Require r > -1 and beta*(1+r) < 1 throughout the range.')
            end
        case 'rho_s'
            if lower_bound <= -1 || upper_bound >= 1
                error('Productivity persistence must lie strictly between -1 and 1.')
            end
        case 'delta'
            if lower_bound < 0 || upper_bound > 1
                error('The separation probability must lie in [0,1].')
            end
        case 'eta'
            if lower_bound <= 1
                error('Search cost curvature eta must exceed one.')
            end
        case {'kappa','lambda','sigma','sigma_s','w','bU'}
            if lower_bound <= 0
                error('The range for %s must be strictly positive.',name)
            end
    end

    baseline_params(i_param) = Params.(name);
    if Params.(name) < lower_bound || Params.(name) > upper_bound
        warning('The baseline value of %s lies outside its comparative statics range.',name)
    end
    param_grid(:,i_param) = linspace(lower_bound,upper_bound,n_points)';
end

%% 3. Hold every other parameter fixed, including bU when varying w
moments = nan(n_points,n_mom,n_params_varied);
for i_param = 1:n_params_varied
    name = param_names{i_param};
    for i_point = 1:n_points
        value = param_grid(i_point,i_param);
        if abs(value - Params.(name)) <= eps(Params.(name))
            moments(i_point,:,i_param) = baseline_moments';
            continue
        end

        ParamsLocal = Params;
        ParamsLocal.(name) = value;
        GridsLocal = Grids;
        if strcmp(name,'rho_s') || strcmp(name,'sigma_s')
            GridsLocal = create_grids(ParamsLocal,Grids);
        end
        ModelMomentsLocal = solve_model(ParamsLocal,GridsLocal,Options);
        for i_mom = 1:n_mom
            moments(i_point,i_mom,i_param) = ModelMomentsLocal.(moment_names{i_mom});
        end
    end
end

CompStatResults.param_names = param_names;
CompStatResults.moment_names = moment_names;
CompStatResults.param_grid = param_grid;
CompStatResults.moments = moments;
CompStatResults.baseline_params = baseline_params;
CompStatResults.baseline_moments = baseline_moments;
CompStatResults.data_moments = data_moments;

end %end function
