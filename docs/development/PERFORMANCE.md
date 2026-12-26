# Status and tab title performance

[Developer guide](../DEVELOPMENT.md) · [Run the benchmark](#run-the-benchmark) · [Measurements](#measurements)

## What to preserve

- **Idle windows.** Poll the active key table every 200 ms. WezTerm
  20240203 uses the left status call to schedule another poll, even when
  the text is unchanged. Without it, **CMD** can stay visible after the
  two-second prefix expires. Publish the right side only when it changes.
- **Layout.** The window title event supplies the tab count, even when
  the bar is hidden. A visible bar can enumerate tabs once if the first
  poll arrives before that event. Recompute layout on a change to width,
  count, mode or workspace. Skip mux layout reads while the bar is hidden.
- **Titles.** Skip invisible labels and avoid reading the directory when
  only the index fits. For visible automatic names, compare the actual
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

Linux x86-64, WezTerm `20240203-110809-5046fc22`. Each value is the median
of three paired runs against [the previous configuration](https://github.com/abhi-k9/wezterm-config/commit/f08da31615103c472c875e867362596148e365e2).
Times are **microseconds of process CPU per callback workload**.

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
