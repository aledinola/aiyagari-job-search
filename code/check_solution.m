function Diagnostics = check_solution(Params,Grids,Options,ModelMoments,V,Policy,mu)
% Section 12.8. Check the initial and final solutions separately from the fit.
U = ModelMoments.U;
E = ModelMoments.E;
pUE = ModelMoments.pUE;

% Probability mass and stationary labor market flows
Diagnostics.mass = sum(mu(:));
Diagnostics.stockError = abs(E + U - 1);
Diagnostics.separationError = abs(ModelMoments.pEU - Params.delta);
Diagnostics.flowError = abs(Params.delta*E - pUE*U);
Diagnostics.impliedU = Params.delta / (Params.delta + pUE);
Diagnostics.unemploymentError = abs(U - Diagnostics.impliedU);

% Feasibility, optimal search when employed and grid boundaries
Diagnostics.minConsumption = min(Policy.c(:));
Diagnostics.maxEmployedEffort = max(Policy.h(:,2,:),[],'all');
Diagnostics.massAtAssetMax = sum(mu(end,:,:),'all');
atMaxEffort = (Policy.h(:,1,:) == Grids.h_max);
Diagnostics.shareAtEffortMax = sum(mu(:,1,:).*atMaxEffort,'all') / U;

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
end
