function utility = ReturnFn(h,aprime,a,employed,s,r,w,bU,sigma,kappa,eta)
% Period return for both employment states. No voluntary quits.
income = (1-employed)*bU + employed*w*s;
c = (1+r)*a + income - aprime;

utility = -Inf;
if c > 0
    if sigma == 1
        consumptionUtility = log(c);
    else
        consumptionUtility = (c^(1-sigma) - 1)/(1-sigma);
    end
    % When employed, effort is costly but cannot affect job retention.
    searchCost = kappa*h^eta/eta;
    utility = consumptionUtility - searchCost;
end
end
