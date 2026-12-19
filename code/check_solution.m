function Diagnostics = check_solution(Params,Grids,Options,ModelMoments,V,Policy,mu)
% CHECK_SOLUTION Check feasibility and stationary labor flows (Section 12.8).
%
% INPUTS:
% Params:       Model parameters including the monthly separation rate delta.
% Grids:        Grid structure including the upper effort bound h_max.
% Options:      Structure with checkTolerance for numerical errors and
%               boundaryTolerance for warnings about mass at grid limits.
% ModelMoments: Structure of stationary employment stocks and transition rates.
% V:            [n_a,2,n_s] value by assets, employment and productivity.
% Policy:       Structure with [n_a,2,n_s] consumption c and effort h arrays.
% mu:           [n_a,2,n_s] stationary probability mass, unemployed first.
%
% OUTPUTS:
% Diagnostics: Structure of scalar feasibility and mass checks, flow errors,
%              implied unemployment and measures of mass at the grid limits.

U = ModelMoments.U;
E = ModelMoments.E;
p_ue = ModelMoments.pUE;

% Probability mass and stationary labor market flows
Diagnostics.mass = sum(mu(:));
Diagnostics.stockError = abs(E + U - 1);
Diagnostics.separationError = abs(ModelMoments.pEU - Params.delta);
Diagnostics.flowError = abs(Params.delta*E - p_ue*U);
Diagnostics.impliedU = Params.delta / (Params.delta + p_ue);
Diagnostics.unemploymentError = abs(U - Diagnostics.impliedU);

% Feasibility, optimal search when employed and grid boundaries
Diagnostics.minConsumption = min(Policy.c(:));
Diagnostics.maxEmployedEffort = max(Policy.h(:,2,:),[],'all');
Diagnostics.massAtAssetMax = sum(mu(end,:,:),'all');
at_max_effort = (Policy.h(:,1,:) == Grids.h_max);
Diagnostics.shareAtEffortMax = sum(mu(:,1,:).*at_max_effort,'all') / U;

tol = Options.checkTolerance;
assert(all(isfinite(V(:))) && all(isfinite(mu(:))) && min(mu(:)) >= -tol)
assert(Diagnostics.minConsumption > 0, 'Consumption must be positive.')
assert(Diagnostics.maxEmployedEffort == 0, 'Employed workers should not search.')
errors = [abs(Diagnostics.mass-1), Diagnostics.stockError, Diagnostics.separationError, ...
          Diagnostics.flowError, Diagnostics.unemploymentError];
assert(all(errors <= tol), 'Check the stationary distribution and labor market flows.')
if Diagnostics.massAtAssetMax > Options.boundaryTolerance
    warning('Check the upper bound of the asset grid.')
end
if Diagnostics.shareAtEffortMax > Options.boundaryTolerance
    warning('Check the upper bound of the search effort grid.')
end

end %end function
