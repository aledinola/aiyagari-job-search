function [Q,Fit] = compute_distance(ModelMoments,targetNames,data_moments_vec,weights_vec)
% COMPUTE_DISTANCE Sum weighted squared relative deviations (Algorithm 4).
%
% INPUTS:
% ModelMoments:     Structure of scalar moments returned by solve_model.
% targetNames:      Cell array or string vector of J field names in ModelMoments.
% data_moments_vec: Numeric vector of J nonzero empirical values in target order.
% weights_vec:      Numeric vector of J nonnegative weights in target order.
%
% OUTPUTS:
% Q:   Scalar sum of weighted squared relative deviations. An undefined
%      moment with positive weight gives Inf. Zero weights contribute zero.
% Fit: Optional [J,6] table with Name, Target, Weight, Model, Deviation
%      and Contribution in target order.

targetNames = string(targetNames);
J = numel(targetNames);
if numel(data_moments_vec) ~= J || numel(weights_vec) ~= J
    error('targetNames, data_moments_vec and weights_vec must have the same number of elements.')
end
if any(data_moments_vec(:) == 0)
    error('Relative deviations require nonzero data moments.')
end

% Extract the targeted fields of ModelMoments into a numeric column vector.
model_moments_vec = zeros(J,1);
for j = 1:J
    model_moments_vec(j) = ModelMoments.(targetNames(j));
end

data_moments_vec = data_moments_vec(:);
weights_vec = weights_vec(:);
deviation_vec = (model_moments_vec - data_moments_vec) ./ data_moments_vec;
contribution_vec = weights_vec .* deviation_vec.^2;
contribution_vec(weights_vec == 0) = 0;
Q = sum(contribution_vec);
if ~isfinite(Q)    % e.g. no unemployed workers in a targeted wealth group
    Q = Inf;
end

if nargout > 1
    Fit = table(targetNames(:),data_moments_vec,weights_vec,model_moments_vec, ...
        deviation_vec,contribution_vec, ...
        'VariableNames',{'Name','Target','Weight','Model','Deviation','Contribution'});
end

end %end function
