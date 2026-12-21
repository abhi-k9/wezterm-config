# Input routing: WezTerm → Zellij → Neovim

The shared config starts each WezTerm window in **APP** mode. WezTerm reserves
fullscreen and the mode toggle, plus enabled APP extensions (host copy/paste
by default), then lets the terminal application handle other keys.
Use **WEZ** mode temporarily for outer-terminal controls. The tab-bar badge
shows `APP`, `WEZ`, or `WEZ · CMD` while a one-shot command is pending.

## Keys available in APP

| Key | Owner and action |
| --- | --- |
| `Alt+Enter` | WezTerm: toggle fullscreen in either mode. |
| `Ctrl+Shift+F12` | WezTerm: toggle APP ↔ WEZ for this GUI window. |
| `Ctrl+Shift+C` | Copy the WezTerm selection to the host clipboard. APP extension, enabled by default; always available in WEZ. |
| `Ctrl+Shift+V` | Paste the host clipboard into the focused terminal. APP extension, enabled by default; always available in WEZ. |
| `Cmd+C` / `Cmd+V` (macOS) | The same copy/paste actions and APP extension settings. |

Fullscreen and the mode toggle are always reserved. The clipboard extensions
are controlled by the settings below; disabling one in APP forwards that chord
to the application instead. This does not disable mouse or OS menu actions.

Plain `F12` is forwarded for Zellij's lock toggle. It does not change WezTerm's
mode. One Escape reaches the application. On laptops/compact keyboards, check Fn/Fn-lock:
the F12 position may send a media key instead. Hold Fn if needed; the WezTerm
toggle then uses `Ctrl+Shift+Fn+F12`. The window manager or OS can reserve
combinations before WezTerm receives them.

