function [ModelMoments,V,Policy,StationaryDist,Diagnostics] = solve_model(Params,Grids,Options)
% Algorithm 2. Fixed-price solution for one parameter vector, independent of targets.
assert(Params.beta>0 && Params.beta<1 && Params.delta>0 && Params.delta<1);
assert(Params.kappa>0 && Params.eta>1 && Params.lambda>0 && Params.sigma>0);
assert(Params.bU>0 && Params.w>0 && Params.r>-1);
assert(exist('ValueFnIter_InfHorz','file')==2, ...
    'Add the VFI Toolkit with infinite-horizon semi-exogenous states to the MATLAB path.');
assert(exist('gpuDeviceCount','file')~=0 && gpuDeviceCount>0, ...
    'This Toolkit configuration needs Parallel Computing Toolbox and a supported GPU.');
h = Grids.h; a = Grids.a; s = Grids.s;
nd = numel(h); na = numel(a); nz = numel(s);

% Each slice is (current employment, future employment) for one effort level.
% Rebuild here since lambda or delta may be internally calibrated.
p = 1-exp(-Params.lambda*h);
pi_semiz = zeros(2,2,nd);
pi_semiz(1,1,:) = reshape(1-p,1,1,nd);
pi_semiz(1,2,:) = reshape(p,1,1,nd);
pi_semiz(2,1,:) = Params.delta;
pi_semiz(2,2,:) = 1-Params.delta;
vf = Options.vfoptions;
sim = Options.simoptions;
vf.n_semiz = 2;
vf.semiz_grid = Grids.semiz;
vf.pi_semiz = pi_semiz;
sim.n_semiz = vf.n_semiz;
sim.semiz_grid = vf.semiz_grid;
sim.pi_semiz = pi_semiz;
sim.d_grid = h;

% Toolkit order is (h, a', a, employment, s, return parameters).
returnNames = {'r','w','bU','sigma','kappa','eta'};
[V,indices] = ValueFnIter_InfHorz(nd,na,nz,h,a,s,Grids.pi_s, ...
    @ReturnFn,Params,{'beta'},returnNames,vf);
StationaryDist = StationaryDist_InfHorz(indices,nd,na,nz,Grids.pi_s,sim,Params);

% Evaluate unconditional stocks, flows and outcomes with the Toolkit.
F.U = @(h,ap,a,e,s) 1-e;
F.E = @(h,ap,a,e,s) e;
F.UE = @(h,ap,a,e,s,lambda) (1-e)*(1-exp(-lambda*h));
F.EU = @(h,ap,a,e,s,delta) e*delta;
F.poorU = @(h,ap,a,e,s,wealthCut) (1-e)*(a<=wealthCut);
F.poorUE = @(h,ap,a,e,s,wealthCut,lambda) (1-e)*(a<=wealthCut)*(1-exp(-lambda*h));
F.richU = @(h,ap,a,e,s,wealthCut) (1-e)*(a>wealthCut);
F.richUE = @(h,ap,a,e,s,wealthCut,lambda) (1-e)*(a>wealthCut)*(1-exp(-lambda*h));
F.search = @(h,ap,a,e,s) (1-e)*h;
F.assets = @(h,ap,a,e,s) a;
F.consumption = @(h,ap,a,e,s,r,w,bU) (1+r)*a+(1-e)*bU+e*w*s-ap;
agg = EvalFnOnAgentDist_AggVars_InfHorz(StationaryDist,indices,F,Params, ...
    [],nd,na,nz,h,a,s,sim);
names = fieldnames(F);
for j = 1:numel(names)
    name = names{j};
    ModelMoments.(name) = gather(agg.(name).Mean);
end
M = ModelMoments;
ModelMoments.pUE = M.UE/M.U;
ModelMoments.pEU = M.EU/M.E;
ModelMoments.pUEpoor = M.poorUE/M.poorU;
ModelMoments.pUErich = M.richUE/M.richU;
ModelMoments.meanSearchU = M.search/M.U;

% Return economic values as well as Toolkit indices. State order is (a,e,s).
shape = [na,2,nz];
V = reshape(gather(V),shape);
StationaryDist = reshape(gather(StationaryDist),shape);
Policy.indices = reshape(gather(indices),[2,shape]);
Policy.h = reshape(h(Policy.indices(1,:)),shape);
Policy.aprime = reshape(a(Policy.indices(2,:)),shape);
income = [Params.bU*ones(1,nz); Params.w*s'];
Policy.c = (1+Params.r)*a + reshape(income,[1,2,nz]) - Policy.aprime;
Diagnostics = check_solution(Params,Grids,Options,ModelMoments,V,Policy,StationaryDist);
end
