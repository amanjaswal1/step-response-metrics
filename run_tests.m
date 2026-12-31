function run_tests()
%RUN_TESTS  Run all checks:  >> run_tests
    tests = {@test_formula_against_matrix_exponential, ...
             @test_metrics_against_exact_values, ...
             @test_scale_offset_and_direction, ...
             @test_moving_mean_against_direct_sum, ...
             @test_smoothing_bias, ...
             @test_noise_does_not_ruin_settling, ...
             @test_bad_input_is_rejected};
    n_fail = 0;
    for i = 1:numel(tests)
        name = func2str(tests{i});
        try
            tests{i}();
            fprintf('PASS  %s\n', name);
        catch err
            n_fail = n_fail + 1;
            fprintf('FAIL  %s: %s\n', name, err.message);
        end
    end
    fprintf('%d passed, %d failed\n', numel(tests) - n_fail, n_fail);
    if n_fail > 0, error('run_tests:failed', '%d test(s) failed.', n_fail); end
end

function test_formula_against_matrix_exponential()
% Solve the differential equation step by step, without the formula.
    wn = 30; h = 1e-3; t = (0:h:1)';
    for zeta = [0.2 0.5 0.85]
        A = [0 1; -wn^2, -2*zeta*wn];
        M = expm([A, [0; wn^2]; 0 0 0] * h);
        x = [0; 0; 1]; y = zeros(size(t));
        for k = 2:numel(t), x = M * x; y(k) = x(1); end
        assert(max(abs(y - second_order(t, wn, zeta))) < 1e-10, 'step response');
    end
end

function test_metrics_against_exact_values()
    t = (-0.1:1e-5:1.5)';
    for zeta = [0.2 0.3 0.5 0.7 0.78 0.85]
        [y, x] = second_order(t, 30, zeta);
        m = step_metrics(t, y, 0, 'ref', 1);
        assert(abs(m.overshoot - x.overshoot) < 0.01, 'overshoot');
        assert(abs(m.t_peak - x.t_peak)       < 1e-4, 'peak time');
        assert(abs(m.rise - x.rise)           < 1e-5, 'rise time');
        assert(abs(m.settling - x.settling)   < 2e-4, 'settling time');
        assert(abs(m.error)                   < 1e-4, 'error');
    end
end

function test_scale_offset_and_direction()
% A step from 700 down to 650 at t = 2 s must give the same shape numbers.
    t = (0:1e-4:4)';
    [y, x] = second_order(t - 2, 30, 0.5);
    m = step_metrics(t, 700 - 50 * y, 2, 'ref', 652);
    assert(abs(m.overshoot - x.overshoot) < 0.01 && abs(m.rise - x.rise) < 1e-4, 'shape');
    assert(abs(m.from - 700) < 1e-9 && abs(m.to - 650) < 1e-3 && abs(m.error + 2) < 1e-3, 'levels');
end

function test_moving_mean_against_direct_sum()
    rng(2); x = randn(50, 1);
    y = moving_mean(x, 7); z = zeros(50, 1);
    for k = 1:50
        h = min([3, k - 1, 50 - k]);
        z(k) = mean(x(k-h:k+h));
    end
    assert(max(abs(y - z)) < 1e-12, 'moving mean');
end

function test_smoothing_bias()
% Smoothing flattens the peak. A Taylor series at the peak predicts how much:
% overshoot read = true overshoot * (1 - (wn*T)^2 / 24).
    t = (-0.1:1e-5:1.5)'; wn = 30;
    [y, x] = second_order(t, wn, 0.5);
    for T = [0.01 0.02 0.03]
        m = step_metrics(t, y, 0, 'window', T);
        lost = 1 - m.overshoot / x.overshoot;
        assert(abs(lost / ((wn*T)^2 / 24) - 1) < 0.05, sprintf('T = %g s', T));
    end
end

function test_noise_does_not_ruin_settling()
% 100 noisy recordings: the settling time must stay near the exact value.
    rng(3); t = (-0.2:1e-4:1.5)'; [y, x] = second_order(t, 30, 0.5);
    s = zeros(100, 1);
    for k = 1:100
        m = step_metrics(t, y + 0.02 * randn(size(y)), 0, 'window', 0.01);
        s(k) = m.settling;
    end
    assert(mean(abs(s - x.settling) > 0.05) <= 0.02, 'settling time is far off too often');
end

function test_bad_input_is_rejected()
    t = (0:1e-3:1)'; bad = 0;
    try, step_metrics(t, t, 2);                                 catch, bad = bad + 1; end
    rng(4);
    try, step_metrics(t, randn(size(t)) + 0.1*(t > 0.5), 0.5);  catch, bad = bad + 1; end
    assert(bad == 2, 'should give an error');
end
