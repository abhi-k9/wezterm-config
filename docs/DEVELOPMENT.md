# Developer quick start

[Home](../README.md) · [How the config loads](#how-the-config-loads) · [Automated checks](#run-the-checks) · [Performance](development/PERFORMANCE.md) · [Manual checks](#verify-on-each-machine)

## Try the checkout

For development, use [Git and WezTerm](SETUP.md#1-check-wezterm). Python 3 is
needed only for the tests. From an existing checkout, start at its root.
Otherwise, run these two commands in a folder where you keep projects.

```sh
git clone https://github.com/abhi-k9/wezterm-config.git
cd wezterm-config
```

- [ ] Run `git status --short --branch`. A fresh clone shows only
  `## main...origin/main`. In an existing checkout, note your branch and
  any existing edits so you can preserve them.
- [ ] Run the following command from the folder containing `.wezterm.lua`.
  Look under `key_tables` for both `wezterm = {` and `wezterm_commands = {`.
  Stop on any diagnostics. WezTerm can load defaults and still exit successfully.

```sh
wezterm --config-file ./.wezterm.lua show-keys --lua
```

- [ ] Open a separate window. Expect **APP** on the bottom tab bar.
  [Check the active file](setup/TROUBLESHOOTING.md#find-the-active-file)
  in this window. Its path should point inside your checkout. That loads
  the public example alongside the shared file, keeping your [installed
  settings](setup/PROFILE.md) separate.

```sh
wezterm --config-file ./.wezterm.lua start --always-new-process
```

- [ ] For a first experiment, change `config.font_size` from `13.0` to
  `16.0` in the checkout. Save it. Text in the test window should grow.
- [ ] Restore just that value and save. The font returns to its original
  size. Close the test window and check `git diff -- .wezterm.lua` to
  confirm the experiment left no new edits.

## Where to make a change

| Change | Starting point |
| --- | --- |
| Shared appearance, shell choices or menus | [`.wezterm.lua`](../.wezterm.lua) defines these before input routing. |
| Shortcut | Use `add_wez` for direct WEZ bindings. `add_window_keys` shares font and tab actions with macOS. `commands` holds [prefix commands](INPUT.md#prefix-commands). |
| Mode or tab label | Start with `initialize_window`, `update_layout` or `tab_name`. Review [what to preserve](development/PERFORMANCE.md#what-to-preserve) before changing a callback. |
| Per-machine preferences | Use the [private profile](setup/PROFILE.md) and [shortcut examples](input/CUSTOMIZE.md). Keep the tracked [template](../wezterm.local.lua) safe to load unchanged. |
| Behavior test | [test_config.py](../tests/test_config.py) runs [probe.lua](../tests/probe.lua) with WezTerm. Try `probe(local=...)` for a temporary profile or `scenario='rename'` for the palette callback. |
| User-facing behavior | Update the [shortcut reference](INPUT.md), its linked task guides and the relevant [offline sheets](../cheatsheets/README.md). |

## How the config loads

```mermaid
flowchart TD
  Shared["Build shared defaults and key tables"] --> Local["Apply adjacent wezterm.local.lua if present"]
  Local --> Validate["Validate formatters and shortcuts"]
  Validate --> Final["Build help and hints and fill an empty launch menu"]
  Final --> Global["Prepend enabled APP clipboard defaults"]
  Global --> APP["Start in APP"]
  APP -->|Ctrl+Shift+F12| WEZ["WEZ controls"]
  WEZ -->|Ctrl+Shift+F12| APP
  WEZ -->|Ctrl+Shift+Space| CMD["CMD"]
  CMD -->|Command or timeout| WEZ
```

- **Profiles.** The loader accepts Lua source, including a UTF-8 BOM.
  Only a missing file is optional. The function edits shared defaults
  in place. `validate_formatters` and `validate_shortcuts` check those
  edits before `finalize_config` builds the reference and fills in defaults.
  Generated clipboard bindings come first so a local binding for the same
  normalized chord wins.
- **Key routing.** APP has an empty key-table stack. WEZ pushes `wezterm`
  and the prefix adds `wezterm_commands` for one command or two seconds.
  Unmatched keys fall through to lower tables, global bindings and finally
  the terminal application. Reload clears the stack. The toggle also closes
  copy and search when returning to APP.
- **Tab bar.** The WEZ event `toggle-tab-bar` flips the effective
  `enable_tab_bar` setting for one window and preserves its other overrides.
  Applying overrides clears the key stack on WezTerm 20240203, so the
  handler restores WEZ if needed. A regular reload still returns to APP.
- **Mode and layout.** `initialize_window` reads the effective config on
  first use and reload. `update_status` polls the mode every 200 ms. Both
  title formatters run synchronously and read the last known mode. Use
  [profile formatters](setup/PROFILE.md#customize-titles-and-status) for private changes.
- **Tab names.** `tab_name` serves both the bar and the fuzzy selector.
  Cache only the full bar name and its width. Index, padding and clipping
  depend on the current frame. A manual name skips the pane title and
  directory lookups. The selector reads live names and keeps
  tab IDs so reordering or closing tabs cannot redirect a choice.
- **Shortcuts.** `key` associates shared bindings with help groups.
  `add_direct_help` pairs each group with its description. Within a group,
  the description must follow the order of the keys. `build_reference`
  creates the selector and measures CMD hints once after private edits.
  Check the shared and macOS rows and update the [offline keymap](../cheatsheets/wezterm-keymap.html).
- **Rename prompt.** The callback is registered once before private callbacks.
  It finds the tab through the original pane when the user submits. A closed
  pane or canceled prompt leaves other tabs alone.

## Run the checks

- [ ] From the repository root, run `wezterm --config-file ./.wezterm.lua ls-fonts`.
  Check for **JetBrains Mono** under the primary font with the shared defaults.
  Platform fallback fonts can differ.
- [ ] Run the suite below with your Python 3 launcher. Expect a nonzero
  test count followed by `OK`, with **no skipped tests**. If you see
  `Ran 0 tests`, check that the current folder contains `tests/test_config.py`.

| Platform | Command |
| --- | --- |
| Linux or macOS | `python3 -m unittest discover -s tests -v` |
| Windows PowerShell or Command Prompt | `py -3 -m unittest discover -s tests -v` or `python -m unittest discover -s tests -v` |

The suite fails if it cannot find WezTerm. Put `wezterm` on PATH or set
`WEZTERM_BIN` to its full executable path and rerun. The [CI workflow](../.github/workflows/wezterm.yml)
tests the minimum supported release on pull requests and pushes to `main`.
Changes limited to Markdown and offline sheets skip that job.

The suite uses WezTerm's Lua API to check for shortcut collisions and
test profile errors, clipboard switches, tab and window titles, layout,
palette callbacks and high contrast. It simulates OS branches and GUI events.
The [status tests](../tests/status.lua) share a `fixture()` for simulated
windows and panes. Use `view.set_tabs(count)` to deliver the title snapshot,
`view.poll()` for an ordinary update and `view.reload()` after an override.
Count calls to check which work the config skips. For callback changes,
[run the benchmark](development/PERFORMANCE.md) and compare time and memory.

## Verify on each machine

Choose the checks relevant to your change. Use the actual keyboard and
shell on each target platform.

- [ ] **Window isolation.** Open two windows. Toggle WEZ in one. The
  other window should still show APP. Press **Alt+Enter** twice to enter
  and leave fullscreen in the focused window.
- [ ] **Tab bar.** In WEZ, press **Ctrl+Shift+B**. Only this window loses
  its bottom bar and badge. Look for **[WEZ]** in the window title. Press
  **Ctrl+Shift+Space** and leave the keyboard alone. The title should show
  **[CMD]** and return to **[WEZ]** after two seconds. Press **Ctrl+Shift+B**
  again and check for **WEZ** on the bar.
  [Try restoring the bar after a reload](input/TABS.md#hide-or-show-the-bottom-tab-bar).
- [ ] **Layout.** In a [named workspace](input/TABS.md#group-windows-by-project),
  start the prefix. Check that **CMD**, hints and tab 0 appear. Wait two
  seconds. Check for WEZ, the workspace and tab 1. Narrow the window and
  confirm the badge remains visible as secondary text disappears.
- [ ] **Search.** Open shells in two different folders. If the bar shows
  folder names, find the second with **Shift+Tab**. In the palette choose
  **Show WEZ shortcuts**, filter for `split` and close with Escape.
- [ ] **Font controls.** In WEZ, press **Ctrl+Shift+=**, then **Ctrl+Shift+0**.
  Text grows and then returns to the configured size.
- [ ] **Overlays.** Try [search and copy mode](input/TERMINAL.md#find-earlier-output)
  separately. From each, **Ctrl+Shift+F12** should close the overlay and
  return to APP. Re-enter WEZ before the next check.
- [ ] **Clipboard.** [Copy and paste](input/TERMINAL.md#clipboard) harmless
  text in both modes. Disable an APP extension in a test profile. WEZ
  should retain it. Plain **Ctrl+C** and **Ctrl+V** still reach the application.
- [ ] **Nested applications.** [Try F12 and Escape](INPUT.md#using-zellij-and-neovim)
  with Zellij and Neovim. The editor receives its keys. The inner and
  outer histories [scroll independently](input/TERMINAL.md#find-earlier-output).
- [ ] **Rename across reload.** In WEZ, choose **Rename tab** from the
  palette. Type a title, press **Ctrl+Shift+R**, then submit. The original
  tab should display that title. Re-enter WEZ and [check cancellation and reset](input/TABS.md#check-a-tab-rename).
- [ ] **Reload.** Confirm the badge returns to APP. Re-enter WEZ and
  press **Ctrl+Shift+T**. Profiles defined beside the tested configuration
  should still appear. [Check the active file and OS shortcuts](setup/TROUBLESHOOTING.md)
  if the result differs.
