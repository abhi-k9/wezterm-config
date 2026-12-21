# WezTerm shortcut reference

[Home](../README.md) · [Tabs and workspaces](input/TABS.md) · [Terminal editing and history](input/TERMINAL.md) · [Customize shortcuts](input/CUSTOMIZE.md) · [Printable sheets](../cheatsheets/README.md)

Check the badge in the bottom tab bar. **Ctrl+Shift+F12** toggles APP and
WEZ for every tab and pane in the current window. Other windows keep
their own mode. New windows and [reloaded configurations](../README.md#reload-configuration)
start in APP.

Jump to [APP keys](#keys-available-in-app), [WEZ shortcuts](#wez-shortcuts),
[prefix commands](#prefix-commands) or [Zellij and Neovim](#using-zellij-and-neovim).

## Keys available in APP

| Shortcut | What happens |
| --- | --- |
| `Alt+Enter` | Toggle fullscreen in either mode. |
| `Ctrl+Shift+F12` | Switch between APP and WEZ. Hold **Fn** too if F12 sends a media key. |
| `Ctrl+Shift+C` or macOS `Cmd+C` | Copy a WezTerm selection to the host clipboard. |
| `Ctrl+Shift+V` or macOS `Cmd+V` | Paste into the focused terminal pane. |

You can [turn off either clipboard shortcut in APP](input/CUSTOMIZE.md#configure-app-extensions).
Both remain available in WEZ. Other keys, including plain `Ctrl+C`, `Ctrl+V`,
`F12` and `Escape`, go to the application during normal typing.

## WEZ shortcuts

Press **Ctrl+Shift+F12** once if you're in APP. The APP defaults above
also work here. Unassigned keys still reach the application.

| Action | Shortcut | Also on macOS |
| --- | --- | --- |
| [Open a tab with a profile](input/TABS.md#open-a-tab) | `Ctrl+Shift+T` | `Cmd+T` |
| New window | `Ctrl+Shift+N` | `Cmd+N` |
| Next or previous tab | `Ctrl+Tab` or `Ctrl+Shift+Tab` | |
| First through eighth tab | `Ctrl+Shift+1` through `Ctrl+Shift+8` | `Cmd+1` through `Cmd+8` |
| Last tab | `Ctrl+Shift+9` | `Cmd+9` |
| [Close the active tab](input/TABS.md#closing-and-persistence) | `Ctrl+Shift+W` | `Cmd+W` |
| [Search the pane](input/TERMINAL.md#find-earlier-output) | `Ctrl+Shift+F` | `Cmd+F` |
| Scroll up or down a page | `Shift+PageUp` or `Shift+PageDown` | `Shift+Fn+↑` or `Shift+Fn+↓` |
| Increase, decrease or reset font size | Hold `Ctrl+Shift` and press `=`, `-` or `0` | Hold `Cmd` and press `=`, `-` or `0` |
| [Command palette](input/TABS.md#command-palette-and-history) | `Ctrl+Shift+P` | `Cmd+Shift+P` |
| Reload configuration | `Ctrl+Shift+R` | `Cmd+R` |
| [Debug overlay](setup/TROUBLESHOOTING.md#find-the-active-file) | `Ctrl+Shift+L` | |

Direct number and font shortcuts use the physical number row and adjacent
minus and equals keys. macOS also accepts `Cmd+Shift+=` to increase the font.

## Prefix commands

In **WEZ**, press **Ctrl+Shift+Space**, release it, then press one key
within **two seconds**. The badge reads **WEZ · CMD** while waiting.
For example, press the prefix, then `c` to open a tab without a picker.

| Next key | Action |
| --- | --- |
| `c` | Open a tab with the default program in the active pane's domain. |
| `b` or `n` | Previous or next tab. |
| `0` through `9` | Select the tab with that displayed number. |
| `\|` or `-` | Split right or below. On a US keyboard use Shift with backslash for the pipe. |
| `h`, `j`, `k`, `l` | Focus left, down, up or right. |
| Arrow keys | Resize the focused pane by five cells. |
| `f` or `z` | Pick a pane or toggle pane zoom. |
| `x` | Close the focused pane with confirmation. |
| `p` or `w` | Open the combined launcher or the workspace picker. Press `/` to filter. |
| `s` or `[` | Search or [enter copy mode](input/TERMINAL.md#keyboard-selection). |
| `?` or `r` | Open the command palette or reload. |
| `Escape` | Cancel the prefix and send one Escape to the application. |

**Tab numbers start at 0.** Both the prefix followed by `0` and the
shortcut `Ctrl+Shift+1` select the first tab. The prefix followed by `9`
selects the tenth tab, while `Ctrl+Shift+9` selects the last.

A command or timeout ends the prefix. An unknown key follows normal WEZ
routing. Plain F12 still passes through. WezTerm's pickers, copy mode and
search handle their own keys while open. Returning to APP closes copy or search.

## Using Zellij and Neovim

In these guides, **outer** tabs and panes belong to WezTerm. A Zellij
session inside a WezTerm pane has its own **inner** tabs and panes. The examples use the
[companion Zellij config](https://github.com/abhi-k9/zellij-config) with the
default keymap. Other presets can use different keys.

1. Leave WezTerm in APP. Start Zellij and open Neovim in an inner pane.
2. If Zellij shows **Normal**, press **F12** to lock it so editor shortcuts
   reach Neovim. A single **Escape** leaves Insert mode.
3. Press **F12** again for Zellij controls. In Normal, press **Ctrl+P**,
   release, then **r** to split right or **d** to split below.
4. For a WezTerm action, toggle **Ctrl+Shift+F12**. The Zellij lock stays
   as you left it. Toggle back to APP when done.

If a key goes to the wrong program, [check the mode, OS shortcuts and
local bindings](setup/TROUBLESHOOTING.md#a-shell-window-effect-or-shortcut-is-unavailable).
