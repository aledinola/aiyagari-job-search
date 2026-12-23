function Grids = create_grids(Params,Grids)
% CREATE_GRIDS Construct the state and effort grids and productivity transitions.
%
% INPUTS:
% Params: Structure with log productivity persistence rho_s and innovation
%         standard deviation sigma_s.
% Grids:  Structure with grid sizes n_a, n_h, n_s, asset bounds a_min, a_max
%         and effort bounds h_min, h_max. The lower effort bound must be zero.
%
% OUTPUTS:
% Grids: Input structure extended with asset, effort and productivity columns
%        a_grid [n_a,1], h_grid [n_h,1] and s_grid [n_s,1], employment states
%        semiz_grid = [0;1] and the [n_s,n_s] transition matrix pi_s.
%        Asset, effort and employment grids are CPU arrays. The Toolkit
%        determines whether s_grid and pi_s are on the CPU or GPU.
%        Row i of pi_s gives next month's probabilities from productivity i.

if abs(Params.rho_s) >= 1 || Params.sigma_s <= 0
    error('Productivity requires abs(rho_s) < 1 and sigma_s > 0.')
end

if Grids.a_min >= Grids.a_max
    error('a_min must be smaller than a_max.')
end

if Grids.h_min ~= 0
    error('h_min must be zero.')
end

if Grids.h_max <= Grids.h_min
    error('h_max must be greater than h_min.')
end

% Asset points are denser near the borrowing limit. Effort includes zero.
Grids.a_grid = Grids.a_min + (Grids.a_max - Grids.a_min) ...
    * linspace(0,1,Grids.n_a)'.^2;
Grids.h_grid = linspace(Grids.h_min,Grids.h_max,Grids.n_h)';
Grids.semiz_grid = [0; 1];    % unemployed, employed

% Section 8.3. Discretize log productivity and normalize mean productivity to one.
[log_s,Grids.pi_s] = discretizeAR1_Rouwenhorst(0,Params.rho_s,Params.sigma_s, ...
    Grids.n_s);
s_grid = exp(log_s);
mean_s = MarkovChainMoments(s_grid,Grids.pi_s);
Grids.s_grid = s_grid / mean_s;

end %end function
