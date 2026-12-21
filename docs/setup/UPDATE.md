# Update the shared configuration

[Setup](../SETUP.md) · [Reload only](../../README.md#reload-configuration) · [Roll back](UNINSTALL.md)

Git updates the checkout. WezTerm reads the copy in your home directory.
**After pulling, install just `.wezterm.lua`.** Keep your installed
`wezterm.local.lua`. For edits to that file, a reload is enough.

## 1. Check your checkout

Use the shell on the computer running WezTerm. Run one command from any folder.

**Bash, Zsh, Fish or PowerShell**

```sh
git -C "$HOME/wezterm-config" status --short --branch
```

**Command Prompt**

```bat
git -C "%USERPROFILE%\wezterm-config" status --short --branch
```

Expect `## main...origin/main`, possibly marked behind, with no changed
files. If the checkout is missing, [clone it once](../SETUP.md#2-clone-once).
If you see edits, local commits or a different branch, save your work and
resolve the differences before continuing.

- **Upgrading an older checkout?** Check for a private `wezterm.local.lua`
  even if Git shows a clean tree. Older versions ignored it. Move any
  private copy outside Git before pulling. The current checkout tracks a
  public example with that name. If both copies have personal settings,
  back up both and merge them by hand into the [installed profile](PROFILE.md).
- **Edited the installed `.wezterm.lua`?** Save those changes separately.
  Move personal overrides into the private profile so future updates keep them.

## 2. Pull from main

**Bash, Zsh, Fish or PowerShell**

```sh
git -C "$HOME/wezterm-config" pull --ff-only
```

**Command Prompt**

```bat
git -C "%USERPROFILE%\wezterm-config" pull --ff-only
```

If Git reports an error, stop here. `--ff-only` leaves diverged histories
for you to resolve. If only documentation changed and your installed file
is current, you're done.

## 3. Apply the update

Review the updated Lua before running it. For a [regular home-directory
installation](../SETUP.md), choose your shell below. These steps validate
the file with your private settings, back up the previous version and
replace the installed file.

- [Bash, Zsh or Fish](APPLY.md#bash-zsh-or-fish)
- [PowerShell](APPLY.md#powershell)
- [Command Prompt](APPLY.md#command-prompt)

[Reload](../../README.md#reload-configuration) and check the badge and
your usual profiles. Keep the backup until you've confirmed both work.
You can [clean up older backups](CLEANUP.md) later.

## Update the WezTerm application

Save your work and close WezTerm. Use the original installation method. Run
`winget upgrade --id wez.wezterm --exact` for WinGet or
`brew upgrade --cask wezterm` for Homebrew. On Linux, use your package
manager or replace the AppImage with the official download. Reopen WezTerm
and check `wezterm --version`.
