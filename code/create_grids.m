function Grids = create_grids(Params,Spec)
% Fixed across candidate parameters. Search transitions belong in solve_model.
assert(all([Spec.na,Spec.nh,Spec.ns]>=2) && Spec.amax>0 && Spec.hmax>0);
Grids.a = Spec.amax * linspace(0,1,Spec.na)'.^2;
Grids.h = linspace(0,Spec.hmax,Spec.nh)';
Grids.semiz = [0;1];    % unemployed, employed

% Symmetric Rouwenhorst approximation to log productivity (Section 8.3).
rho = Params.rho_s;
assert(abs(rho)<1 && Params.sigma_s>0);
p = (1+rho)/2;
P = [p,1-p;1-p,p];
for n = 3:Spec.ns
    z = zeros(n-1,1);
    B = [P,z;zeros(1,n)];
    P = p*B + (1-p)*(circshift(B,[0,1]) + circshift(B,[1,0])) + p*circshift(B,[1,1]);
    P(2:end-1,:) = P(2:end-1,:)/2;
end
halfWidth = Params.sigma_s*sqrt((Spec.ns-1)/(1-rho^2));
s = exp(linspace(-halfWidth,halfWidth,Spec.ns)');
% Solve for the invariant probabilities, imposing unit mass.
mu = [eye(Spec.ns)-P';ones(1,Spec.ns)] \ [zeros(Spec.ns,1);1];
Grids.s = s/(mu'*s);
Grids.pi_s = P;
end
