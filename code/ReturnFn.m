function utility = ReturnFn(h,aprime,a,employed,s,r,w,bU,sigma,kappa,eta)
% RETURNFN Compute monthly utility net of search costs for one state and choice.
%
% INPUTS:
% h:        Scalar search effort this month.
% aprime:   Scalar assets carried into next month.
% a:        Scalar assets at the start of this month.
% employed: Scalar employment indicator (0 unemployed, 1 employed).
% s:        Scalar current labor productivity in levels.
% r:        Scalar monthly net interest rate.
% w:        Scalar monthly wage per efficiency unit of labor.
% bU:       Scalar monthly unemployment benefit.
% sigma:    Scalar relative risk aversion (1 gives log utility).
% kappa:    Scalar scale parameter of the search cost.
% eta:      Scalar exponent in the search cost kappa*h^eta/eta.
%
% OUTPUTS:
% utility: Scalar period utility, or -Inf for nonpositive consumption.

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

end %end function
