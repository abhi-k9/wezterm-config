# Clean up old files

[Setup](../SETUP.md) · [Update](UPDATE.md) · [Roll back or uninstall](UNINSTALL.md)

Cleanup is optional. If WezTerm works and you plan to update again, keep
the checkout, the installed files and at least one working backup. Keep
your original pre-install backup if you may want to return to it.

## Inspect files in your home directory

These commands only list files. Run one in your usual shell.

**Bash, Zsh or Fish**

```sh
ls -1A "$HOME" | grep -E '^(\.wezterm\.lua|wezterm\.local\.lua|wezterm-config)'
```

**PowerShell**

```powershell
Get-ChildItem -LiteralPath $HOME -Force |
    Where-Object { $_.Name -match '^(\.wezterm\.lua|wezterm\.local\.lua|wezterm-config)' } |
    Select-Object -ExpandProperty Name
```

**Command Prompt**

```bat
dir /a /b "%USERPROFILE%\.wezterm.lua*" "%USERPROFILE%\wezterm.local.lua*" "%USERPROFILE%\wezterm-config*"
```

You may see only some of these names. Check the full path and contents
before moving anything.

| Item | Recommendation |
| --- | --- |
| `.wezterm.lua` | Leave the active file in place. To remove it, follow [uninstall](UNINSTALL.md). |
| `wezterm.local.lua` and copies | Keep personal settings private. Archive them outside Git before removing any copy. |
| `.wezterm.lua.backup-…` | Keep the backups you might [restore](UNINSTALL.md#3-restore-a-backup-if-needed). Remove older duplicates after verification. |
| `.wezterm.lua.new-…` | A temporary copy can remain after an interrupted install. Remove it once no install is running. |
| `.wezterm.lua.disabled` | Keep it until you're sure you won't need to undo the removal. |
| `wezterm-config` | [Check the checkout](#check-the-checkout) before removing this folder. |

## Check the checkout

Removing the checkout also removes its offline cheatsheets and local Git
history. A regular installed copy continues to work. If you launch with
`--config-file` pointing into the checkout or link to it, change that
[active path](TROUBLESHOOTING.md#find-the-active-file) first.

Run the commands for your shell to check for edits, untracked and ignored
files, stashes and local commits. Save anything you need outside the folder.
In a clean checkout, expect just the branch line from `status` and no
output from the other two commands. If Git reports an error or lists
work you don't recognize, keep the folder until you've reviewed it.

**Bash, Zsh, Fish or PowerShell**

```sh
git -C "$HOME/wezterm-config" status --short --branch --ignored
git -C "$HOME/wezterm-config" stash list
git -C "$HOME/wezterm-config" log --oneline --branches --not --remotes
```

**Command Prompt**

```bat
git -C "%USERPROFILE%\wezterm-config" status --short --branch --ignored
git -C "%USERPROFILE%\wezterm-config" stash list
git -C "%USERPROFILE%\wezterm-config" log --oneline --branches --not --remotes
```

## Remove only what you reviewed

Use your file manager to move individual files or the reviewed checkout to
Trash or Recycle Bin. Leave them there until you've checked WezTerm again.

- **Windows** — open `%USERPROFILE%` in File Explorer. Enable **Hidden items**
  and **File name extensions** under **View**.
- **Linux** — open your home folder. Most file managers use **Ctrl+H** to
  show hidden files.
- **macOS** — open Home in Finder with **Cmd+Shift+H**, then use **Cmd+Shift+.**
  to show hidden files.

Leave other WezTerm configuration and data directories alone. They may
contain unrelated profiles and [command palette history](../input/TABS.md#restore-palette-history).
