# Tabs, panes and workspaces

[Shortcuts](../INPUT.md) · [Open a tab](#open-a-tab) · [Command palette](#command-palette-and-history) · [Workspaces](#group-windows-by-project) · [Close or detach](#closing-and-persistence)

Start in **WEZ**. If the bottom badge says APP, press **Ctrl+Shift+F12**.
For a [prefix command](../INPUT.md#prefix-commands), press **Ctrl+Shift+Space**,
release it and press the next key within two seconds.

## Open a tab

| What you need | In WEZ |
| --- | --- |
| Default program in the active pane's domain | Prefix, then `c`. The tab opens immediately. |
| A specific launch profile | `Ctrl+Shift+T` or macOS `Cmd+T`. Start typing a name. |
| An existing tab, workspace or launch profile | Prefix, then `p`. Press `/` to filter. |
| A separate native window | `Ctrl+Shift+N` or macOS `Cmd+N`. The new window starts in APP. |

Use the arrow keys to select a result. **Enter** chooses it and **Escape**
cancels. Windows offers **Command Prompt** and **Windows PowerShell**.
An empty launch menu gets **Default shell** on any platform.
[Add a private profile](../setup/PROFILE.md#add-a-launch-profile) for a
specific command or starting directory.

## Command palette and history

Press **Ctrl+Shift+P** (**Cmd+Shift+P** on macOS). Type part of an
action name or leave the search empty to repeat a previous choice.

| Search for | Result |
| --- | --- |
| **Rename tab** | Type a title and press Enter. Submit an empty title to restore automatic naming. |
| **Switch tab by name** or **Switch workspace by name** | Filter the list by typing immediately. |
| **Split pane to the left** or **Split pane above** | Open a pane in the current domain. The prefix splits place it right or below. |
| **Open launch profile** | Open the same picker as `Ctrl+Shift+T`. |

**Ctrl+C cancels a rename even after typing.** Escape cancels an empty
prompt. The rename follows the pane that opened the prompt, even if focus
moves. If that pane has closed, nothing is renamed.

The [command palette](https://wezterm.org/config/lua/keyassignment/ActivateCommandPalette.html)
ranks earlier choices by frequency and recency. Using a keyboard shortcut
directly leaves that history unchanged. A typed query ranks matches by relevance.

### Restore palette history

If choices disappear after a restart, open the WEZ debug overlay with
**Ctrl+Shift+L** and look for `Error while saving recents`. Check write
access to `recent-commands.json` and its parent folder. If the folder
is missing, create it in a shell on the machine running WezTerm.

| Platform and shell | Create the missing folder |
| --- | --- |
| Windows PowerShell | `[IO.Directory]::CreateDirectory((Join-Path $env:APPDATA 'wezterm'))` |
| Windows Command Prompt | `if not exist "%APPDATA%\wezterm" mkdir "%APPDATA%\wezterm"` |
| Linux Bash, Zsh or Fish | `sh -c 'mkdir -p "${XDG_DATA_HOME:-$HOME/.local/share}/wezterm"'` |
| macOS Bash, Zsh or Fish | `mkdir -p "$HOME/Library/Application Support/wezterm"` |

Run **Rename tab** from the palette and reopen it with an empty search.
Check again after restarting WezTerm. Creating the folder lets WezTerm
save future choices. Restoring deleted history requires a backup.

## Group windows by project

A WezTerm workspace groups windows. A domain determines where a program
runs, for example locally or on a configured remote host.

1. Press the prefix, then `w` and choose **Create new Workspace**.
2. In a local shell in the new workspace, run `wezterm cli rename-workspace project`.
   Replace `project` with your preferred name.
3. Use the workspace picker again to switch back. Your Zellij sessions
   and Neovim buffers have their own lifetimes. Save your work separately.

## Closing and persistence

Save work first. To keep Zellij running, **detach before closing WezTerm**.
The Zellij keys below assume [the companion settings](../INPUT.md#using-zellij-and-neovim)
in Normal mode. Press F12 first if Locked.

| Close or leave | Action | What it affects |
| --- | --- | --- |
| Neovim window | `:wq` to save and quit, or `:q` to quit | A parent shell may remain. |
| Zellij client | `Ctrl+O`, then `d` | Detaches the client. Use `zellij attach NAME` to return to a running session. |
| Zellij pane or tab | `Ctrl+P`, then `x` for a pane. `Ctrl+T`, then `x` for a tab. | Ends programs in that inner pane or all panes in the inner tab. |
| WezTerm pane | In WEZ, prefix then `x` | Closes the outer pane and any client it hosts. |
| WezTerm tab | In WEZ, `Ctrl+Shift+W` or macOS `Cmd+W` | Closes all outer panes in the tab. |
| Native window | OS close button or Windows `Alt+F4` | Closes all tabs in that window. |

The shared config prompts for a live WezTerm pane, tab or window, even
with an idle shell. **N** or **Escape** cancels. **Y** confirms. Closing
the last pane can also close its tab and the last tab can close its window.

WezTerm's prompt doesn't protect inner Zellij close actions. If the outer
terminal disappears, Zellij's server and `on_force_close` policy determine
session survival. The companion defaults to `detach`. Remote domains and
separate WezTerm mux servers can have their own process lifetimes.
