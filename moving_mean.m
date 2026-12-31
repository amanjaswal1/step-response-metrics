function y = moving_mean(x, n)
%MOVING_MEAN  Centred moving average over about n samples (always an odd number).
%   Near the two ends the window shrinks, so the output has the same length.
%   Centred means that it also uses LATER samples. That is fine for a recording,
%   but it can't run in real time.
    x = x(:);
    h = floor(n / 2);
    if h < 1, y = x; return; end
    N = numel(x);
    c = [0; cumsum(x)];                              % running total, so no loop is needed
    r = min([h * ones(1, N); 0:N-1; N-1:-1:0], [], 1)';   % half width at each sample
    k = (1:N)';
    y = (c(k + r + 1) - c(k - r)) ./ (2*r + 1);
end
