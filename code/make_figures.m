function Figures = make_figures(Grids,Policy)
% MAKE_FIGURES Plot the baseline search policy.
%
% INPUTS:
% Grids:  Structure with asset and productivity grids a_grid and s_grid.
% Policy: Structure with effort h [n_a,2,n_s] from solve_model.
%
% OUTPUTS:
% Figures: Structure with the SearchEffort figure handle.

Figures.SearchEffort = figure('Color','w');
plot(Grids.a_grid,squeeze(Policy.h(:,1,:)),'LineWidth',1.4)
xlabel('Assets')
ylabel('Search effort when unemployed')
legend(compose('s = %.2f',gather(Grids.s_grid)),'Location','best')

end %end function
