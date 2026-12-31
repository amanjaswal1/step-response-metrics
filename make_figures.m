function make_figures()
%MAKE_FIGURES  Recreate every figure and number in README.md.
    close all; rng(1);
    out_dir = fullfile(fileparts(mfilename('fullpath')), 'figures');
    if ~exist(out_dir, 'dir'), mkdir(out_dir); end
    blue = [0.000 0.447 0.741]; red = [0.800 0.100 0.150]; grey = [0.45 0.45 0.45];
    wn = 30; zeta = 0.5; sigma = 0.02;
    t = (-0.2:1e-4:1.5)';
    [y, x] = second_order(t, wn, zeta);
    fprintf('Exact: overshoot %.2f %%, rise %.1f ms, settling %.1f ms\n', x.overshoot, 1e3*x.rise, 1e3*x.settling);

    %% Figure 1 - one noisy recording and its numbers
    noisy = y + sigma * randn(size(y));
    m = step_metrics(t, noisy, 0, 'window', 0.01);
    ys = noisy; ys(t < 0) = moving_mean(noisy(t < 0), 100); ys(t >= 0) = moving_mean(noisy(t >= 0), 100);
    fig = figure('Visible', 'off', 'Color', 'w'); hold on;
    fill([0 420 420 0], [0.98 0.98 1.02 1.02], [0.85 0.93 0.85], 'EdgeColor', 'none');
    h1 = plot(1e3*t, noisy, '-', 'Color', [0.78 0.78 0.78], 'LineWidth', 0.5);
    h2 = plot(1e3*t, ys, '-', 'Color', blue, 'LineWidth', 2);
    plot(1e3*m.t_peak, 1 + m.overshoot/100, 'o', 'Color', red, 'MarkerFaceColor', red);
    plot(1e3*m.settling*[1 1], [0.35 1.02], '--', 'Color', red, 'LineWidth', 1.3);
    text(1e3*m.t_peak + 8, 1.26, sprintf('overshoot %.1f %%', m.overshoot), 'Color', red);
    text(1e3*m.settling + 6, 0.55, sprintf('settled after %.0f ms', 1e3*m.settling), 'Color', red);
    text(85, 0.55, sprintf('rise time %.1f ms', 1e3*m.rise), 'Color', red);
    text(300, 1.10, '2 % band (green)', 'Color', [0.20 0.45 0.20]);
    grid on; box on; set(gca, 'Layer', 'top'); xlim([-50 420]); ylim([-0.1 1.35]);
    xlabel('time after the step [ms]'); ylabel('response');
    title('Reading a noisy step response');
    legend([h1 h2], {'recording, 2 % noise', '10 ms moving average'}, 'Location', 'southeast');
    save_png(fig, fullfile(out_dir, 'fig1_reading.png'), 950, 600);

    %% Figure 2 - overshoot reading against the length of the average
    T = [0 1 2 3 5 7 10 15 20 30 40 50]; M = 300;
    avg = zeros(size(T)); sd = avg;
    fprintf('\n window   overshoot read (true %.2f %%), %d recordings\n', x.overshoot, M);
    for k = 1:numel(T)
        q = zeros(M, 1);
        for r = 1:M
            w = step_metrics(t, y + sigma * randn(size(y)), 0, 'window', T(k) / 1e3);
            q(r) = w.overshoot;
        end
        avg(k) = mean(q); sd(k) = std(q);
        fprintf('  %2d ms   %.2f +/- %.2f %%\n', T(k), avg(k), sd(k));
    end
    fig = figure('Visible', 'off', 'Color', 'w'); hold on;
    h3 = plot([-2 52], x.overshoot * [1 1], 'k--', 'LineWidth', 1.4);
    Tf = 10:50;
    h2 = plot(Tf, x.overshoot * (1 - (wn * Tf / 1e3).^2 / 24), '-', 'Color', grey, 'LineWidth', 1.8);
    for k = 1:numel(T), plot(T(k) * [1 1], avg(k) + 2 * sd(k) * [-1 1], '-', 'Color', blue, 'LineWidth', 1.3); end
    h1 = plot(T, avg, 'o', 'Color', blue, 'MarkerFaceColor', blue);
    grid on; box on; xlim([-2 52]); ylim([13 24]);
    xlabel('length of the moving average [ms]'); ylabel('overshoot read [%]');
    title('Too little smoothing reads too high, too much reads too low');
    legend([h1 h2 h3], {'mean and 2 standard deviations', 'theory for the flattened peak', 'true value'}, ...
           'Location', 'northeast');
    save_png(fig, fullfile(out_dir, 'fig2_smoothing.png'), 900, 580);

    %% The same recordings, settling time
    s = zeros(M, 1);
    for r = 1:M
        w = step_metrics(t, y + sigma * randn(size(y)), 0, 'window', 0.01); s(r) = 1e3 * w.settling;
    end
    fprintf('\n10 ms average: settling %.0f +/- %.0f ms (exact %.0f)\n', median(s), std(s(isfinite(s))), 1e3 * x.settling);
end

function save_png(fig, file, width_px, height_px)
%SAVE_PNG  Save a figure at a fixed size, always with a white background.
    if isprop(fig, 'Theme'), set(fig, 'Theme', 'light'); end
    set(fig, 'Units', 'pixels', 'Position', [50 50 width_px height_px], 'PaperUnits', 'inches', ...
             'PaperPosition', [0 0 width_px height_px] / 150, 'PaperSize', [width_px height_px] / 150);
    print(fig, file, '-dpng', '-r150');
end