The [companion Zellij configuration](https://github.com/abhi-k9/zellij-config)
binds F12 to Normal ↔ Locked. Upstream Zellij defaults may differ. This repo
does not install or modify Zellij or Neovim.

## Configure APP extensions

The `app_shortcuts` table has three boolean options, all enabled by default.

- Set `enabled = false` for APP with only fullscreen and the mode toggle.
- Keep `enabled = true` and set `copy = false` or `paste = false` to disable
  just that APP extension. Both enabled means copy and paste work directly in APP.
- WEZ always keeps both clipboard shortcuts, regardless of these options.
  Plain Ctrl+C (interrupt) and Ctrl+V (application behavior) are never bound here.

The switches control the shared APP defaults. Explicit global `config.keys`
bindings in the local file take precedence, including chords WezTerm normalizes
to the same key. Disabling an extension does not remove your own global binding
for that chord. Option names and boolean values are validated so a typo does not
silently leave an extension enabled.

For a per-machine preference, accept the optional third argument in the
installed `wezterm.local.lua` function and change its fields:

```lua
return function(config, wezterm, app_shortcuts)
  app_shortcuts.enabled = false
  -- Or keep the master enabled and disable one extension:
  -- app_shortcuts.copy = false
  -- app_shortcuts.paste = false
  -- Keep existing appearance settings and launch-menu entries here.
end
```

Add the argument and settings to an existing function; preserve its private
launch entries. Existing two-argument functions continue to work because Lua
ignores extra arguments. These options are not WezTerm configuration fields:
do not set `config.app_shortcuts`. The shared config builds the optional global
bindings after applying local preferences. A missing local file uses the shared
defaults. Reload after changing the settings; the badge returns to APP.

## Remap the toggle or prefix

In the installed `wezterm.local.lua`, add the fourth argument to your existing
function. The example below changes the toggle to `Ctrl+Shift+F11` and the WEZ
prefix to `Ctrl+Alt+Space`. Use either change independently.

```lua
return function(config, wezterm, app_shortcuts, bindings)
  bindings.toggle.key = 'F11'
  bindings.prefix.mods = 'CTRL|ALT'
end
```

The two names refer to the live key bindings. Edit their `key` or `mods` fields
in place so the actions stay attached. The prefix uses a literal space (`' '`).
Existing functions that accept two or three arguments continue to work.
After a reload, check the badge using your new toggle.

## How configuration and input routing work

```mermaid
flowchart TD
  Shared["Load .wezterm.lua defaults and key tables"] --> Local["Apply wezterm.local.lua if present"]
  Local --> Final["Fill an empty launch menu and apply clipboard options"]
  Final --> APP["Start each window in APP"]
  APP -->|Ctrl+Shift+F12| WEZ["WEZ shortcuts"]
  WEZ -->|Ctrl+Shift+F12| APP
  WEZ -->|Ctrl+Shift+Space| CMD["WEZ · CMD"]
  CMD -->|One command or two seconds| WEZ
  APP -->|Key press| Global["Global shortcuts"]
  WEZ -->|Unmatched key| Global
  Global -->|Unmatched key| Shell["Shell or Zellij"]
  Shell -->|Forwarded input| Editor["Application such as Neovim"]
```

The diagram shows the default chords. Reloading starts the loading sequence
again. The mode toggle applies to one window at a time.

## What the modes do

| State | Keyboard routing |
| --- | --- |
| APP | Fullscreen, the toggle, and enabled clipboard extensions belong to WezTerm. Other input follows the normal terminal path to Zellij/the shell. |
| WEZ | The explicit WezTerm control table always includes copy/paste and adds search, fonts, tabs, scrolling, debug, and the command prefix. Unmatched keys still go onward. |
| WEZ · CMD | After `Ctrl+Shift+Space` in WEZ, the next command key selects an outer-terminal action. One command or a two-second timeout returns to WEZ. |

In WEZ, `Ctrl+Shift+Space`, release, then `p` opens the launcher; `c` opens an
outer tab; `x` closes an outer pane. All prefix commands are in the
[keymap](../cheatsheets/wezterm-keymap.html). The prefix has no WezTerm binding
in APP. Escape cancels a pending prefix and sends one Escape to the application.
An unknown command cancels the prefix and follows normal WEZ routing. F12 stays
available to Zellij, including when a prefix is pending.

The mode belongs to the **WezTerm GUI window**, covering its outer tabs/panes.
Other windows have independent modes. New windows start APP; reloading the
configuration clears key-table activations and returns windows to APP. The
choice is not saved across restart and is not inferred from process names,
SSH/WSL connections, or Zellij's lock state.

Badge colors are cached per window and refreshed on config reload or a
`set_config_overrides` change. Unchanged polls reuse prepared text, while the
status setter keeps WezTerm 20240203's polling timer alive. WezTerm avoids redraws
for unchanged text; the cache is bounded independently of mode state.

In WEZ, WezTerm's copy/search/picker UIs temporarily handle their UI keys.
The mode toggle closes its copy/search UI when returning to APP. APP is a
keyboard-routing policy: it does not disable mouse bindings, the scrollbar,
native window controls, or OS/application-menu actions. Terminal encoding still
applies; forwarding does not guarantee every modified key is distinguishable
under every terminal protocol.

## Choose a picker

| In WEZ | Shortcut | What you can select |
| --- | --- | --- |
| Profile picker | `Ctrl+Shift+T` or macOS `Cmd+T` | A program to start in a new tab. Type to filter immediately. |
| Launcher | `Ctrl+Shift+Space`, then `p` | A launch profile, existing tab, or workspace. Press `/` to filter. |
| Command palette | `Ctrl+Shift+P` or macOS `Cmd+Shift+P` | An action such as **Rename tab**, **Split pane above**, or **Open launch profile**. |

## Open a tab

In WEZ, press `Ctrl+Shift+T` (`Cmd+T` on macOS) to open the same picker as
**Open launch profile** in the palette. Type part of the profile name, use
the arrow keys to highlight a match, then press Enter. Escape cancels.

The picker lists entries from `config.launch_menu`. On Windows the shared
config supplies **Command Prompt** and **Windows PowerShell**. On any platform,
if the menu is empty after loading your local file, the picker offers
**Default shell**. [Add a launch profile](setup/PROFILE.md#add-a-launch-profile)

For a tab with the default program in the current pane’s domain, press
`Ctrl+Shift+Space`, release it, then press `c`. This opens the tab immediately.

## Command palette and history

In WEZ, open the palette with `Ctrl+Shift+P` (`Cmd+Shift+P` on macOS). Leave
the search empty to repeat a command. WezTerm ranks previous palette selections
by a combination of recency and frequency and remembers them across restarts.
Using a direct shortcut leaves that ranking unchanged. Once you type a query,
results are ranked by how well they match. [WezTerm command palette](https://wezterm.org/config/lua/keyassignment/ActivateCommandPalette.html)

For example, search for **Rename tab** and press Enter. Type a title and press
Enter again to apply it to the tab containing the original pane. If that
pane closes first, the prompt has no target. An empty title restores the
automatic name.
**Ctrl+C cancels even after typing.** Escape cancels when the input is empty.
Reopen the palette with an empty search to find **Rename tab** among your
previously used commands.

**Switch tab by name** and **Switch workspace by name** open searchable pickers.
**Split pane to the left** and **Split pane above** create a pane in the active
pane’s domain.

### Restore palette history

If the palette forgets selections, check the debug overlay (`Ctrl+Shift+L`
in WEZ) for `Error while saving recents`. WezTerm stores `recent-commands.json`
in its data folder. If the folder is missing, create it once, then run a
command from the palette and reopen it with an empty search.

| Platform | Create the palette history folder |
| --- | --- |
| Windows (PowerShell) | `[IO.Directory]::CreateDirectory((Join-Path $env:APPDATA 'wezterm'))` |
| Linux | `mkdir -p "${XDG_DATA_HOME:-$HOME/.local/share}/wezterm"` |
| macOS | `mkdir -p "$HOME/Library/Application Support/wezterm"` |

Run **Rename tab** from the palette, reopen it with an empty search, and
check for the entry after restarting WezTerm. If saving still fails, check
write access to the folder and any existing `recent-commands.json`. Creating
the folder lets WezTerm save future selections. Recovering deleted history
requires a backup of that file.

## Daily editing

1. Leave the outer window in APP and start Zellij with your normal launcher.
2. Open Neovim in a Zellij pane. Press F12 until Zellij indicates Locked when
   you want its ordinary shortcuts to reach Neovim.
3. Use Escape normally to leave Neovim insert mode. Alt+Enter remains available
   for fullscreen and does not change Zellij's lock state.
4. Unlock Zellij with F12 when you need its pane/tab/session controls.
5. For an outer-terminal task, toggle WEZ, use its control/prefix, then toggle
   back to APP. This does not lock or unlock Zellij.

Keep the outer tab bar visible so the mode badge remains visible. `WEZ` means
outer shortcuts are active even if the selected inner application is Neovim.

## Editing a command line

In APP, the shell edits the command at the prompt. In WezTerm copy mode,
`w`, `b`, `e`, `0` and `$` navigate rendered output. Press `q` to return to the
prompt. Switching APP and WEZ is independent of the shell's editing mode.

| Prompt | Enable Vi editing in the current shell |
| --- | --- |
| Bash | `set -o vi` |
| Zsh | `bindkey -v` |
| Fish | `fish_vi_key_bindings` |
| PowerShell with PSReadLine | `Set-PSReadLineOption -EditMode Vi` |

For example, in Bash or Zsh with Vi editing enabled, type `echo red green blue`
without pressing Enter. Press Escape, then `0ww` to reach **green** and `dw` to
remove it. Use `u` to undo, `d0` to delete back to the beginning, `D` to
delete to the end, or `i` to resume typing. Word boundaries vary by shell.

In plain **Command Prompt**, Ctrl+Left/Right move by word, Ctrl+Home/End
delete toward the start/end and Escape clears the line. The Windows
**Command Prompt** launch profile uses `cmd.exe /d`, which skips registry
AutoRun hooks. If you use Clink for Vi editing, put `set editing-mode vi`
in its `.inputrc` and run `clink inject` in that prompt with Clink on PATH.
[Clink setup](https://chrisant996.github.io/clink/clink.html#init-file)

## Scrolling: choose the history that contains the output

For a shell/build pane **inside Zellij**, use its per-pane history:

1. In APP, ensure Zellij is Normal (F12 unlocks it when Locked).
2. Press `Ctrl+s` for Zellij Scroll mode.
3. Use `Ctrl+b` / `Ctrl+f` or PageUp / PageDown for pages; `u` / `d` for half-pages.
4. `Ctrl+c` scrolls to the bottom and returns Zellij to Normal. F12 can then
   return it to Locked for Neovim. Escape/Enter also leave Scroll mode.

These keys assume Zellij's default keymap with the companion F12 binding.
In Locked mode, `Ctrl+s` reaches the inner application.
Neovim has its own buffer navigation; a full-screen editor is not a terminal log.

For a shell **directly in WezTerm**, toggle WEZ and use Shift+PageUp/PageDown.
On compact Mac keyboards those are Shift+Fn+Up/Down. WEZ prefix `[` opens
WezTerm copy mode, where `g` / `Shift+g` jump to the oldest/newest retained output
and `q` exits. The right-edge scrollbar represents the active **outer** WezTerm
pane; it cannot select or expose each inner Zellij pane's independent history.
Zellij/full-screen apps may use the alternate screen, so normal outer scrollback
may not contain the output you want. Each layer retains its own history.

## Clipboard

With the default APP extensions, paste from the **host** clipboard with
`Ctrl+Shift+V` without a mode switch; `Cmd+V` also works on macOS. The text goes
into the focused Zellij pane. Enter Neovim Insert mode first when pasting into
an editor buffer. If APP paste is disabled, enter WEZ for the same shortcut.
Plain `Ctrl+V` remains an application key, so it can retain Neovim block selection
or shell behavior. It is not the terminal clipboard shortcut. Under traditional
terminal encoding, forwarding Ctrl+Shift+V can produce the same control character
as Ctrl+V (`^V`); the global paste action avoids that ambiguity.

Use the configured Neovim clipboard provider and Zellij copy operation for inner
selections; OSC52 can carry clipboard writes to the host terminal through an
appropriate setup. This repo does not configure Neovim's clipboard provider.

To copy rendered text, make a **WezTerm selection** and press `Ctrl+Shift+C`
(Cmd+C on macOS). This works directly in APP by default; if APP copy is disabled,
enter WEZ for that shortcut. Hold Shift while dragging when Zellij/Neovim captures
the mouse, so WezTerm makes the selection. The keyboard shortcut copies an
existing selection; it does not choose text or yank Neovim's visual selection.
Plain Ctrl+C still reaches the application for interrupting a command.

A WezTerm selection covers the rendered outer terminal, not a semantic selection
of an inner editor buffer. Test with non-sensitive text locally and through any
SSH/WSL path you use.

## Closing and persistence

| Intended scope | Action |
| --- | --- |
| Neovim editor/window | Use Neovim's save/quit commands, such as `:wq` or `:q`; a parent shell can remain. |
| Inner Zellij pane | In Zellij Normal, `Ctrl+p`, then `x`. |
| Inner Zellij tab | In Zellij Normal, `Ctrl+t`, then `x`; this affects all its inner panes. |
| Detach Zellij client | In Zellij Normal, `Ctrl+o`, then `d`; reattach later with the appropriate session name. |
| Outer WezTerm pane | Toggle WEZ, then `Ctrl+Shift+Space`, release, `x`. |
| Outer WezTerm tab | In WEZ, `Ctrl+Shift+W` or Cmd+W on macOS; this affects all its outer panes. |
| Native window | Use the OS close button (Alt+F4 on Windows); all its outer tabs are affected. |

Closing an outer pane/window disconnects the Zellij client hosted there. Whether
its session survives depends on Zellij's server and `on_force_close` policy;
the companion shared config chooses `detach`. Detach explicitly when preserving
the session is your intent. This is separate from a WezTerm mux server or remote
domain. Save application data before closing any scope.

Closing a live outer pane, tab, or window prompts even at an idle shell.
Press `N` or Escape to keep it open, or `Y` to close it. In APP,
`Ctrl+Shift+W` goes to the receiving application, which controls its own prompts.

The optional scrollback shortcut in `wezterm.local.lua` requires typing
`clear`. WezTerm's built-in **Clear scrollback** palette command still runs
immediately. The palette API only supports adding entries.

## Custom shortcuts

Put extra WEZ shortcuts in `config.key_tables.wezterm`. Global `config.keys`
entries also capture input in APP. A native `config.leader` intercepts its
key before the mode tables, so the shared file rejects it and requires
`disable_default_key_bindings = true`. Remove conflicting overrides from your
installed local file if an upgrade reports either error.

Direct shifted number/font shortcuts use physical number-row and +/- key
positions, so Shift does not turn the matching key into punctuation. The
command prefix uses a mapped space character; its command letters follow the
keyboard layout.

## Verify on each machine

- New window: APP badge; one Escape reaches Neovim and plain F12 changes only
  Zellij's mode. Check ordinary editing keys and Ctrl/Alt combinations you use.
- With default extensions: copy a WezTerm selection with Ctrl+Shift+C and paste
  with Ctrl+Shift+V in APP and WEZ (Cmd+C/V also work on macOS). Ctrl+C/Ctrl+V
  keep their application behavior.
- Disable an APP extension and reload: that chord goes to the application in
  APP; its host-clipboard action still works in WEZ. Disabling the master leaves
  only fullscreen and the toggle reserved in APP.
- Both modes: Alt+Enter toggles fullscreen. Ctrl+Shift+F12 changes only the current
  WezTerm window, without changing Zellij's lock state.
- WEZ: prefix `p` opens the launcher; fonts/clipboard work; returning APP releases
  WezTerm copy/search input capture. Another new window still starts APP.
- In WEZ, open **Rename tab**, enter a title, reload with `Ctrl+Shift+R`,
  then press Enter. Confirm the title is applied. Reopen the prompt and try
  `Ctrl+C` after typing to keep the title, then submit an empty title to reset it.
- Scrolling: Zellij's Scroll mode reads the intended inner pane; the outer
  scrollbar is not used as an inner-pane history selector.
- Reload: badge returns APP; private launch entries are still available in the
  WEZ launcher. Native OS shortcuts may require changing a conflicting system
  shortcut or the local toggle chord. Check Fn/Fn-lock if F12 is not arriving.

The automated config tests exercise all OS branches and event actions with the
real WezTerm Lua/schema API. Native keyboard, OS shortcut, and terminal encoding
behavior must also be checked on the relevant platform.
