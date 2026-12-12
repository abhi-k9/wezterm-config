# WezTerm configuration

A documented configuration for Linux, Windows, and macOS, with Catppuccin
Macchiato, a visible APP/WEZ input badge, and controls for outer tabs/panes when needed.

To install the config, follow the [setup guide](docs/SETUP.md). To change it
and run it directly from a clone, start with the [developer quick start](#developer-quick-start).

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

Each sheet has inline styling, works offline, adapts to smaller screens, and has
a light print layout. Download the companion files together for local navigation.
The [original cheatsheet URL](cheatsheets/wezterm-cheatsheet.html) is now an overview
linking to these separate references.

## Input modes: WezTerm → Zellij → Neovim

New windows start **APP**, forwarding ordinary application keys. **Alt+Enter**
for fullscreen and **Ctrl+Shift+F12** to toggle APP ↔ WEZ are always available.
By default **Ctrl+Shift+C/V** copy/paste the host clipboard in APP too
(**Cmd+C/V** also work on macOS).
Plain **F12** reaches Zellij for its lock toggle, and one **Escape** reaches the
application. There is no Escape leader.

Select rendered text in WezTerm, then copy directly in APP. If an inner app
captures mouse drags, hold Shift while dragging to make a WezTerm selection.
Paste goes into the focused Zellij pane; enter Insert mode first when pasting
into Neovim. Plain Ctrl+C and Ctrl+V remain application keys.

In `wezterm.local.lua`, the optional `app_shortcuts` argument controls these APP
extensions: `enabled = false` disables both, while `copy = false` or
`paste = false` disables just that APP shortcut. WEZ always keeps both. See
[APP shortcut settings](docs/INPUT.md#configure-app-extensions) for the complete
options block and per-machine overrides in the local file.
Explicit local bindings take precedence over generated clipboard defaults.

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

See [the input-routing guide](docs/INPUT.md) for the complete mode contract,
clipboard, scrolling, closing, customization, and migration from the old leader.
The Zellij F12 behavior assumes the companion configuration binds it; this repo
does not install or change Zellij/Neovim.

## Setup

Follow the [setup guide](docs/SETUP.md) for prerequisites, copy-and-paste commands,
backups, private profiles, updates, and troubleshooting:

- [Windows / PowerShell](docs/SETUP.md#windows-powershell)
- [Linux](docs/SETUP.md#linux)
- [macOS](docs/SETUP.md#macos)

The recommended layout keeps the clone in a subfolder and the active config in
your home directory. Cloning alone does not make WezTerm load the checkout.

| File | Windows | Linux / macOS |
| --- | --- | --- |
| Repository | `%USERPROFILE%\wezterm-config\` | `~/wezterm-config/` |
| Active shared config | `%USERPROFILE%\.wezterm.lua` | `~/.wezterm.lua` |
| Optional private profile | `%USERPROFILE%\wezterm.local.lua` | `~/wezterm.local.lua` |

The private profile lives beside the active config. The repository includes a
commented, generic [wezterm.local.lua](wezterm.local.lua); copy it to your home
directory before adding private settings. An update copies only `.wezterm.lua`,
leaving your home-directory `wezterm.local.lua` untouched. The guide also explains
how to test the checkout before installation.

## Customize shared settings

The comments in [.wezterm.lua](.wezterm.lua) explain each setting, its units,
tradeoffs, and useful alternatives. The main groups are:

- Font family, point size, spacing, and optional ligatures.
- Theme, transparency, inactive-pane dimming, and rendering frame-rate limits.
- Window controls, padding, initial grid size, and font-resize behavior.
- Tab-bar position, style, title width, and zero-based indices.
- Cursor style, blink interval, scrollbar, scrollback, bell, and close behavior.
- Native shells, platform-specific launch choices, input modes, and optional APP clipboard shortcuts.

The shared config leaves `default_prog` unset, allowing WezTerm to choose its
platform default shell. Windows-specific launch choices are created only on
Windows. No optional shell, shell plugin, or external command is required for
normal startup. JetBrains Mono and Nerd Font symbol fallback are bundled with
WezTerm. Transparency and decorations depend on the OS/compositor; use opacity
`1.0` if transparency is unavailable.

## Keep machine-specific profiles local

Copy the versioned [wezterm.local.lua](wezterm.local.lua) to
`wezterm.local.lua` beside the configuration WezTerm actually loads. For example,
if using `~/.wezterm.lua`, the local file belongs at `~/wezterm.local.lua`.
If using a symlink, check the active `wezterm.config_dir` in WezTerm's debug
overlay rather than assuming which directory contains the loaded config.

The local file returns a function that receives the shared defaults. For
keyboard changes, the optional fourth argument gives you named access to the
[mode toggle and command prefix](docs/INPUT.md#remap-the-toggle-or-prefix).

```lua
return function(config, wezterm)
  config.font_size = 16
  config.window_background_opacity = 1.0
  -- Add local launch_menu entries or default_prog here.
end
```

The repository copy is a public, no-op example: all overrides are commented out.
Workstation-only tools belong in your installed copy. The example shows how to
check the platform and the existence of a local initialization script before
adding its launch-menu entry. Put a multi-step setup in that local wrapper;
stop or report failures when later commands depend on earlier steps. The shared
config then remains useful on machines where those tools do not exist.

The checkout's `wezterm.local.lua` is tracked and is **not** protected by
`.gitignore`. Keep its content generic; do not put private settings there.
Other `wezterm.local.*.lua` variants remain ignored, but are not automatically
loaded. Check `git status` before committing, including in any separate dotfiles
repository that contains your home-directory copy.

If you previously kept an ignored private `wezterm.local.lua` in the checkout,
move it outside the checkout **before pulling this version**. Preserve an
existing home-directory profile rather than overwriting it. See the
[migration note](docs/SETUP.md#upgrading-from-the-ignored-local-file-layout).

A missing local file is allowed. Read errors, syntax errors, an incorrect return
type, and runtime errors surface instead of silently loading different settings.
[Reload the configuration](#reload-configuration) after creating the file for the first time.

## Daily use

Use Zellij for its inner terminal panes/tabs/sessions, and Neovim for editing.
In Zellij Normal, Ctrl+S enters its Scroll mode; Ctrl+B/Ctrl+F page, `u`/`d` move by
half-pages, and Ctrl+C returns to live output and Normal. Unlock Zellij with F12
first if it is Locked. These keys refer to the companion/default Zellij map.

The right-edge WezTerm scrollbar covers the active outer pane, not the independent
history of each inner Zellij pane. For a direct outer shell, toggle WEZ and use
Shift+PageUp/PageDown or its copy mode. See [scrolling keys](cheatsheets/wezterm-keymap.html#scrolling)
and [the history workflow](cheatsheets/wezterm-workflows.html#workflow-scroll).

For closing, choose the right layer: Zellij Normal, Ctrl+P then `x` closes an inner
pane; Ctrl+T then `x` closes an inner tab. WEZ prefix `x` closes an outer pane, and
WEZ Ctrl+Shift+W/Cmd+W closes an outer tab. Native window close affects all outer
tabs. An outer close disconnects its Zellij client. See the [closing keymap](cheatsheets/wezterm-keymap.html#closing),
[workflow](cheatsheets/wezterm-workflows.html#workflow-close), and
[architecture](cheatsheets/wezterm-architecture.html#lifetime).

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
If every test reports `skipped`, put `wezterm` on PATH or set `WEZTERM_BIN` to
the full path of its executable and rerun. The [GitHub Actions workflow](.github/workflows/wezterm.yml)
runs the suite on the minimum supported release for pull requests and pushes to `main`.

Each successful probe checks that WezTerm actually resolved the shared key
tables. The suite checks shortcut collisions after normalization, local
overrides, clipboard switches, repeated palette openings, rename behavior,
and badge cache eviction. It simulates OS branches and GUI events. Use the
[manual checks](docs/INPUT.md#verify-on-each-machine) for native shortcuts and
shells. See [configuration loading and input routing](docs/INPUT.md#how-configuration-and-input-routing-work).

The badge polls the input mode every 200 ms, but caches its palette and formatted
text per window. It reads the full effective config on a cache miss or config/
window-override reload. The status setter still runs each poll: WezTerm 20240203
uses it to schedule the next poll and already avoids redraws for unchanged text.
The cache is bounded so closed windows do not accumulate entries indefinitely. Rendering
limits and scrollback remain conservative; opacity `1.0` can reduce compositing
work on machines where transparency is costly.
