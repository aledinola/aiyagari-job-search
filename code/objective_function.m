function Q = objective_function(theta,Params,Grids,Options,Calibration)
% Algorithm 5. Apply the candidate, solve the model, then measure the fit.
ParamsLocal = update_params(Params,theta,Calibration.Internal.Name);
ModelMoments = solve_model(ParamsLocal,Grids,Options);
targets = Calibration.Targets;
Q = compute_distance(ModelMoments,cellstr(targets.Name),targets.Target,targets.Weight);

end %end function
