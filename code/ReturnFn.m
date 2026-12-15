function utility = ReturnFn(h,aprime,a,employed,s,r,w,bU,sigma,kappa,eta)
% Scalar return for the Toolkit. Strict search costs imply h=0 in employment.
c = (1+r)*a + (1-employed)*bU + employed*w*s - aprime;
utility = -Inf;
if c > 0
    if sigma == 1
        v = log(c);
    else
        v = (c^(1-sigma)-1)/(1-sigma);
    end
    utility = v - kappa*h^eta/eta;
end
end
