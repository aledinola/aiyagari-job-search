function Calibration = set_calibration(internal,targets,Params)
% SET_CALIBRATION Validate the calibration rows and build two ordered tables.
%
% INPUTS:
% internal: [n_internal_params,4] cell array with a Params field name, initial
%           guess, lower bound and upper bound. Use -Inf or Inf for open bounds.
% targets:  [n_mom,3] cell array with a ModelMoments field name, nonzero
%           data value and nonnegative weight. Use single quotes for names.
% Params:   Scalar structure of external parameters. Its field names must
%           be distinct from the names in internal.
%
% OUTPUTS:
% Calibration: Structure with tables Internal (Name, Initial, Lower, Upper)
%              and Targets (Name, Target, Weight). Each keeps its input row
%              order. The two tables can have different numbers of rows.

if isempty(internal) || size(internal,2) ~= 4
    error('internal must be a nonempty cell array with four columns.')
end
if isempty(targets) || size(targets,2) ~= 3
    error('targets must be a nonempty cell array with three columns.')
end

%% 1. Internal parameters
internal_param_names_vec = internal(:,1);
theta0_vec               = cell2mat(internal(:,2));
lb_vec                   = cell2mat(internal(:,3));
ub_vec                   = cell2mat(internal(:,4));

if numel(unique(internal_param_names_vec)) ~= numel(internal_param_names_vec)
    error('Internal parameter names must be unique.')
end
conflicting_names_vec = internal_param_names_vec(isfield(Params,internal_param_names_vec));
if ~isempty(conflicting_names_vec)
    error('Parameters listed in both Params and internal: %s. Specify each in only one place.', ...
        strjoin(conflicting_names_vec,', '))
end
if ~isequal(size(theta0_vec),size(lb_vec),size(ub_vec),size(internal_param_names_vec))
    error('Specify one initial guess and two bounds per parameter.')
end
if ~all(isfinite(theta0_vec) & lb_vec <= theta0_vec & theta0_vec <= ub_vec)
    error('Initial guesses must be finite and within their bounds.')
end

Calibration.Internal = table(internal_param_names_vec,theta0_vec,lb_vec,ub_vec, ...
    'VariableNames',{'Name','Initial','Lower','Upper'});

%% 2. Calibration targets
target_names_vec = targets(:,1);
data_moments_vec = cell2mat(targets(:,2));
weights_vec      = cell2mat(targets(:,3));

if numel(unique(target_names_vec)) ~= numel(target_names_vec)
    error('Target names must be unique.')
end
if ~isequal(size(data_moments_vec),size(weights_vec),size(target_names_vec))
    error('Specify one data value and one weight per target.')
end
if any(~isfinite(data_moments_vec) | data_moments_vec == 0)
    error('Data moments must be finite and nonzero.')
end
if any(~isfinite(weights_vec) | weights_vec < 0) || ~any(weights_vec > 0)
    error('Weights must be finite and nonnegative with at least one positive weight.')
end

Calibration.Targets = table(target_names_vec,data_moments_vec,weights_vec, ...
    'VariableNames',{'Name','Target','Weight'});

end %end function
