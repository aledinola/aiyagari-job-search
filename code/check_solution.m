function D = check_solution(Params,Grids,Options,M,V,Policy,mu)
% Section 12.8. A good calibration fit does not ensure numerical accuracy.
D.mass = sum(mu(:));
D.stockError = abs(M.E+M.U-1);
D.separationError = abs(M.pEU-Params.delta);
D.maxEmployedEffort = max(Policy.h(:,2,:),[],'all');
D.flowError = abs(Params.delta*M.E-M.pUE*M.U);
D.impliedU = Params.delta/(Params.delta+M.pUE);
D.unemploymentError = abs(M.U-D.impliedU);
D.massAtAssetMax = sum(mu(end,:,:),'all');
D.shareAtEffortMax = sum(mu(:,1,:).*(Policy.h(:,1,:)==Grids.h(end)),'all')/M.U;
D.minConsumption = min(Policy.c(:));
tol = Options.checkTolerance;
assert(all(isfinite(V(:))) && all(isfinite(mu(:))) && min(mu(:))>=-tol);
assert(D.minConsumption>0 && D.maxEmployedEffort==0,'Infeasible consumption or employed search.');
assert(all([abs(D.mass-1),D.stockError,D.separationError,D.flowError,D.unemploymentError] ...
    <=tol),'Stationarity check failed. Inspect the distribution and transition rates.');
end
