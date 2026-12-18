function [ModelMoments,V,Policy,StationaryDist,Diagnostics] = solve_model(Params,Grids,Options)
% SOLVE_MODEL Solve the household problem at fixed prices (Algorithm 2).
%
% INPUTS:
% Params:  Structure of monthly model parameters, prices and wealth cutoff.
% Grids:   Structure of grids and productivity transitions from create_grids.
% Options: Structure of solver, distribution and diagnostic settings from main.
%
% OUTPUTS:
% ModelMoments:   Structure of scalar stationary means, flows and conditional
%                 rates. A conditional rate is undefined for an empty group.
% V:              [n_a,2,n_s] optimal value by assets, employment and productivity.
% Policy:         Structure with Toolkit indices and [n_a,2,n_s] arrays for
%                 effort h, next month's assets aprime and consumption c.
% StationaryDist: [n_a,2,n_s] stationary probability mass in the same order as V.
% Diagnostics:    Structure of numerical checks returned by check_solution.
%
% Employment index 1 is unemployed and 2 is employed. Requesting only
% ModelMoments skips conversion of policy indices to levels and diagnostics.

%% 1. Unpack the grids
a_grid = Grids.a_grid;
h_grid = Grids.h_grid;
s_grid = Grids.s_grid;
pi_s   = Grids.pi_s;
n_a = Grids.n_a;
n_h = Grids.n_h;
n_s = Grids.n_s;

%% 2. Employment transitions conditional on search effort
% Rows are current states, columns are next states. Unemployed comes first.
% Rebuild these matrices at each solve because lambda or delta may change.
delta = Params.delta;
p = reshape(1 - exp(-Params.lambda*h_grid),1,1,n_h);
pi_semiz = zeros(2,2,n_h,'like',h_grid);
pi_semiz(1,1,:) = 1-p;
pi_semiz(1,2,:) = p;
pi_semiz(2,1,:) = delta;
pi_semiz(2,2,:) = 1-delta;

%% 3. Solve the Bellman equation
vfoptions = Options.vfoptions;
vfoptions.n_semiz = 2;
vfoptions.semiz_grid = Grids.semiz_grid;
vfoptions.pi_semiz = pi_semiz;

DiscountFactorParamNames = {'beta'};
% The Toolkit infers the parameter names from the arguments after s.
ReturnFnHandle = @(h,aprime,a,employed,s,r,w,bU,sigma,kappa,eta) ...
    ReturnFn(h,aprime,a,employed,s,r,w,bU,sigma,kappa,eta);

[V,PolicyIndexes] = ValueFnIter_InfHorz(n_h,n_a,n_s,h_grid,a_grid,s_grid,pi_s, ...
    ReturnFnHandle,Params,DiscountFactorParamNames,[],vfoptions);

%% 4. Compute the stationary distribution under the optimal policies
simoptions = Options.simoptions;
simoptions.n_semiz = 2;
simoptions.semiz_grid = Grids.semiz_grid;
simoptions.pi_semiz = pi_semiz;
simoptions.d_grid = h_grid;

% The distribution and moment routines need the same policy indexing as VFI.
simoptions.gridinterplayer = vfoptions.gridinterplayer;
simoptions.ngridinterp     = vfoptions.ngridinterp;

StationaryDist = StationaryDist_InfHorz(PolicyIndexes,n_h,n_a,n_s,pi_s,simoptions,Params);

%% 5. Define the outcomes to aggregate in the VFI Toolkit
% The first five arguments are effort, next assets, assets, employment and productivity.
FnsToEvaluate.U  = @(h,ap,a,e,s) 1-e;
FnsToEvaluate.E  = @(h,ap,a,e,s) e;
FnsToEvaluate.UE = @(h,ap,a,e,s,lambda) (1-e)*(1-exp(-lambda*h));
FnsToEvaluate.EU = @(h,ap,a,e,s,delta) e*delta;

% Group membership depends on assets at the start of the month.
FnsToEvaluate.poorU  = @(h,ap,a,e,s,wealthCut) (1-e)*(a<=wealthCut);
FnsToEvaluate.richU  = @(h,ap,a,e,s,wealthCut) (1-e)*(a>wealthCut);
FnsToEvaluate.poorUE = @(h,ap,a,e,s,wealthCut,lambda) (1-e)*(a<=wealthCut)*(1-exp(-lambda*h));
FnsToEvaluate.richUE = @(h,ap,a,e,s,wealthCut,lambda) (1-e)*(a>wealthCut)*(1-exp(-lambda*h));

FnsToEvaluate.assets = @(h,ap,a,e,s) a;
FnsToEvaluate.search = @(h,ap,a,e,s) (1-e)*h;
FnsToEvaluate.consumption = @(h,ap,a,e,s,r,w,bU) (1+r)*a + (1-e)*bU + e*w*s - ap;

%% 6. Aggregate the outcomes and compute conditional rates
AggVars = EvalFnOnAgentDist_AggVars_InfHorz(StationaryDist,PolicyIndexes, ...
    FnsToEvaluate,Params,[],n_h,n_a,n_s,h_grid,a_grid,s_grid,simoptions);

names = fieldnames(FnsToEvaluate);
for j = 1:numel(names)
    name = names{j};
    ModelMoments.(name) = gather(AggVars.(name).Mean);
end

% Divide each flow by its origin stock, including within each wealth group.
ModelMoments.pUE = ModelMoments.UE / ModelMoments.U;
ModelMoments.pEU = ModelMoments.EU / ModelMoments.E;
ModelMoments.pUEpoor = ModelMoments.poorUE / ModelMoments.poorU;
ModelMoments.pUErich = ModelMoments.richUE / ModelMoments.richU;
ModelMoments.meanSearchU = ModelMoments.search / ModelMoments.U;

%% 7. Return policies in levels and check the initial and final solutions
if nargout > 1
    % Convert indices to levels with or without interpolation.
    PolicyValues = PolicyInd2Val_InfHorz(PolicyIndexes,n_h,n_a,n_s,h_grid,a_grid,vfoptions);
    aprime = reshape(PolicyValues(2,:,:,:),n_a,2,n_s);

    % Compute consumption on the GPU across all productivity states.
    assetsWithInterest = (1 + Params.r) * a_grid;
    wages = Params.w * reshape(s_grid,1,1,n_s);
    c = zeros(n_a,2,n_s,'like',a_grid);
    c(:,1,:) = assetsWithInterest + Params.bU - aprime(:,1,:);
    c(:,2,:) = assetsWithInterest + wages - aprime(:,2,:);

    V = gather(V);
    StationaryDist = gather(StationaryDist);
    Policy.indices = gather(PolicyIndexes);
    Policy.h = gather(reshape(PolicyValues(1,:,:,:),n_a,2,n_s));
    Policy.aprime = gather(aprime);
    Policy.c = gather(c);

    Diagnostics = check_solution(Params,Grids,Options,ModelMoments,V,Policy,StationaryDist);
end

end %end function
