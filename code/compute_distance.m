function [Q,Fit] = compute_distance(ModelMoments,Targets)
% Algorithm 4. Match by name, preserving the order of the moment table.
assert(all(isfinite(Targets.Weight) & Targets.Weight>=0) && any(Targets.Weight>0));
assert(all(isfinite(Targets.Target)) && numel(unique(Targets.Name))==height(Targets));
Fit = Targets;
Fit.Model = zeros(height(Fit),1);
for j = 1:height(Fit)
    Fit.Model(j) = ModelMoments.(char(Fit.Name(j)));
end
scale = Fit.Target;
if any(scale==0)
    assert(ismember('Scale',Fit.Properties.VariableNames), ...
        'Provide a positive Scale for zero targets.');
    scale(scale==0) = Fit.Scale(scale==0);
    assert(all(Fit.Scale(Fit.Target==0)>0 & isfinite(Fit.Scale(Fit.Target==0))));
end
Fit.Deviation = (Fit.Model-Fit.Target)./scale;
Fit.Contribution = Fit.Weight.*Fit.Deviation.^2;
Fit.Contribution(Fit.Weight==0) = 0;
Q = sum(Fit.Contribution);
% An empty targeted group gives an undefined rate and cannot improve the fit.
if ~isfinite(Q), Q = Inf; end
end
