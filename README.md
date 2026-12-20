# WezTerm configuration

A portable WezTerm setup for Linux, Windows, and macOS. The bottom tab bar
shows **APP** while you work in your shell, Zellij, or Neovim. Press
**Ctrl+Shift+F12** to switch to **WEZ** for terminal controls.

[Windows](docs/SETUP.md#windows-powershell) · [Linux](docs/SETUP.md#linux) · [macOS](docs/SETUP.md#macos) · [Developer quick start](#developer-quick-start)

## Reload configuration

1. Check the badge on the bottom tab bar. If it says **APP**, press
   **Ctrl+Shift+F12** to enter **WEZ**.
2. Press **Ctrl+Shift+R** (**Cmd+R** on macOS). The badge returns to **APP**.
   Your tabs and running programs stay open.

WezTerm watches the installed files for edits. After a Git update, copy the
shared file to the active location first. See [routine updates](docs/SETUP.md#routine-updates)
or [troubleshooting](docs/SETUP.md#troubleshooting).

## Offline cheatsheets

| Sheet | Use it for |
| --- | --- |
| [Keymap](cheatsheets/wezterm-keymap.html) | Look up shortcuts, including closing panes, tabs, and windows. |
| [Workflows](cheatsheets/wezterm-workflows.html) | Follow task recipes for layouts, projects, copying output, and finishing work. |
| [Architecture](cheatsheets/wezterm-architecture.html) | Understand panes, tabs, windows, workspaces, domains, profiles, and process lifetime. |

Open the [overview](cheatsheets/wezterm-cheatsheet.html) in a browser.
Each sheet works offline and has a light print layout. Keep the sheets
together to follow links between them.

## Input modes: WezTerm → Zellij → Neovim

New windows start in **APP**. Alt+Enter toggles fullscreen. Plain Escape
and F12 reach the application. The [companion Zellij config](https://github.com/abhi-k9/zellij-config)
uses F12 to lock or unlock its own shortcuts.

Use **Ctrl+Shift+C/V** (**Cmd+C/V** on macOS) to copy a WezTerm selection
or paste into the focused pane. Hold Shift while dragging if an application
captures the mouse. Plain Ctrl+C and Ctrl+V go to the application.
[Configure APP clipboard shortcuts](docs/INPUT.md#configure-app-extensions)

Press **Ctrl+Shift+F12** until the tab bar shows **WEZ** to use these shortcuts.
For a prefix command, press **Ctrl+Shift+Space**, release it, then press the
letter within two seconds. Toggle back to APP when you finish.

| In this WezTerm window | Shortcut | What happens |
| --- | --- | --- |
| Open a tab with a profile | `Ctrl+Shift+T` (macOS `Cmd+T`) | Type part of a profile name. Enter launches the selection and Escape cancels. |
| Open a tab with the default shell | Prefix, then `c` | Opens a tab immediately in the active pane’s domain, such as the local machine. |
| Find or repeat a command | `Ctrl+Shift+P` (macOS `Cmd+Shift+P`) | An empty search shows commands used through the palette first. Type to search all commands. |
| Close the active tab | `Ctrl+Shift+W` (macOS `Cmd+W`) | Prompts before closing its live panes, even at an idle shell. Press `Y` to close or Escape to cancel. |

To add a choice to the picker, see [Add a launch profile](docs/SETUP.md#add-a-launch-profile).
For command ordering and history troubleshooting, see [Command palette and history](docs/INPUT.md#command-palette-and-history).

## Setup

The [setup guide](docs/SETUP.md) walks through backup, installation and
updates. The shared file uses the platform shell, bundled JetBrains Mono
and Catppuccin Macchiato. Zellij and Neovim are optional.

### Keep machine-specific profiles local

The repository's [wezterm.local.lua](wezterm.local.lua) is a tracked, public
example. Edit a [private copy](docs/SETUP.md#optional-private-profile) beside
the installed `.wezterm.lua`. For example, to increase the font size and
turn off transparency on one machine, use the following function.

```lua
return function(config, wezterm)
  config.font_size = 16
  config.window_background_opacity = 1.0
end
```

The optional third and fourth arguments control [APP shortcuts](docs/INPUT.md#configure-app-extensions)
and [toggle and prefix bindings](docs/INPUT.md#remap-the-toggle-or-prefix).
[Reload](#reload-configuration) after creating the file.

## Daily use

- For word movement and deletion at a prompt, use the [shell's line editor](docs/INPUT.md#editing-a-command-line).
- For history, choose [WezTerm or Zellij scrolling](cheatsheets/wezterm-keymap.html#scrolling) according to which pane produced the output.
- Before closing a tab or window, check [which processes it owns](cheatsheets/wezterm-architecture.html#lifetime) and [how to detach or close them](cheatsheets/wezterm-workflows.html#workflow-close).

## Developer quick start

Install Git, WezTerm `20240203-110809-5046fc22` or newer, and Python 3 for the
tests. The tests use the Python standard library. From a terminal, clone the
repository and inspect the bindings WezTerm builds from this checkout.

```sh
git clone https://github.com/abhi-k9/wezterm-config.git
cd wezterm-config
wezterm --config-file ./.wezterm.lua show-keys --lua
```

Look for `wezterm_commands` in the output. If it is missing, check the
diagnostics. WezTerm can fall back to its defaults after a configuration error.
The explicit path loads the public local example beside the checkout's Lua file.

| To change | Start here |
| --- | --- |
| A shared default or shortcut | [.wezterm.lua](.wezterm.lua) defines appearance and launch defaults first. Find `wez_keys` for direct WEZ shortcuts or `commands` for keys pressed after the prefix. |
| A machine-specific setting | [wezterm.local.lua](wezterm.local.lua) shows the override function. Edit the copy beside your installed config for personal settings. |
| Expected behavior | [tests/test_config.py](tests/test_config.py) runs [tests/probe.lua](tests/probe.lua) in WezTerm. Use `probe(local=...)` for a temporary profile or `scenario='rename'` to exercise the palette callback. |
| Shortcut documentation | Update the [input guide](docs/INPUT.md) and the relevant [offline cheatsheets](cheatsheets/README.md) when a binding changes. |

For a first edit, change `config.font_size` in the checkout and open a separate
WezTerm process to see the result. Close that window and restore the value
after the experiment. The suite checks the shared default font size.

```sh
wezterm --config-file ./.wezterm.lua start --always-new-process
```

### Checks

From the repository root, inspect font resolution and run the behavior tests.

```sh
wezterm --config-file ./.wezterm.lua ls-fonts
python3 -m unittest discover -s tests -v
```

On Windows, use `py -3` or `python` for your Python 3 installation.
If the WezTerm checks report `skipped`, put `wezterm` on PATH or set `WEZTERM_BIN` to
the full path of its executable and rerun. The [GitHub Actions workflow](.github/workflows/wezterm.yml)
runs the suite on the minimum supported release for pull requests and pushes to `main`.

Each successful probe checks that WezTerm actually resolved the shared key
tables. The suite checks shortcut collisions after normalization, local
overrides, clipboard switches, repeated palette openings, rename behavior,
and badge cache eviction. It simulates OS branches and GUI events. Use the
[manual checks](docs/INPUT.md#verify-on-each-machine) for native shortcuts and
shells. See [configuration loading and input routing](docs/INPUT.md#how-configuration-and-input-routing-work).
