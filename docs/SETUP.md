# Install the WezTerm configuration

Already installed? [Update the shared file](setup/UPDATE.md) · [Change personal settings](setup/PROFILE.md) · [Troubleshoot](setup/TROUBLESHOOTING.md) · [Roll back or uninstall](setup/UNINSTALL.md) · [Clean up old files](setup/CLEANUP.md)

We recommend keeping the Git checkout in its own folder. WezTerm loads
the shared file in your home directory. Personal settings stay beside
that file so updates can preserve them.

| What goes where | Windows | Linux and macOS |
| --- | --- | --- |
| Git checkout for updates | `%USERPROFILE%\wezterm-config\` | `~/wezterm-config/` |
| Shared file WezTerm loads | `%USERPROFILE%\.wezterm.lua` | `~/.wezterm.lua` |
| Optional private settings | `%USERPROFILE%\wezterm.local.lua` | `~/wezterm.local.lua` |

Follow one shell throughout. Check each result before continuing.

- [ ] Open a shell on the machine running the WezTerm GUI. Run `echo $HOME`
  in Bash, Zsh, Fish or PowerShell, or `echo %USERPROFILE%` in Command
  Prompt. Expect your home directory on that machine. For Windows WezTerm
  with WSL, use Windows PowerShell or Command Prompt to get the Windows path.
- [ ] Check where you keep your configuration. If you use a symlink,
  dotfile manager or custom directory, [locate the active file](setup/TROUBLESHOOTING.md#find-the-active-file)
  before continuing. The copy instructions assume a regular home-directory
  file or a fresh install.

## 1. Check Git and WezTerm

Use [Git](https://git-scm.com/install/) and [WezTerm](https://wezterm.org/installation.html)
`20240203-110809-5046fc22` or newer. The shared defaults use your platform
shell, bundled JetBrains Mono and Catppuccin Macchiato. Zellij, Neovim and
extra fonts are optional.

| Platform | If you need to install the tools |
| --- | --- |
| Windows | Install Git for Windows and run `winget install --id wez.wezterm --exact` or use the official installer. |
| Linux | Use your distribution's packages for Git and WezTerm, or the official WezTerm Linux packages. |
| macOS | Apple's Command Line Tools include Git (`xcode-select --install`). Use the WezTerm download or `brew install --cask wezterm`. |

Open a fresh terminal and check both commands.

```text
git --version
wezterm --version
```

- [ ] The first command prints `git version` followed by a version number.
- [ ] The second prints `wezterm` and the supported release above or a
  newer build. If either command is missing, install the tool and reopen
  your shell. For WezTerm, [check the executable path](setup/TROUBLESHOOTING.md#wezterm-command-not-found).

## 2. Clone once

Choose one block. Run the second line only after the clone succeeds.
If `wezterm-config` already contains this repository,
[update that checkout](setup/UPDATE.md) instead. Leave unrelated folders in place.

**Bash, Zsh, Fish or PowerShell**

```sh
git clone --branch main https://github.com/abhi-k9/wezterm-config.git "$HOME/wezterm-config"
git -C "$HOME/wezterm-config" status --short --branch
```

**Windows Command Prompt (cmd.exe)**

```bat
git clone --branch main https://github.com/abhi-k9/wezterm-config.git "%USERPROFILE%\wezterm-config"
git -C "%USERPROFILE%\wezterm-config" status --short --branch
```

- [ ] The clone finishes without errors. The new `wezterm-config` folder
  contains `.wezterm.lua` and `wezterm.local.lua`. Show hidden files if needed.
- [ ] The status command prints only `## main...origin/main`. If it lists
  edits or another branch, [check the checkout](setup/UPDATE.md#1-check-your-checkout)
  before copying anything.

## 3. Install and verify

- [ ] Review [the shared Lua file](../.wezterm.lua) and any existing
  home-directory `wezterm.local.lua`. Proceed only if you trust the commands
  they run with your account's permissions.
- [ ] Install using **one** guide. Choose [Bash, Zsh or Fish](setup/APPLY.md#bash-zsh-or-fish),
  [PowerShell](setup/APPLY.md#powershell) or [Command Prompt](setup/APPLY.md#command-prompt).
  Confirm the installed copy matches the checkout. If you replaced a file,
  **save the first backup name** for [restoring your old setup](setup/UNINSTALL.md).
- [ ] [Verify the result](setup/APPLY.md#verify-the-result) in a normally
  opened window. You should see **APP**, switch to **WEZ**, open the launcher
  and return to **APP**. Then you can [add a private profile](setup/PROFILE.md).
