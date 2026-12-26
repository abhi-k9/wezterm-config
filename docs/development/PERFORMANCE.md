# Status and tab title performance

[Developer guide](../DEVELOPMENT.md) · [Run the benchmark](#run-the-benchmark) · [Measurements](#measurements)

## What to preserve

- **Idle windows.** Poll the active key table every 200 ms. WezTerm
  20240203 uses the left status call to schedule another poll, even when
  the text is unchanged. Without it, **CMD** can stay visible after the
  two-second prefix expires. Publish the right side only when it changes.
- **Reloads.** `initialize_window` installs the new state before reading
  the effective configuration. That read can yield. A title callback in
  the meantime still sees the previous mode. When the older poll resumes,
  it must leave the new palette and status alone.
- **Layout.** `tab_count` holds the latest window title snapshot, even
  when the bar is hidden. `layout_count` records how many tabs the last
  width calculation covered. A change to the count, width, mode or
  workspace triggers a new calculation. The first poll can enumerate
  tabs once if it arrives before a title event. Once the bar is known
  to be hidden, skip mux layout reads.
- **Titles.** Skip invisible labels and avoid reading the directory when
  only the index fits. Manual names also skip the pane title and directory
  in the fuzzy selector. For visible automatic names, compare the actual
  directory path on each call. A shell can change folders without changing
  its title. Also check the tab and pane IDs, manual name and pane title.
  Measure the full name once and clip the final label to the current cell
  budget on each pass.
- **Memory.** Each Lua configuration keeps up to 64 window entries and
  256 tab entries in insertion order. Never retain window or pane handles.
  Names with more than 4,096 bytes of combined input bypass the cache.
  Reloads and window overrides invalidate the affected state.

[Status tests](../../tests/status.lua) count calls and check the resulting
text. Run the [test suite](../DEVELOPMENT.md#run-the-checks) and check
[real windows](../DEVELOPMENT.md#verify-on-each-machine) before relying on
the timings. CI uses deterministic checks without timing thresholds.

## Run the benchmark

From the checkout root, use the same command in Bash, Zsh, Fish, PowerShell
or Command Prompt. It needs only WezTerm.

```sh
wezterm --config-file ./tests/benchmark.lua show-keys --lua
```

Look for `us/op` and `Lua bytes/op` alongside the normal keymap output.
The [benchmark](../../tests/benchmark.lua) loads the shared config with
the test directory as its config directory. To compare revisions, set
`WEZTERM_BENCH_CONFIG` to the absolute path of a trusted second copy of
`.wezterm.lua`. Use the same benchmark and WezTerm executable for both.
Alternate runs on an idle machine. Unset the variable when finished.

The benchmark calls the real Lua formatters with simulated windows, mux
data and status setters. Each rebuild measures and fits the tabs in two
passes and formats one window title. Each pane has the title `nvim` and
a distinct, already resolved file URL. The default width is 120 columns.
The wide case uses 2,500 columns so all 100 names fit. The hidden case
still calls the formatters to measure the cost of skipping the work.

After warmup, each run reports the median of five samples using Lua’s
`os.clock()`. A separate batch of 100 operations measures Lua heap growth
with garbage collection paused. These figures exclude startup, native
event delivery, OS directory discovery and rendering. Small differences
can reflect machine load and timer precision.

## Measurements

Both comparisons used WezTerm `20240203-110809-5046fc22` on Linux x86-64.
Times are **microseconds of process CPU per callback workload**. Compare
revisions within each run because machine load varies between sessions.

### Simplification check

The baseline was [9b48d1c](https://github.com/abhi-k9/wezterm-config/commit/9b48d1c4b293b6274e7483b013a79492374efc64).
The first two columns of timings show medians from ten pairs of benchmark
runs on the same CPU core, reversing the order each pair. To investigate
timing variation, a separate check loaded both revisions in one WezTerm
process and alternated the same workloads for 40 pairs of samples. The
last two columns show the medians from that check.

| Workload | Before | After | Same process before | Same process after |
| --- | ---: | ---: | ---: | ---: |
| Visible rebuild, 1 tab | 3.647 | 3.525 | 3.717 | 3.537 |
| Visible rebuild, 10 tabs | 42.143 | 40.055 | 47.145 | 40.351 |
| Visible rebuild, 50 tabs | 60.858 | 55.198 | 68.318 | 62.640 |
| Visible rebuild, 100 tabs | 125.095 | 116.615 | 134.205 | 102.960 |
| Wide rebuild, 100 tabs | 351.890 | 350.340 | 343.470 | 321.000 |
| Hidden rebuild, 100 tabs | 36.070 | 40.690 | 34.655 | 33.860 |
| Idle default workspace, 100 tabs | 0.520 | 0.561 | 0.627 | 0.599 |
| Idle named workspace, 1 tab | 0.550 | 0.557 | 0.559 | 0.603 |
| Idle named workspace, 100 tabs | 0.529 | 0.482 | 0.528 | 0.561 |
| CMD poll, 1 tab | 0.538 | 0.556 | 0.539 | 0.533 |
| CMD poll, 100 tabs | 0.512 | 0.506 | 0.573 | 0.600 |
| Hidden CMD poll, 100 tabs | 0.300 | 0.302 | 0.337 | 0.344 |

Visible rebuilds took less CPU in both comparisons. Hidden rebuilds varied
in direction and all poll medians changed by less than 0.05 µs. Estimated
Lua bytes per operation stayed the same in all twelve workloads. The warm
heap in the separate processes grew from **214.9 to 215.6 KiB**.

### Original caching changes

These are the medians of three paired runs comparing
[f08da31](https://github.com/abhi-k9/wezterm-config/commit/f08da31615103c472c875e867362596148e365e2)
with [9b48d1c](https://github.com/abhi-k9/wezterm-config/commit/9b48d1c4b293b6274e7483b013a79492374efc64).

| Workload | Before | After | Reduction |
| --- | ---: | ---: | ---: |
| Visible rebuild, 1 tab | 8.78 | 3.71 | 58% |
| Visible rebuild, 10 tabs | 63.81 | 34.91 | 45% |
| Visible rebuild, 50 tabs | 391.01 | 58.27 | 85% |
| Visible rebuild, 100 tabs | 760.87 | 145.52 | 81% |
| Wide rebuild, 100 tabs | 930.01 | 370.21 | 60% |
| Hidden rebuild, 100 tabs | 720.26 | 37.75 | 95% |
| Idle default workspace, 100 tabs | 0.64 | 0.57 | 11% |
| Idle named workspace, 1 tab | 2.19 | 0.64 | 71% |
| Idle named workspace, 100 tabs | 2.50 | 0.56 | 78% |
| CMD poll, 1 tab | 1.72 | 0.48 | 72% |
| CMD poll, 100 tabs | 2.55 | 0.62 | 76% |
| Hidden CMD poll, 100 tabs | 2.74 | 0.36 | 87% |

For an idle named workspace with 100 tabs, estimated Lua allocations fell
from **1,672 to 1.3 bytes per poll**. The warm Lua heap after collection grew
from **175.1 to 215.0 KiB** with 100 tabs. That includes the loaded code,
test data and caches. Native memory and end-to-end GUI latency require
separate measurements.
