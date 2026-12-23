function Figures = make_figures(Grids,Policy,CompStatResults)
% MAKE_FIGURES Plot the baseline search policy and optional comparative statics.
%
% INPUTS:
% Grids:  Structure with asset and productivity grids a_grid and s_grid.
% Policy: Structure with effort h [n_a,2,n_s] from solve_model.
% CompStatResults: Sweep structure from run_comparative_statics, or [].
%
% OUTPUTS:
% Figures: Structure with SearchEffort and, if available, ComparativeStatics handles.

%% 1. Search effort by productivity
Figures.SearchEffort = figure('Color','w');
plot(Grids.a_grid,squeeze(Policy.h(:,1,:)),'LineWidth',1.4)
xlabel('Assets')
ylabel('Search effort when unemployed')
legend(compose('s = %.2f',gather(Grids.s_grid)),'Location','best')

%% 2. Comparative statics, with a common scale for each moment
if isempty(CompStatResults)
    return
end

n_mom = numel(CompStatResults.moment_names);
n_params_varied = numel(CompStatResults.param_names);
Figures.ComparativeStatics = figure('Color','w','Units','pixels', ...
    'Position',[50 50 max(540,330*n_params_varied) max(360,245*n_mom)]);
layout = tiledlayout(n_mom,n_params_varied,'TileSpacing','compact','Padding','compact');
legend_row = find(isfinite(CompStatResults.data_moments),1);
if isempty(legend_row)
    legend_row = 1;
end
for i_mom = 1:n_mom
    baseline = CompStatResults.baseline_moments(i_mom);
    target = CompStatResults.data_moments(i_mom);
    row_values = CompStatResults.moments(:,i_mom,:);
    row_values = [row_values(:); baseline; target];
    row_values = row_values(isfinite(row_values));
    if isempty(row_values)
        y_limits = [0 1];
    else
        low = min(row_values);
        high = max(row_values);
        padding = 0.08*(high-low);
        if padding == 0
            padding = 0.05*max(1,abs(low));
        end
        y_limits = [low-padding high+padding];
    end

    for i_param = 1:n_params_varied
        ax = nexttile(layout);
        x = CompStatResults.param_grid(:,i_param);
        y = CompStatResults.moments(:,i_mom,i_param);
        y(~isfinite(y)) = NaN;
        x0 = CompStatResults.baseline_params(i_param);
        x_limits = [min(x(1),x0) max(x(end),x0)];
        x_padding = 0.04*diff(x_limits);
        xlim(ax,x_limits + [-x_padding x_padding])
        ylim(ax,y_limits)
        hold(ax,'on')
        grid(ax,'on')
        box(ax,'off')
        base_line = xline(ax,x0,'--','Color',[0.35 0.38 0.42]);
        if isfinite(target)
            target_line = yline(ax,target,'--','Color',[0.82 0.33 0.09],'LineWidth',1.2);
        end
        response = plot(ax,x,y,'Color',[0.05 0.36 0.68],'LineWidth',1.7);
        marker = plot(ax,x0,baseline,'o','MarkerSize',6, ...
            'MarkerEdgeColor','w','MarkerFaceColor',[0.05 0.20 0.32]);
        if i_mom == 1
            title(ax,CompStatResults.param_names{i_param},'Interpreter','none')
        end
        if i_param == 1
            ylabel(ax,CompStatResults.moment_names{i_mom},'Interpreter','none')
        end

        % Use one legend, on a panel that includes a target if one exists.
        if i_param == 1 && i_mom == legend_row
            if isfinite(target)
                key = legend(ax,[response marker base_line target_line], ...
                    'Model','Baseline','Baseline parameter','Target');
            else
                key = legend(ax,[response marker base_line], ...
                    'Model','Baseline','Baseline parameter');
            end
            key.Orientation = 'horizontal';
            key.Box = 'off';
            key.Layout.Tile = 'south';
        end
    end
end

end %end function
