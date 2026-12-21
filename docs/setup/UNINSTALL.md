# Roll back or uninstall the configuration

[Setup](../SETUP.md) · [Troubleshoot](TROUBLESHOOTING.md) · [Optional cleanup](CLEANUP.md)

Removing this configuration leaves the WezTerm app, your private profile
and the checkout in place. To [remove the application](#uninstall-the-application)
or [clean up backups](CLEANUP.md), see the separate steps.

## 1. Choose what to keep

| Goal | What to do after setting aside the current file |
| --- | --- |
| Roll back an update | Restore the last working version of this project's `.wezterm.lua`. |
| Uninstall and go back to your old setup | Restore the backup from **before the first install**. |
| Uninstall and use WezTerm defaults | Leave `.wezterm.lua` absent. Skip the restore step. |

If you need a backup, [list the files](CLEANUP.md#inspect-files-in-your-home-directory)
and identify the right `.wezterm.lua.backup-…` **before continuing**.
Check the contents. The suffix is random and the date can reflect the
original edit. Back up `wezterm.local.lua` separately if you edited it.

## 2. Set aside the current file

[Check the active path](TROUBLESHOOTING.md#find-the-active-file). These
commands assume a regular home-directory file. For a managed file or
symlink, use your dotfile manager instead.

Save work, detach sessions you want to keep and close WezTerm. Use another
terminal or your file manager. If `.wezterm.lua.disabled` already exists,
choose a fresh name. Run **one** command. If it fails or asks to overwrite
an existing file, stop and check the destination.

**Bash, Zsh or Fish**

```sh
mv -i "$HOME/.wezterm.lua" "$HOME/.wezterm.lua.disabled"
```

**PowerShell**

```powershell
Rename-Item -LiteralPath "$HOME/.wezterm.lua" -NewName '.wezterm.lua.disabled'
```

**Command Prompt**

```bat
ren "%USERPROFILE%\.wezterm.lua" ".wezterm.lua.disabled"
```

To undo this step, rename the disabled file back to `.wezterm.lua` once
the original name is free.

## 3. Restore a backup if needed

Skip this step if you want WezTerm defaults. First make sure the active
filename is free. **Replace `SUFFIX` with the exact suffix of one backup.**
Copying keeps the backup available. If prompted to overwrite, cancel and
check the destination.

**Bash, Zsh or Fish**

```sh
cp -i "$HOME/.wezterm.lua.backup-SUFFIX" "$HOME/.wezterm.lua"
```

**PowerShell**

```powershell
[IO.File]::Copy("$HOME/.wezterm.lua.backup-SUFFIX", "$HOME/.wezterm.lua")
```

**Command Prompt**

```bat
copy /-Y "%USERPROFILE%\.wezterm.lua.backup-SUFFIX" "%USERPROFILE%\.wezterm.lua"
```

## 4. Verify the result

Open WezTerm normally. After a rollback, [check the badge and launcher](APPLY.md#verify-the-result).
If that version needs older private settings, restore your saved profile.
The checkout still contains the newer version.

After uninstalling, expect your previous setup or WezTerm defaults. If the
APP badge still appears, [check for another active file](TROUBLESHOOTING.md#find-the-active-file).
Keep the disabled copy until you're satisfied. You can [reinstall from the
checkout](APPLY.md) or [review leftover files](CLEANUP.md) at any time.

## Uninstall the application

Removing the app is optional. Save work and close WezTerm first. Use the
same installer or package manager that installed it.

| Platform | Remove WezTerm |
| --- | --- |
| Windows | Use **Settings → Apps → Installed apps → WezTerm → Uninstall**, or `winget uninstall --id wez.wezterm --exact` for WinGet. |
| Linux | Remove the WezTerm package with your distribution's package manager. For an AppImage, move that file and any launcher you created for it to Trash. |
| macOS | Run `brew uninstall --cask wezterm` for Homebrew. For a manual install, move `WezTerm.app` from Applications to Trash. |

App removal can leave settings and history behind. [Review personal files](CLEANUP.md)
separately if you want to remove them.
