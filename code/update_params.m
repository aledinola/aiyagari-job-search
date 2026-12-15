function ParamsLocal = update_params(Params,theta,InternalParamNames)
% Algorithm 3. Preserve the baseline structure across objective evaluations.
ParamsLocal = Params;
names = cellstr(InternalParamNames);
assert(numel(theta)==numel(names) && numel(unique(names))==numel(names), ...
    'Supply one distinct field name per element of theta.');
assert(all(isfield(Params,names)) && all(isfinite(theta(:))), ...
    'Check parameter names and candidate values.');
for i = 1:numel(names)
    ParamsLocal.(names{i}) = theta(i);
end
end
