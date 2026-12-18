function Grids = create_grids(Params,Grids)
% CREATE_GRIDS Construct the state and effort grids and productivity transitions.
%
% INPUTS:
% Params: Structure with log productivity persistence rho_s and innovation
%         standard deviation sigma_s.
% Grids:  Structure with grid sizes n_a, n_h, n_s and upper bounds a_max, h_max.
%
% OUTPUTS:
% Grids: Input structure extended with asset, effort and productivity columns
%        a_grid [n_a,1], h_grid [n_h,1] and s_grid [n_s,1], employment states
%        semiz_grid = [0;1] and the [n_s,n_s] transition matrix pi_s.
%        All four grids and pi_s are GPU arrays. Sizes and bounds stay on the CPU.
%        Row i of pi_s gives next month's probabilities from productivity i.

% Asset points are denser near the borrowing limit. Effort includes zero.
Grids.a_grid = gpuArray(Grids.a_max * linspace(0,1,Grids.n_a)'.^2);
Grids.h_grid = gpuArray(linspace(0,Grids.h_max,Grids.n_h)');
Grids.semiz_grid = gpuArray([0; 1]);    % unemployed, employed

% Section 8.3. Discretize log productivity and normalize mean productivity to one.
rouwenhorstoptions.parallel = 2;    % Return the grid and transitions on the GPU.
[log_s,Grids.pi_s] = discretizeAR1_Rouwenhorst(0,Params.rho_s,Params.sigma_s, ...
    Grids.n_s,rouwenhorstoptions);
s_grid = exp(log_s);
mean_s = MarkovChainMoments(s_grid,Grids.pi_s);
Grids.s_grid = s_grid / mean_s;

end %end function
