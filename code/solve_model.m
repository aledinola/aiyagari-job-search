function [ModelMoments,V,Policy,stationary_dist,Diagnostics] = solve_model(Params,Grids,Options)
% SOLVE_MODEL Solve the household problem at fixed prices (Algorithm 2).
%
% INPUTS:
% Params:  Structure of monthly model parameters, prices and wealth cutoff.
%          The monthly discount factor and interest rate must satisfy beta*(1+r) < 1.
% Grids:   Structure of grids and productivity transitions from create_grids.
% Options: Structure of solver, distribution and diagnostic settings from main.
%
% OUTPUTS:
% ModelMoments:    Structure of scalar stationary means, flows and conditional
%                  rates. A conditional rate is undefined for an empty group.
% V:               [n_a,2,n_s] optimal value by assets, employment and productivity.
% Policy:          Structure with Toolkit indices and [n_a,2,n_s] arrays for
%                  effort h, next month's assets aprime and consumption c.
% stationary_dist: [n_a,2,n_s] stationary probability mass in the same order as V.
% Diagnostics:     Structure of numerical checks returned by check_solution.
%
% Employment index 1 is unemployed and 2 is employed. Requesting only
% ModelMoments skips conversion of policy indices to levels and diagnostics.

%% 1. Check economic restrictions and unpack the grids
if Params.beta <= 0 || Params.beta >= 1 || Params.r <= -1
    error('Require 0 < beta < 1 and r > -1.')
end
if Params.beta*(1 + Params.r) >= 1
    error('The impatience condition beta*(1+r) < 1 must hold.')
end
if Params.delta < 0 || Params.delta > 1
    error('The separation probability must lie in [0,1].')
end
if Params.kappa <= 0 || Params.lambda <= 0 || Params.eta <= 1
    error('Search requires kappa > 0, lambda > 0 and eta > 1.')
end
if Params.sigma <= 0 || Params.w <= 0 || Params.bU <= 0
    error('Risk aversion, wages and unemployment benefits must be positive.')
end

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
pi_semiz = zeros(2,2,n_h);

for i_h = 1:n_h
    h = h_grid(i_h);
    p = 1 - exp(-Params.lambda*h);
    pi_semiz(:,:,i_h) = [1-p,   p;
                         delta, 1-delta];
end

%% 3. Solve the Bellman equation
vfoptions = Options.vfoptions;
vfoptions.n_semiz = 2;
vfoptions.semiz_grid = Grids.semiz_grid;
vfoptions.pi_semiz = pi_semiz;

discount_factor_param_names = {'beta'};
% The Toolkit matches arguments after s to Params fields by name, including bU.
return_fn_handle = @(h,aprime,a,employed,s,r,w,bU,sigma,kappa,eta) ...
    ReturnFn(h,aprime,a,employed,s,r,w,bU,sigma,kappa,eta);

[V,policy_indexes] = ValueFnIter_InfHorz(n_h,n_a,n_s,h_grid,a_grid,s_grid,pi_s, ...
    return_fn_handle,Params,discount_factor_param_names,[],vfoptions);

%% 4. Compute the stationary distribution under the optimal policies
simoptions = Options.simoptions;
simoptions.n_semiz = 2;
simoptions.semiz_grid = Grids.semiz_grid;
simoptions.pi_semiz = pi_semiz;
simoptions.d_grid = h_grid;

% The distribution and moment routines need the same policy indexing as VFI.
simoptions.gridinterplayer = vfoptions.gridinterplayer;
simoptions.ngridinterp     = vfoptions.ngridinterp;

stationary_dist = StationaryDist_InfHorz(policy_indexes,n_h,n_a,n_s,pi_s,simoptions,Params);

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
FnsToEvaluate.income = @(h,ap,a,e,s,w,bU) e*w*s + (1-e)*bU;
FnsToEvaluate.search = @(h,ap,a,e,s) (1-e)*h;
FnsToEvaluate.consumption = @(h,ap,a,e,s,r,w,bU) (1+r)*a + (1-e)*bU + e*w*s - ap;

%% 6. Aggregate the outcomes and compute ratios and conditional rates
AggVars = EvalFnOnAgentDist_AggVars_InfHorz(stationary_dist,policy_indexes, ...
    FnsToEvaluate,Params,[],n_h,n_a,n_s,h_grid,a_grid,s_grid,simoptions);

names = fieldnames(FnsToEvaluate);
for j = 1:numel(names)
    name = names{j};
    ModelMoments.(name) = gather(AggVars.(name).Mean);
end

% Liquid assets relative to annual earnings and unemployment benefits (Section 11).
ModelMoments.wealthToIncome = ModelMoments.assets / (12*ModelMoments.income);

% Divide each flow by its origin stock, including within each wealth group.
ModelMoments.pUE = ModelMoments.UE / ModelMoments.U;
ModelMoments.pEU = ModelMoments.EU / ModelMoments.E;
ModelMoments.pUEpoor = ModelMoments.poorUE / ModelMoments.poorU;
ModelMoments.pUErich = ModelMoments.richUE / ModelMoments.richU;
ModelMoments.meanSearchU = ModelMoments.search / ModelMoments.U;

%% 7. Return policies in levels and check the initial and final solutions
if nargout > 1
    % Convert indices to levels with or without interpolation.
    policy_values = PolicyInd2Val_InfHorz(policy_indexes,n_h,n_a,n_s,h_grid,a_grid,vfoptions);
    policy_values = gather(policy_values);

    V = gather(V);
    stationary_dist = gather(stationary_dist);
    Policy.indices = gather(policy_indexes);
    Policy.h = squeeze(policy_values(1,:,:,:));
    Policy.aprime = squeeze(policy_values(2,:,:,:));

    % Consumption for unemployed (1) and employed (2) workers.
    s_grid = gather(s_grid);
    Policy.c = zeros(n_a,2,n_s);
    assets_with_interest = (1 + Params.r) * a_grid;

    for i_s = 1:n_s
        s = s_grid(i_s);
        Policy.c(:,1,i_s) = assets_with_interest + Params.bU  - Policy.aprime(:,1,i_s);
        Policy.c(:,2,i_s) = assets_with_interest + Params.w*s - Policy.aprime(:,2,i_s);
    end

    Diagnostics = check_solution(Params,Grids,Options,ModelMoments,V,Policy,stationary_dist);
end

end %end function
