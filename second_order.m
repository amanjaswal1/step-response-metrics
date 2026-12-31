function [y, x] = second_order(t, wn, zeta)
%SECOND_ORDER  Exact unit step response of  wn^2 / (s^2 + 2*zeta*wn*s + wn^2).
%   [y, x] = second_order(t, wn, zeta)      needs 0 < zeta < 1
%   y   response at the times t (0 for t < 0)
%   x   exact values: x.overshoot [%], x.t_peak, x.rise (10 to 90 %), x.settling (2 %)
    r = sqrt(1 - zeta^2); wd = wn * r;
    f = @(t) 1 - exp(-zeta*wn*t) .* (cos(wd*t) + zeta/r * sin(wd*t));
    y = zeros(size(t));
    y(t >= 0) = f(t(t >= 0));
    if nargout < 2, return; end
    x.overshoot = 100 * exp(-pi * zeta / r);
    x.t_peak = pi / wd;
    opt = optimset('TolX', 1e-14 / wn);
    root = @(level, a, b) fzero(@(t) f(t) - level, [a b], opt);
    x.rise = root(0.9, 0, x.t_peak) - root(0.1, 0, x.t_peak);
    % Settling: the peaks sit at n*pi/wd with height exp(-n*pi*zeta/r). Find the last
    % peak outside 2 %; the response enters the band between it and the next peak.
    n = floor(log(1/0.02) * r / (pi * zeta));
    if n == 0
        x.settling = root(0.98, 0, x.t_peak);
    else
        x.settling = root(1 + 0.02 * (-1)^(n+1), n * x.t_peak, (n+1) * x.t_peak);
    end
end
