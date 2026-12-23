function write_results(Tables,Figures,results,export_latex)
% WRITE_RESULTS Export baseline reports to CSV and LaTeX and figures to PDF.
%
% INPUTS:
% Tables:  Structure with Parameters, Fit and ModelMoments from make_tables.
% Figures: Structure of handles from make_figures, or struct() to skip plots.
% results: Path to the results directory.
% export_latex: Logical scalar enabling LaTeX tabular fragments.
%
% OUTPUTS:
% No return value. Writes CSV files in tables and PDF files in figures.
% Optionally writes one tabular per table in latex for use with booktabs.

%% 1. Export tables to CSV
table_dir = fullfile(results,'tables');
if ~isfolder(table_dir)
    mkdir(table_dir)
end
writetable(Tables.Parameters,fullfile(table_dir,'parameters.csv'))
writetable(Tables.Fit,fullfile(table_dir,'fit.csv'))
writetable(Tables.ModelMoments,fullfile(table_dir,'model_moments.csv'))

%% 2. Export tables to LaTeX
if export_latex
    latex_dir = fullfile(results,'latex');
    if ~isfolder(latex_dir)
        mkdir(latex_dir)
    end

    % Labels are separate from the field names used in the CSV files.
    Labels.beta = '$\beta$';
    Labels.sigma = '$\sigma$';
    Labels.r = '$r$';
    Labels.w = '$w$';
    Labels.bU = '$b^U$';
    Labels.delta = '$\delta$';
    Labels.rho_s = '$\rho_s$';
    Labels.sigma_s = '$\sigma_s$';
    Labels.lambda = '$\lambda$';
    Labels.kappa = '$\kappa$';
    Labels.eta = '$\eta$';
    Labels.wealthCut = 'Wealth cutoff';

    Labels.U = 'Unemployment rate';
    Labels.E = 'Employment rate';
    Labels.UE = 'U--E flow';
    Labels.EU = 'E--U flow';
    Labels.poorU = 'Unemployed and wealth-poor (population share)';
    Labels.richU = 'Unemployed and wealth-rich (population share)';
    Labels.poorUE = 'U--E flow, wealth-poor';
    Labels.richUE = 'U--E flow, wealth-rich';
    Labels.assets = 'Mean liquid assets';
    Labels.income = 'Mean monthly income';
    Labels.search = 'Mean search effort, all workers';
    Labels.consumption = 'Mean monthly consumption';
    Labels.wealthToIncome = 'Wealth-to-income ratio';
    Labels.pUE = 'U--E transition rate';
    Labels.pEU = 'E--U transition rate';
    Labels.pUEpoor = 'U--E rate, wealth-poor';
    Labels.pUErich = 'U--E rate, wealth-rich';
    Labels.meanSearchU = 'Mean search effort, unemployed';

    reports = {Tables.Parameters, Tables.Fit, Tables.ModelMoments};
    filenames = {'parameters.tex','fit.tex','model_moments.tex'};
    headers = {'Parameter & Initial & Lower & Upper & Final value', ...
        'Moment & Target & Model & Rel. deviation & Weight & Contribution', ...
        'Moment & Model'};

    for i_table = 1:numel(reports)
        report = reports{i_table};
        filename = fullfile(latex_dir,filenames{i_table});
        [fid,message] = fopen(filename,'w','n','UTF-8');
        if fid < 0
            error('Cannot write %s. %s',filename,message)
        end
        close_file = onCleanup(@() fclose(fid));

        alignment = ['l',repmat('r',1,width(report)-1)];
        fprintf(fid,'%s\n',['\begin{tabular}{',alignment,'}'],'\toprule', ...
            [headers{i_table},' \\'],'\midrule');
        for i_row = 1:height(report)
            name = report.Name{i_row};
            if isfield(Labels,name)
                label = Labels.(name);
            else
                % Of the LaTeX special characters, only _ is valid in MATLAB names.
                label = strrep(name,'_','\_');
            end
            fprintf(fid,'%s',label);
            for i_col = 2:width(report)
                value = report{i_row,i_col};
                if isnan(value)
                    entry = '---';
                elseif isinf(value)
                    if value > 0
                        entry = '$+\infty$';
                    else
                        entry = '$-\infty$';
                    end
                elseif value ~= 0 && abs(value) < 1e-4
                    parts = strsplit(sprintf('%.4e',value),'e');
                    entry = sprintf('$%s \\times 10^{%d}$',parts{1},str2double(parts{2}));
                else
                    entry = sprintf('$%.4f$',value);
                end
                fprintf(fid,' & %s',entry);
            end
            fprintf(fid,'%s\n',' \\');
        end
        fprintf(fid,'%s\n','\bottomrule','\end{tabular}');
        clear close_file
    end
end

%% 3. Export figures to PDF
figure_dir = fullfile(results,'figures');
if ~isempty(fieldnames(Figures)) && ~isfolder(figure_dir)
    mkdir(figure_dir)
end
if isfield(Figures,'SearchEffort')
    exportgraphics(Figures.SearchEffort,fullfile(figure_dir,'search_effort.pdf'))
end
if isfield(Figures,'ComparativeStatics')
    exportgraphics(Figures.ComparativeStatics,fullfile(figure_dir,'comparative_statics.pdf'))
end

end %end function
