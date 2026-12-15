function ParamsLocal = update_params(Params,theta,InternalParamNames)
% Algorithm 3. Initialize or replace only the fields named in Table 4.
ParamsLocal = Params;
assert(numel(theta) == numel(InternalParamNames), 'Expected one value per parameter.')
for i = 1:numel(theta)
    name = InternalParamNames(i);
    ParamsLocal.(name) = theta(i);
end
end
