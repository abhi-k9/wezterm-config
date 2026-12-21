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

Inspect the key tables before opening a new window. These commands work
in Bash, Zsh, Fish, PowerShell and Command Prompt.

```sh
wezterm --config-file ./.wezterm.lua show-keys --lua
wezterm --config-file ./.wezterm.lua start --always-new-process
```

Look for `wezterm` and `wezterm_commands` under `key_tables`. WezTerm can
fall back to defaults and still exit successfully. Read any diagnostics.
The explicit path loads the checkout's public example alongside the shared
file. Your [installed settings](setup/PROFILE.md) stay separate.

For a first experiment, change `config.font_size` in the checkout. Watch
the test window reload. Close it and restore your original value before
running the tests, which check the shared default.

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
- **Badge.** The 200 ms status callback caches formatted text for up to
  64 windows. Reloads and per-window overrides refresh the affected entry.
  Keep calling `set_left_status` even for unchanged text so the minimum
  supported release schedules the next poll.
- **Rename prompt.** The callback is registered once before private callbacks.
  It finds the tab through the original pane when the user submits. A closed
  pane or canceled prompt leaves other tabs alone.

## Run the checks

From the repository root, run `wezterm --config-file ./.wezterm.lua ls-fonts`
to inspect fonts. Run the standard-library test suite with your Python 3 launcher.

| Platform | Command |
| --- | --- |
| Linux or macOS | `python3 -m unittest discover -s tests -v` |
| Windows PowerShell or Command Prompt | `py -3 -m unittest discover -s tests -v` or `python -m unittest discover -s tests -v` |

If the WezTerm tests report `skipped`, put `wezterm` on PATH or set
`WEZTERM_BIN` to its full executable path and rerun. The [CI workflow](../.github/workflows/wezterm.yml)
tests the minimum supported release on pull requests and pushes to `main`.

The suite uses WezTerm's Lua API to check for shortcut collisions and
test profile errors, clipboard switches, palette callbacks and badge cache
eviction. It simulates OS branches and GUI events.

## Verify on each machine

Choose the checks relevant to your change. Use the actual keyboard and
shell on each target platform.

- Open two windows. Toggle WEZ in one. Check **Alt+Enter**, the launcher,
  fonts, search and copy mode. Switching back to APP should dismiss copy
  or search. The other window should still show APP.
- [Copy and paste](input/TERMINAL.md#clipboard) harmless text in both modes.
  Try disabling an APP extension in a test profile. WEZ should retain it.
  Check plain **Ctrl+C** and **Ctrl+V** in the receiving program.
- With Zellij and Neovim, try **F12** and **Escape**. Verify the editor
  receives its keys and the inner and outer histories scroll independently.
- Open **Rename tab** from the palette, type a title, trigger a config
  reload and submit. Check the original tab. Repeat with **Ctrl+C** to
  cancel, then with an empty title to reset it.
- After a reload, check for APP and confirm any local launch entries
  still appear in the WEZ picker. [Check the active file and OS shortcuts](setup/TROUBLESHOOTING.md)
  if the result differs.
