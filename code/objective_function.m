function Q = objective_function(theta,Params,Grids,Options,Calibration)
% OBJECTIVE_FUNCTION Evaluate the calibration objective at one candidate (Algorithm 5).
%
% INPUTS:
% theta:       Numeric vector of n_internal_params values in Calibration.Internal.Name order.
% Params:      Baseline parameter structure, unchanged by this function.
% Grids:       Fixed grid and transition structure returned by create_grids.
% Options:     Solver and distribution settings passed to solve_model.
% Calibration: Structure with n_internal_params internal parameter rows and n_mom target rows.
%              Each target specifies a moment name, data value and weight.
%
% OUTPUTS:
% Q: Scalar weighted sum of squared relative deviations across the targeted moments.
%    An undefined moment with positive weight gives Inf.

ParamsLocal = update_params(Params,theta,Calibration.Internal.Name);
ModelMoments = solve_model(ParamsLocal,Grids,Options);
targets = Calibration.Targets;
Q = compute_distance(ModelMoments,targets.Name,targets.Target,targets.Weight);

end %end function
