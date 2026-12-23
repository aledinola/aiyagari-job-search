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

%% 1. Construct a grid for each parameter
n_points = CompStat.n_points;
ranges = CompStat.param_ranges;
if ~isfinite(n_points) || n_points < 2 || n_points ~= round(n_points)
    error('n_points must be an integer of at least two.')
end
if isempty(ranges) || size(ranges,2) ~= 3
    error('CompStat.param_ranges must have rows containing name, lower and upper.')
end

param_names = ranges(:,1);
lower_bound = cell2mat(ranges(:,2));
upper_bound = cell2mat(ranges(:,3));
n_params_varied = numel(param_names);

if numel(unique(param_names)) ~= n_params_varied
    error('Parameter names must be unique.')
end
if ~isequal(size(lower_bound),size(upper_bound),size(param_names))
    error('Specify one lower and one upper bound per parameter.')
end

param_grid = zeros(n_points,n_params_varied);
baseline_params = zeros(n_params_varied,1);
for i_param = 1:n_params_varied
    name = param_names{i_param};
    if ~isfield(Params,name)
        error('Unknown parameter: %s.',name)
    end
    lb = lower_bound(i_param);
    ub = upper_bound(i_param);
    if ~isfinite(lb) || ~isfinite(ub) || lb >= ub
        error('Specify finite bounds with lower < upper for %s.',name)
    end
    if Params.(name) < lb || Params.(name) > ub
        warning('The baseline value of %s lies outside its comparative statics range.',name)
    end
    baseline_params(i_param) = Params.(name);
    param_grid(:,i_param) = linspace(lb,ub,n_points)';
end

%% 2. Match selected moments to the baseline and any empirical targets
moment_names = CompStat.moment_names(:);
if isempty(moment_names)
    moment_names = Calibration.Targets.Name;
end
n_mom = numel(moment_names);
if numel(unique(moment_names)) ~= n_mom
    error('Moment names must be unique.')
end

baseline_moments = zeros(n_mom,1);
data_moments = nan(n_mom,1);
for i_mom = 1:n_mom
    name = moment_names{i_mom};
    if ~isfield(ModelMoments,name)
        error('Unknown model moment: %s.',name)
    end
    baseline_moments(i_mom) = ModelMoments.(name);
    is_target = strcmp(name,Calibration.Targets.Name);
    if any(is_target)
        data_moments(i_mom) = Calibration.Targets.Target(is_target);
    end
end

%% 3. Hold every other parameter fixed, including bU when varying w
moments = nan(n_points,n_mom,n_params_varied);
for i_param = 1:n_params_varied
    name = param_names{i_param};
    for i_point = 1:n_points
        value = param_grid(i_point,i_param);
        % Reuse the baseline when linspace reproduces it up to rounding.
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
