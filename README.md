# Step Response Metrics

Reads rise time, overshoot, settling time and error from a **noisy** step response, and shows how much the noise and the smoothing distort those numbers. MATLAB only, no toolboxes.

![Reading](figures/fig1_reading.png?v=3)

## Terms

- **Step response:** what a system does after its input suddenly changes.
- **Rise time:** the time from 10 % to 90 % of the step.
- **Overshoot:** how far the output goes past its final value, in % of the step.
- **Settling time:** the time after which the output stays within 2 % of its final value.
- **Moving average:** each point is replaced by the mean of its neighbours. A longer average removes more noise.
- **Damping** $\zeta$: low damping gives a large overshoot.

## Why it is not trivial

Overshoot is the highest point of the recording. With noise, the highest point is usually also a lucky one, so the reading is too high. Smoothing fixes that, but it also flattens the real peak. For a second-order system with natural frequency $\omega_n$ and an average of length $T$:

$$
\text{overshoot read} \approx \text{true overshoot}\cdot\left(1 - \frac{(\omega_n T)^2}{24}\right)
$$

## Results (300 recordings, 2 % noise, true overshoot 16.30 %)

| Moving average | Overshoot read |
|---|---|
| none | 21.7 ± 0.8 % |
| 10 ms | 16.4 ± 0.2 % |
| 50 ms | 14.9 ± 0.1 % |

- **Unsmoothed, the reading is a third too high on average.** More recordings don't fix it, because the error is not random. Choosing the best of many backtests has the same problem.
- **About a fifth of the rise time works well here:** 10 ms, with a rise time of 54.6 ms.
- **Settling needs a noise-aware band.** Among 15,000 noisy samples, some leave a narrow band by chance. The code widens the band when needed. With the 10 ms average it reads 272 ± 5 ms (exact: 269 ms).

![Smoothing](figures/fig2_smoothing.png?v=3)

## Run it

MATLAB R2019b or newer.

```matlab
t = (-0.2:1e-4:1.5)';
y = second_order(t, 30, 0.5) + 0.02*randn(size(t));
m = step_metrics(t, y, 0, 'ref', 1, 'window', 0.01)
run_tests                 % 7 checks
make_figures              % every figure and number above
```

| File | What it does |
|---|---|
| `step_metrics.m` | All the numbers from one recording |
| `moving_mean.m` | Centred moving average |
| `second_order.m` | Exact test system and its exact metrics |
| `make_figures.m` | Recreates the figures and numbers |
| `run_tests.m` | Checks the code against known answers |

**Checked against:** exact second-order formulas at six damping values, a matrix-exponential solution, and a Taylor series for the flattened peak.

**Limits:** needs equally spaced samples and a recording long enough to settle. The average uses later samples too, so it can't run in real time. The noise is assumed to be random. A regular ripple needs an average over whole ripple cycles.

A personal project, written to log my code in a cleaner form.
