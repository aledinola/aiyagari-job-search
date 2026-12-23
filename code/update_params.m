function ParamsLocal = update_params(Params,theta_vec,internal_param_names_vec)
% UPDATE_PARAMS Set internal parameters by name on a local copy (Algorithm 3).
%
% INPUTS:
% Params:                   Baseline parameter structure.
% theta_vec:                Numeric vector of n_internal_params candidate values.
% internal_param_names_vec: [n_internal_params,1] cell array of Params field
%                           names in the same order as theta_vec.
%
% OUTPUTS:
% ParamsLocal: Copy of Params with theta_vec(i) assigned to the field named
%              by internal_param_names_vec{i}. Other fields are unchanged.

if numel(theta_vec) ~= numel(internal_param_names_vec)
    error('Expected one value per parameter.')
end

ParamsLocal = Params;
for i = 1:numel(theta_vec)
    name = internal_param_names_vec{i};
    ParamsLocal.(name) = theta_vec(i);
end

end %end function
