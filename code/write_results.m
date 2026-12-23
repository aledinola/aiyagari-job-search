function write_results(Tables,Figures,results)
% WRITE_RESULTS Export baseline reports to CSV and available figures to PDF.
%
% INPUTS:
% Tables:  Structure with Parameters, Fit and ModelMoments from make_tables.
% Figures: Structure of handles from make_figures, or struct() to skip plots.
% results: Path to the results directory.
%
% OUTPUTS:
% No return value. Writes CSV files in tables and PDF files in figures.

%% 1. Export tables to CSV
table_dir = fullfile(results,'tables');
if ~isfolder(table_dir)
    mkdir(table_dir)
end
writetable(Tables.Parameters,fullfile(table_dir,'parameters.csv'))
writetable(Tables.Fit,fullfile(table_dir,'fit.csv'))
writetable(Tables.ModelMoments,fullfile(table_dir,'model_moments.csv'))

%% 2. Export figures to PDF
figure_dir = fullfile(results,'figures');
if ~isempty(fieldnames(Figures)) && ~isfolder(figure_dir)
    mkdir(figure_dir)
end
if isfield(Figures,'SearchEffort')
    exportgraphics(Figures.SearchEffort,fullfile(figure_dir,'search_effort.pdf'))
end

end %end function
