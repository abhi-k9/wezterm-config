# Developer quick start

[Home](../README.md) · [How the config loads](#how-the-config-loads) · [Automated checks](#run-the-checks) · [Manual checks](#verify-on-each-machine)

## Try the checkout

Use [Git and WezTerm](SETUP.md#1-check-git-and-wezterm). Python 3 is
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
| Shortcut | `wez_keys` holds direct WEZ keys and `commands` holds the [prefix commands](INPUT.md#prefix-commands). |
| Per-machine preferences | Use the [private profile](setup/PROFILE.md) and [shortcut examples](input/CUSTOMIZE.md). Keep the tracked [template](../wezterm.local.lua) safe to load unchanged. |
| Behavior test | [test_config.py](../tests/test_config.py) runs [probe.lua](../tests/probe.lua) with WezTerm. Try `probe(local=...)` for a temporary profile or `scenario='rename'` for the palette callback. |
| User-facing behavior | Update the [shortcut reference](INPUT.md), its linked task guides and the relevant [offline sheets](../cheatsheets/README.md). |

## How the config loads

```mermaid
flowchart TD
  Shared["Build shared defaults and key tables"] --> Local["Apply adjacent wezterm.local.lua if present"]
  Local --> Final["Fill an empty launch menu and validate shortcut options"]
  Final --> Global["Prepend enabled APP clipboard defaults"]
  Global --> APP["Start in APP"]
  APP -->|Ctrl+Shift+F12| WEZ["WEZ controls"]
  WEZ -->|Ctrl+Shift+F12| APP
  WEZ -->|Ctrl+Shift+Space| CMD["WEZ · CMD"]
  CMD -->|Command or timeout| WEZ
```

- **Profiles.** The loader accepts Lua source, including a UTF-8 BOM.
  Only a missing file is optional. The function edits shared defaults
  in place before WezTerm resolves the final keymap.
- **Key routing.** APP has an empty key-table stack. WEZ pushes `wezterm`
  and the prefix adds `wezterm_commands` for one command or two seconds.
  Unmatched keys fall through to lower tables, global bindings and finally
  the terminal application. Reload clears the stack. The toggle also closes
  copy and search when returning to APP.
- **Tab bar.** The WEZ event `toggle-tab-bar` flips the effective
  `enable_tab_bar` setting for one window and preserves its other overrides.
  Applying overrides clears the key stack on WezTerm 20240203, so the
  handler restores WEZ if needed. A regular reload still returns to APP.
- **Badge.** The 200 ms status callback caches formatted text for up to
  64 windows. Reloads and per-window overrides refresh the affected entry.
  Keep calling `set_left_status` even for unchanged text so the minimum
  supported release schedules the next poll.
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

If the WezTerm tests report `skipped`, put `wezterm` on PATH or set
`WEZTERM_BIN` to its full executable path and rerun. The [CI workflow](../.github/workflows/wezterm.yml)
tests the minimum supported release on pull requests and pushes to `main`.

The suite uses WezTerm's Lua API to check for shortcut collisions and
test profile errors, clipboard switches, tab bar visibility, palette callbacks
and badge cache eviction. It simulates OS branches and GUI events.

## Verify on each machine

Choose the checks relevant to your change. Use the actual keyboard and
shell on each target platform.

- [ ] **Window isolation.** Open two windows. Toggle WEZ in one. The
  other window should still show APP. Press **Alt+Enter** twice to enter
  and leave fullscreen in the focused window.
- [ ] **Tab bar.** In WEZ, press **Ctrl+Shift+B**. Only this window loses
  its bottom bar and badge. Press it again and check for **WEZ**.
  [Try restoring the bar after a reload](input/TABS.md#hide-or-show-the-bottom-tab-bar).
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
