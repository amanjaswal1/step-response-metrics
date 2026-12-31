function m = step_metrics(t, y, t0, varargin)
%STEP_METRICS  Rise time, overshoot, settling time and error of a step response.
%   m = step_metrics(t, y, t0)
%   m = step_metrics(t, y, t0, 'ref', 1, 'window', 0.01, 'band', 0.02)
%
%   t, y     equally spaced time [s] and signal, with some data before the step
%   t0       time of the step
%   ref      wanted final value (only used for the error; default: none)
%   window   length of the moving average [s] that removes noise (default 0 = off)
%   band     settling band as a fraction of the step (default 0.02)
%
%   m.from, m.to   levels before the step and at the end (mean of the last 20 %)
%   m.rise         time from 10 % to 90 % of the step
%   m.overshoot    highest point above the final level, in % of the step
%   m.t_peak       time of the highest point, counted from t0
%   m.settling     time after which y stays inside the band (Inf = never)
%   m.error        final level minus ref
%   m.noise        standard deviation at the end, in % of the step, before smoothing
%   m.band         the band that was used. It is wider than asked if the noise needs it
    o = struct('ref', NaN, 'window', 0, 'band', 0.02);
    for k = 1:2:numel(varargin), o.(varargin{k}) = varargin{k+1}; end
    t = t(:); y = y(:);
    before = t < t0; after = ~before;
    if nnz(before) < 2 || nnz(after) < 10
        error('step_metrics:data', 'Need samples before and after the step.');
    end
    % Smooth each side alone, so the step itself is not smeared into the past.
    raw = y;
    n = round(o.window / (t(2) - t(1)));
    y(before) = moving_mean(y(before), n);
    y(after)  = moving_mean(y(after), n);

    tw = t(after) - t0;
    last = tw >= 0.8 * tw(end);
    ya = raw(after);
    m.from = mean(raw(before));
    m.to   = mean(ya(last));
    step = m.to - m.from;
    if abs(step) < 3 * std(ya(last))
        error('step_metrics:step', 'The step is hidden in the noise.');
    end
    s = (y(after) - m.from) / step;                 % 0 before the step, 1 when settled
    % The average has fewer samples to work with at the very end, so leave that part out.
    keep = 1:numel(s) - floor(n / 2);
    s = s(keep); tw = tw(keep); last = last(keep);

    m.rise = crossing(tw, s, 0.9) - crossing(tw, s, 0.1);
    [top, ip] = max(s);
    m.overshoot = 100 * max(0, top - 1);
    m.t_peak = tw(ip);
    % Among N samples of pure noise, some will be large by chance. With this width
    % the chance that ANY of them leaves the band is below 1 %.
    N = numel(s) / max(n, 1);
    m.band = max(o.band, std(s(last)) * sqrt(2 * log(N / 0.01)));
    out = find(abs(s - 1) > m.band, 1, 'last');
    if isempty(out)
        m.settling = 0;
    elseif out == numel(s)
        m.settling = Inf;
    else                                            % interpolate the crossing
        a = abs(s(out) - 1); b = abs(s(out+1) - 1);
        m.settling = tw(out) + (a - m.band) / (a - b) * (tw(out+1) - tw(out));
    end
    m.error = m.to - o.ref;
    m.noise = 100 * std(ya(last)) / abs(step);
end

function tc = crossing(t, s, level)
% First time that s reaches the level, with a straight line between samples.
    i = find(s >= level, 1);
    if i == 1, tc = t(1); return; end
    tc = t(i-1) + (level - s(i-1)) / (s(i) - s(i-1)) * (t(i) - t(i-1));
end
