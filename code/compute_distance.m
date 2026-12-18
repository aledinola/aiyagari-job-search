function [Q,Fit] = compute_distance(ModelMoments,targetNames,dataMoments,weights)
% COMPUTE_DISTANCE Sum weighted squared relative deviations (Algorithm 4).
%
% INPUTS:
% ModelMoments: Structure of scalar moments returned by solve_model.
% targetNames:  Cell array or string vector of J field names in ModelMoments.
% dataMoments:  Numeric vector of J nonzero empirical values in target order.
% weights:      Numeric vector of J nonnegative weights in target order.
%
% OUTPUTS:
% Q:   Scalar sum of weighted squared relative deviations. An undefined
%      moment with positive weight gives Inf. Zero weights contribute zero.
% Fit: Optional [J,6] table with Name, Target, Weight, Model, Deviation
%      and Contribution in target order.

targetNames = string(targetNames);
J = numel(targetNames);
if numel(dataMoments) ~= J || numel(weights) ~= J
    error('targetNames, dataMoments and weights must have the same number of elements.')
end
if any(dataMoments(:) == 0)
    error('Relative deviations require nonzero data moments.')
end

model = zeros(J,1);
for j = 1:J
    model(j) = ModelMoments.(targetNames(j));
end

dataMoments = dataMoments(:);
weights = weights(:);
deviation = (model - dataMoments) ./ dataMoments;
contribution = weights .* deviation.^2;
contribution(weights == 0) = 0;
Q = sum(contribution);
if ~isfinite(Q)    % e.g. no unemployed workers in a targeted wealth group
    Q = Inf;
end

if nargout > 1
    Fit = table(targetNames(:),dataMoments,weights,model,deviation,contribution, ...
        'VariableNames',{'Name','Target','Weight','Model','Deviation','Contribution'});
end

end %end function
