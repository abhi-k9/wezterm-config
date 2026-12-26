# Tabs, panes and workspaces

[Shortcuts](../INPUT.md) · [Open a tab](#open-a-tab) · [Switch tabs](#switch-tabs-by-name) · [Command palette](#command-palette-and-history) · [Workspaces](#group-windows-by-project) · [Close or detach](#closing-and-persistence)

Start in **WEZ**. If the bottom badge says APP, press **Ctrl+Shift+F12**.
For a [prefix command](../INPUT.md#prefix-commands), press **Ctrl+Shift+Space**,
release it and press the next key within two seconds.

## Hide or show the bottom tab bar

- [ ] In **WEZ**, press **Ctrl+Shift+B**. Wait for the tab bar and mode
  badge to disappear. Look for **[WEZ]** in the native window title.
  Your tabs stay open and **Ctrl+Tab** still works.
- [ ] Press **Ctrl+Shift+B** again. The bar returns with the **WEZ** badge.
  Other windows keep their own settings.

You can also choose **Toggle bottom tab bar** in the [command palette](#command-palette-and-history).
If fullscreen or your window manager hides the title, leave fullscreen or
keep the bar visible to see the mode.

The bar stays hidden across mode changes and configuration reloads.
After a reload you’re in **APP**, where the shortcut goes to the application.
Press **Ctrl+Shift+F12** to enter WEZ, then **Ctrl+Shift+B** to show the bar.
New windows show it by default. You can [remap the shortcut](CUSTOMIZE.md#remap-the-tab-bar-shortcut).

## Open a tab

| What you need | In WEZ |
| --- | --- |
| Default program in the active pane's domain | Prefix, then `c`. The tab opens immediately. |
| A specific launch profile | `Ctrl+Shift+T` or macOS `Cmd+T`. Start typing a name. |
| An existing tab, workspace or launch profile | Prefix, then `p`. Press `/` to filter. |
| A separate native window | `Ctrl+Shift+N` or macOS `Cmd+N`. The new window starts in APP. |

Windows offers **Command Prompt** and **Windows PowerShell**.
An empty launch menu gets **Default shell** on any platform.
[Add a private profile](../setup/PROFILE.md#add-a-launch-profile) for a
specific command or starting directory.

To try the profile picker without losing your place, note the current tab.

- [ ] Open the picker with **Ctrl+Shift+T**. Type part of a profile
  name. The list narrows to matching entries.
- [ ] Use the arrows to highlight your choice. Press **Enter**. A new
  tab opens with the selected program. **Escape** instead cancels without
  creating a tab.
- [ ] In WEZ, press **Ctrl+Shift+Tab**. The highlight moves to the
  previous tab in the bar. **Ctrl+Tab** takes you forward again.

## Switch tabs by name

In **WEZ**, press **Shift+Tab** to search open tabs, even with the bottom
bar hidden. Start typing to filter the list. For example, `bld` matches
a tab [named **Build logs**](#check-a-tab-rename). Use the arrows to
highlight a match, then press **Enter** to switch or **Escape** to cancel.

In **APP**, **Shift+Tab** goes to the application as usual.

The bar and **Shift+Tab** share the same automatic names. For instance,
two tabs running Neovim might show `api · nvim` and `web · nvim`. Type
`web` to find the second one. The bar shortens long names to fit. The
picker searches the full label.

- A [manual name](#check-a-tab-rename) takes priority until you clear it.
- When WezTerm knows the working directory, the config adds only its last
  folder name. It keeps the pane title alone when no folder is available.
  A shell or remote application can set its own title or report a directory.
- The combined launcher (prefix, then `p`) uses WezTerm’s built-in titles.
  Use **Shift+Tab** for folder searches.

To change just the labels on one computer, [customize titles and status](../setup/PROFILE.md#customize-titles-and-status)
in your private profile.

## Command palette and history

Press **Ctrl+Shift+P** (**Cmd+Shift+P** on macOS). Type part of an
action name or leave the search empty to repeat a previous choice.

| Search for | Result |
| --- | --- |
| **Show WEZ shortcuts** | Filter a read-only list by key or action. Escape closes it. The list reflects [in-place remaps](CUSTOMIZE.md#custom-shortcuts) of shared shortcuts. |
| **Toggle bottom tab bar** | Hide or restore this window’s tabs. |
| **Rename tab** | Type a title and press Enter. Submit an empty title to restore automatic naming. |
| **Switch tab by name** | Open the same picker as `Shift+Tab`. |
| **Switch workspace by name** | Filter workspaces by typing immediately. |
| **Split pane to the left** or **Split pane above** | Open a pane in the current domain. The prefix splits place it right or below. |
| **Open launch profile** | Open the same picker as `Ctrl+Shift+T`. |

The [command palette](https://wezterm.org/config/lua/keyassignment/ActivateCommandPalette.html)
ranks earlier choices by frequency and recency. Using a keyboard shortcut
directly leaves that history unchanged. A typed query ranks matches by relevance.

### Check a tab rename

- [ ] Choose **Rename tab**. The title prompt opens. Type `Build` and
  press **Enter**. Look for **Build** on the tab that opened the prompt.
- [ ] Reopen the prompt, type a different title and press **Ctrl+C**.
  **Build** should remain. Escape also cancels an empty prompt.
- [ ] To restore automatic naming, submit an empty title. The tab follows
  its program’s title again. If the original pane has closed, other tabs
  keep their titles.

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

- [ ] Check the folder exists and is writable. Choose **Rename tab** from
  the palette, cancel the prompt, then reopen the palette with an empty
  search. The action should appear among your recent choices.
- [ ] Save work and restart WezTerm. Enter WEZ and open the palette
  again. The choice should still appear without a new save error.
  Restoring deleted history requires a backup.

## Group windows by project

A WezTerm workspace groups windows. A domain determines where a program
runs, for example locally or on a configured remote host.

Look on the right of the bar for the workspace name. The default workspace
stays unlabeled. A long name shortens as the window narrows, then disappears
to leave room for tabs. During **CMD**, key hints take its place.

- [ ] Note your current tabs. Press the prefix, then `w` and choose
  **Create new Workspace**. A new window opens with its own shell.
- [ ] In a local shell in that window, run `wezterm cli rename-workspace project`.
  Use an unused name in place of `project`. Switch to WEZ if needed and
  open the workspace picker again. The **Create new Workspace** entry
  shows the new name after **current is**.
- [ ] Select your original workspace. Your previous tabs should reappear.
  Zellij sessions and Neovim buffers have their own lifetimes. Save work
  separately.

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

- [ ] **Before closing**, confirm your files are saved. If you detached
  Zellij, run `zellij list-sessions` on the same host. Check that the
  named session is still running before closing the outer terminal.
- [ ] **At a WezTerm close prompt**, confirm the intended pane, tab or
  window. Even an idle shell prompts. **N** or **Escape** leaves it open.
  **Y** closes it. Closing the last pane can also close its tab and the
  last tab can close its window.
- [ ] **To resume**, run `zellij attach NAME` with your session name.
  Check for the same inner tabs and panes.

WezTerm's prompt doesn't protect inner Zellij close actions. If the outer
terminal disappears, Zellij's server and `on_force_close` policy determine
session survival. The companion defaults to `detach`. Remote domains and
separate WezTerm mux servers can have their own process lifetimes.
