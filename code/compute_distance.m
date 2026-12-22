function [Q,fit_table] = compute_distance(ModelMoments,target_names_vec,data_moments_vec,weights_vec)
% COMPUTE_DISTANCE Sum weighted squared relative deviations (Algorithm 4).
%
% INPUTS:
% ModelMoments:     Structure of scalar moments returned by solve_model.
% target_names_vec: [n_mom,1] cell array of character vectors naming ModelMoments fields.
% data_moments_vec: Numeric vector of n_mom nonzero empirical values in target order.
% weights_vec:      Numeric vector of n_mom nonnegative weights in target order.
%
% OUTPUTS:
% Q:         Scalar sum of weighted squared relative deviations. An undefined
%            moment with positive weight gives Inf. Zero weights contribute zero.
% fit_table: Optional [n_mom,6] table with Name, Target, Model, RelativeDeviation,
%            Weight and Contribution. RelativeDeviation is (Model - Target) / Target.

n_mom = numel(target_names_vec);
if numel(data_moments_vec) ~= n_mom || numel(weights_vec) ~= n_mom
    error('target_names_vec, data_moments_vec and weights_vec must have the same number of elements.')
end
if any(data_moments_vec(:) == 0)
    error('Relative deviations require nonzero data moments.')
end

% Extract the targeted fields of ModelMoments into a numeric column vector.
model_moments_vec = zeros(n_mom,1);
for j = 1:n_mom
    name = target_names_vec{j};
    model_moments_vec(j) = ModelMoments.(name);
end

data_moments_vec = data_moments_vec(:);
weights_vec = weights_vec(:);
deviation_vec = (model_moments_vec - data_moments_vec) ./ data_moments_vec;
contribution_vec = weights_vec .* deviation_vec.^2;
% Both 0*NaN and 0*Inf give NaN, so explicitly exclude zero-weight moments from Q.
contribution_vec(weights_vec == 0) = 0;
Q = sum(contribution_vec);
if ~isfinite(Q)    % e.g. no unemployed workers in a targeted wealth group
    Q = Inf;
end

if nargout > 1
    fit_table = table(target_names_vec(:),data_moments_vec,model_moments_vec, ...
        deviation_vec,weights_vec,contribution_vec, ...
        'VariableNames',{'Name','Target','Model','RelativeDeviation','Weight','Contribution'});
end

end %end function
