# Update the shared configuration

[Setup](../SETUP.md) · [Reload only](../../README.md#reload-configuration) · [Roll back](UNINSTALL.md)

WezTerm reads the copy in your home directory. **Install only the updated
`.wezterm.lua`.** Keep your installed `wezterm.local.lua`. A reload is enough
for edits to your private settings.

Use [ZIP updates](#update-without-git) or [Git updates](#1-check-your-checkout).
[Updating WezTerm itself](#update-the-wezterm-application) is separate.

## Update without Git

1. Save edits to the installed shared file separately. Move personal settings
   into your [private profile](PROFILE.md).
2. If you used the ZIP, move that extracted `wezterm-config` folder aside
   under an unused name. Keep it until the new copy works. For a Git checkout,
   use the [Git steps](#1-check-your-checkout) below.
3. [Download and extract a new ZIP](../SETUP.md#download-without-git), then
   go directly to [apply the update](#3-apply-the-update). Skip the Git commands.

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

- [ ] Expect `## main...origin/main`, possibly marked behind, with no changed
  files. If the checkout is missing, [clone it once](../SETUP.md#clone-once).
  If you see edits, local commits or a different branch, save your work and
  resolve the differences before continuing.
- [ ] **Upgrading an older checkout?** Check for a private `wezterm.local.lua`
  even if Git shows a clean tree. Older versions ignored it. Move any
  private copy outside Git before pulling. The current checkout tracks a
  public example with that name. If both copies have personal settings,
  back up both and merge them by hand into the [installed profile](PROFILE.md).
- [ ] **Edited the installed `.wezterm.lua`?** Save those changes separately.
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

- [ ] Expect `Fast-forward` or `Already up to date.` If Git reports an
  error, stop here. `--ff-only` leaves diverged histories for you to resolve.
- [ ] Repeat the [status check](#1-check-your-checkout). Expect only
  `## main...origin/main` without an ahead or behind count. This checks
  the checkout only. If the installed file already matches it, skip the copy.

## 3. Apply the update

Review the updated Lua before running it. For a [regular home-directory
installation](../SETUP.md), use the instructions for [Bash, Zsh or Fish](APPLY.md#bash-zsh-or-fish),
[PowerShell](APPLY.md#powershell) or [Command Prompt](APPLY.md#command-prompt).

- [ ] Save the new backup name and compare the two shared files using the
  command in your shell's guide. They should match.
- [ ] [Reload and verify](APPLY.md#verify-the-result). The badge returns to
  **APP** after reload. Your usual profiles still appear in the WEZ launcher.
  If a profile is missing, keep the backup and [check the active directory](TROUBLESHOOTING.md#find-the-active-file).

You can [clean up older backups](CLEANUP.md) after both checks pass.

## Update the WezTerm application

Save your work and close WezTerm. Use the original installation method. Run
`winget upgrade --id wez.wezterm --exact` for WinGet or
`brew upgrade --cask wezterm` for Homebrew. On Linux, use your package
manager or replace the AppImage with the official download.

- [ ] Run `wezterm --version` in a fresh shell. The build matches the one
  you installed. If you still see the old version, [check the executable path](TROUBLESHOOTING.md#wezterm-command-not-found).
- [ ] Launch WezTerm from the desktop. The [badge and launcher checks](APPLY.md#verify-the-result)
  still pass without a configuration warning.
