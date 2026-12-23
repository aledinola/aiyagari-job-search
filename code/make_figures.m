function Figures = make_figures(Params,Grids,Policy,ModelMoments,CompStatResults)
% MAKE_FIGURES Plot the baseline search policy and optional comparative statics.
%
% INPUTS:
% Params:          Baseline parameter structure after any calibration.
% Grids:           Structure with asset and productivity grids a_grid and s_grid.
% Policy:          Structure with effort h [n_a,2,n_s] from solve_model.
% ModelMoments:    Scalar moments from the same baseline solution.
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
ax = gobjects(n_mom,n_params_varied);

for i_mom = 1:n_mom
    moment_name = CompStatResults.moment_names{i_mom};
    y0 = ModelMoments.(moment_name);
    target = CompStatResults.data_moments(i_mom);

    for i_param = 1:n_params_varied
        ax(i_mom,i_param) = nexttile(layout);
        param_name = CompStatResults.param_names{i_param};
        x0 = Params.(param_name);
        x = CompStatResults.param_grid(:,i_param);
        y = CompStatResults.moments(:,i_mom,i_param);
        y(~isfinite(y)) = NaN;

        plot(x,y,'Color',[0.05 0.36 0.68],'LineWidth',1.7,'DisplayName','Model')
        hold on
        plot(x0,y0,'o','MarkerSize',6,'MarkerEdgeColor','w', ...
            'MarkerFaceColor',[0.05 0.20 0.32],'DisplayName','Baseline')
        xline(x0,'--','Color',[0.35 0.38 0.42],'DisplayName','Baseline parameter')
        if isfinite(target)
            yline(target,'--','Color',[0.82 0.33 0.09],'LineWidth',1.2,'DisplayName','Target')
        end
        axis padded
        grid on
        box off

        if i_mom == 1
            title(param_name,'Interpreter','none')
        end
        if i_param == 1
            ylabel(moment_name,'Interpreter','none')
        end
    end
    linkaxes(ax(i_mom,:),'y')
end

% Use a panel with an empirical target for the shared legend if possible.
legend_row = find(isfinite(CompStatResults.data_moments),1);
if isempty(legend_row)
    legend_row = 1;
end
key = legend(ax(legend_row,1),'Orientation','horizontal','Box','off');
key.Layout.Tile = 'south';

end %end function
