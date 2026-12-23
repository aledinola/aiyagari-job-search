function Tables = make_tables(Calibration,theta,ModelMoments,fit_table)
% MAKE_TABLES Assemble the three reports for the baseline solution.
%
% INPUTS:
% Calibration: Structure with the internal parameter table.
% theta:       [n_internal_params,1] final values in Calibration.Internal order.
% ModelMoments: Structure of scalar moments returned by solve_model.
% fit_table:   [n_targets,6] table returned by compute_distance.
%
% OUTPUTS:
% Tables: Structure with Parameters (including FinalValue), Fit (targets only)
%         and ModelMoments (one Name and Model row per solver moment).

Tables.Parameters = Calibration.Internal;
Tables.Parameters.FinalValue = theta;
Tables.Fit = fit_table;

moment_names_vec = fieldnames(ModelMoments);
model_moments_vec = cell2mat(struct2cell(ModelMoments));
Tables.ModelMoments = table(moment_names_vec,model_moments_vec, ...
    'VariableNames',{'Name','Model'});

end %end function
