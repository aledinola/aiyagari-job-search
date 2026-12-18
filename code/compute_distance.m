function [Q,Fit] = compute_distance(ModelMoments,targetNames,dataMoments,weights)
% COMPUTE_DISTANCE Sum weighted squared relative deviations (Algorithm 4).
%
% INPUTS:
% ModelMoments: Structure of scalar moments returned by solve_model.
% targetNames:  Cell array of J field names in ModelMoments.
% dataMoments:  Vector of J empirical values in the same order.
% weights:      Vector of J calibration weights in the same order.
%
% OUTPUTS:
% Q:   Scalar calibration objective.
% Fit: Table with one row per target and its contribution to Q.

targetNames = string(targetNames);
J = numel(targetNames);
assert(numel(dataMoments) == J && numel(weights) == J, ...
    'targetNames, dataMoments and weights must have the same number of elements.')
assert(all(dataMoments(:) ~= 0), 'Relative deviations require nonzero data moments.')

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
