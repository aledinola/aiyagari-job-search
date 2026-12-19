function ParamsLocal = update_params(Params,theta,internal_param_names)
% UPDATE_PARAMS Set internal parameters by name on a local copy (Algorithm 3).
%
% INPUTS:
% Params:               Baseline parameter structure.
% theta:                Numeric vector of K candidate parameter values.
% internal_param_names: String vector of K field names in the same order as theta.
%
% OUTPUTS:
% ParamsLocal: Copy of Params with theta(i) assigned to each field named by
%              internal_param_names(i). Other fields keep their baseline values.

if numel(theta) ~= numel(internal_param_names)
    error('Expected one value per parameter.')
end

ParamsLocal = Params;
for i = 1:numel(theta)
    name = internal_param_names(i);
    ParamsLocal.(name) = theta(i);
end

end %end function
