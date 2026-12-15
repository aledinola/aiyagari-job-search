function [Q,Fit] = compute_distance(ModelMoments,Targets)
% Algorithm 4. Each row of Fit shows one moment's contribution to Q.
Fit = Targets;
Fit.Model = zeros(height(Fit),1);
for j = 1:height(Fit)
    name = Fit.Name(j);
    Fit.Model(j) = ModelMoments.(name);
end

% Use relative deviations. For a zero target, provide a positive Scale.
scale = Fit.Target;
zero = (Fit.Target == 0);
if any(zero)
    scale(zero) = Fit.Scale(zero);
    assert(all(scale(zero) > 0), 'Zero targets require a positive scale.')
end
Fit.Deviation = (Fit.Model - Fit.Target) ./ scale;
Fit.Contribution = Fit.Weight .* Fit.Deviation.^2;
Fit.Contribution(Fit.Weight == 0) = 0;

Q = sum(Fit.Contribution);
if ~isfinite(Q)    % e.g. no unemployed workers in a targeted wealth group
    Q = Inf;
end
end
