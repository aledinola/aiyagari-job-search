function ParamsLocal = update_params(Params,theta,InternalParamNames)
% UPDATE_PARAMS Set internal parameters by name on a local copy (Algorithm 3).
%
% INPUTS:
% Params:             Baseline parameter structure.
% theta:              Numeric vector of K candidate parameter values.
% InternalParamNames: String vector of K field names in the same order as theta.
%
% OUTPUTS:
% ParamsLocal: Copy of Params with field InternalParamNames(i) set to theta(i)
%              for each i. All other fields retain their baseline values.

if numel(theta) ~= numel(InternalParamNames)
    error('Expected one value per parameter.')
end

ParamsLocal = Params;
for i = 1:numel(theta)
    name = InternalParamNames(i);
    ParamsLocal.(name) = theta(i);
end

end %end function
