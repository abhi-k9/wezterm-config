# Clean up old files

[Setup](../SETUP.md) · [Update](UPDATE.md) · [Roll back or uninstall](UNINSTALL.md)

Cleanup is optional. If WezTerm works and you plan to update again, keep
the source folder, the installed files and at least one working backup. Keep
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

- [ ] Match each listed name to the table below. Only files that exist
  will appear. If you expected a file and it’s missing, [check the active path](TROUBLESHOOTING.md#find-the-active-file).
- [ ] Open any backup you plan to keep. Check its contents against the
  settings you want to recover. The random suffix doesn’t indicate age.

| Item | Recommendation |
| --- | --- |
| `.wezterm.lua` | Leave the active file in place. To remove it, follow [uninstall](UNINSTALL.md). |
| `wezterm.local.lua` and copies | Keep personal settings private. Archive them outside Git before removing any copy. |
| `.wezterm.lua.backup-…` | Keep the backups you might [restore](UNINSTALL.md#3-restore-a-backup-if-needed). Remove older duplicates after verification. |
| `.wezterm.lua.new-…` | A temporary copy can remain after an interrupted install. Remove it once no install is running. |
| `.wezterm.lua.disabled` | Keep it until you're sure you won't need to undo the removal. |
| `wezterm-config` | [Check the checkout](#check-the-checkout) before removing this folder. |

## Check the checkout

**Downloaded a ZIP?** Check each extracted folder for your own files or edits.
Keep any offline sheets you use. With a regular installed copy, you can
[remove the reviewed downloads](#remove-only-what-you-reviewed) and skip the
Git checks. Keep any folder your active configuration still points to.

Removing the checkout also removes its offline cheatsheets and local Git
history. A regular installed copy continues to work. If you launch with
`--config-file` pointing into the checkout or link to it, change that
[active path](TROUBLESHOOTING.md#find-the-active-file) first.

Run each line for your shell. If Git reports an error or lists work you
don't recognize, keep the folder until you've reviewed it.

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

- [ ] **Status** prints just the branch line, normally `## main...origin/main`.
  Review any edits, `??` untracked files and `!!` ignored files. Stop if
  HEAD is detached or the branch is ahead.
- [ ] **Stash list** prints nothing. If it lists entries, save any work
  you need outside the checkout before removing it.
- [ ] **Log** prints nothing. Any listed commits are on local branches
  and absent from your remote-tracking branches. Preserve them first.

## Remove only what you reviewed

Use your file manager to move individual files or the reviewed checkout to
Trash or Recycle Bin. Leave them there until you've checked WezTerm again.

- **Windows** — open `%USERPROFILE%` in File Explorer. Enable **Hidden items**
  and **File name extensions** under **View**.
- **Linux** — open your home folder. Most file managers use **Ctrl+H** to
  show hidden files.
- **macOS** — open Home in Finder with **Cmd+Shift+H**, then use **Cmd+Shift+.**
  to show hidden files.

- [ ] Repeat the [file listing](#inspect-files-in-your-home-directory).
  Only the items you selected should be gone. Check that your chosen
  backups and any active files are still present.
- [ ] Open WezTerm normally. If you kept this setup, [verify the launcher](APPLY.md#verify-the-result).
  If you uninstalled it, [verify the restored setup](UNINSTALL.md#4-verify-the-result).
  Restore anything missing from Trash or Recycle Bin before emptying it.

Leave other WezTerm configuration and data directories alone. They may
contain unrelated profiles and [command palette history](../input/TABS.md#restore-palette-history).
