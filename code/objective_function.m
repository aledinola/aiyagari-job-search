function Q = objective_function(theta,Params,Grids,Options,Calibration)
% Algorithm 5. Only the scalar distance is passed back to fminsearchbnd.
ParamsLocal = update_params(Params,theta,Calibration.Internal.Name);
ModelMoments = solve_model(ParamsLocal,Grids,Options);
Q = compute_distance(ModelMoments,Calibration.Targets);
end
