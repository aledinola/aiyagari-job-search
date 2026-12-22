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

if ~iscell(internal) || ~ismatrix(internal) || isempty(internal) || size(internal,2) ~= 4
    error('internal must be a nonempty cell array with four columns.')
end
if ~iscell(targets) || ~ismatrix(targets) || isempty(targets) || size(targets,2) ~= 3
    error('targets must be a nonempty cell array with three columns.')
end
if ~isstruct(Params) || ~isscalar(Params)
    error('Params must be a scalar structure of external parameters.')
end

valid_name = @(x) ischar(x) && isrow(x) && isvarname(x);
real_scalar = @(x) isnumeric(x) && isreal(x) && isscalar(x);

% Internal parameters
if ~all(cellfun(valid_name,internal(:,1)))
    error('Use valid, single-quoted parameter names.')
end
if numel(unique(internal(:,1))) ~= size(internal,1)
    error('Internal parameter names must be unique.')
end
conflicting_names = internal(isfield(Params,internal(:,1)),1);
if ~isempty(conflicting_names)
    error('Parameters listed in both Params and internal: %s. Specify each in only one place.', ...
        strjoin(conflicting_names,', '))
end
if ~all(cellfun(real_scalar,internal(:,2:4)),'all')
    error('Initial guesses and bounds must be real numeric scalars.')
end
initial = cellfun(@double,internal(:,2));
lower_bound = cellfun(@double,internal(:,3));
upper_bound = cellfun(@double,internal(:,4));
if ~all(isfinite(initial) & lower_bound <= initial & initial <= upper_bound)
    error('Initial guesses must be finite and within their bounds.')
end

% Calibration targets
if ~all(cellfun(valid_name,targets(:,1)))
    error('Use valid, single-quoted moment names.')
end
if numel(unique(targets(:,1))) ~= size(targets,1)
    error('Target names must be unique.')
end
if ~all(cellfun(real_scalar,targets(:,2:3)),'all')
    error('Data moments and weights must be real numeric scalars.')
end
data_moments_vec = cellfun(@double,targets(:,2));
weights_vec = cellfun(@double,targets(:,3));
if any(~isfinite(data_moments_vec) | data_moments_vec == 0)
    error('Data moments must be finite and nonzero.')
end
if any(~isfinite(weights_vec) | weights_vec < 0) || ~any(weights_vec > 0)
    error('Weights must be finite and nonnegative with at least one positive weight.')
end

Calibration.Internal = table(internal(:,1),initial,lower_bound,upper_bound, ...
    'VariableNames',{'Name','Initial','Lower','Upper'});
Calibration.Targets = table(targets(:,1),data_moments_vec,weights_vec, ...
    'VariableNames',{'Name','Target','Weight'});

end %end function
