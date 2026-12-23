function Tables = make_tables(Calibration,theta_vec,ModelMoments,fit_table)
% MAKE_TABLES Assemble the three reports for the baseline solution.
%
% INPUTS:
% Calibration:  Structure containing the Internal parameter table.
% theta_vec:    Numeric column vector of final values in Calibration.Internal order.
% ModelMoments: Structure of scalar moments returned by solve_model.
% fit_table:    [n_mom,6] table returned by compute_distance.
%
% OUTPUTS:
% Tables: Structure with three tables. Parameters includes FinalValue, Fit
%         covers the targets and ModelMoments lists every solver moment.

Tables.Parameters = Calibration.Internal;
Tables.Parameters.FinalValue = theta_vec;
Tables.Fit = fit_table;

moment_names_vec = fieldnames(ModelMoments);
model_moments_vec = cell2mat(struct2cell(ModelMoments));
Tables.ModelMoments = table(moment_names_vec,model_moments_vec, ...
    'VariableNames',{'Name','Model'});

end %end function
