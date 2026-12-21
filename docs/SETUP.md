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

Use the shell on the machine running the WezTerm GUI. For example, if
Windows WezTerm opens a WSL shell, run these steps in Windows PowerShell
or Command Prompt. If you already use a symlink, a dotfile manager or a
custom config directory, [locate the active file](setup/TROUBLESHOOTING.md#find-the-active-file)
before changing anything.

## 1. Check Git and WezTerm

Use [Git](https://git-scm.com/downloads) and [WezTerm](https://wezterm.org/installation.html)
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

If the GUI opens but the command fails, [check the executable path](setup/TROUBLESHOOTING.md#wezterm-command-not-found).

## 2. Clone once

Choose one command. If `wezterm-config` already contains this repository,
[update that checkout](setup/UPDATE.md) instead. Leave unrelated folders in place.

**Bash, Zsh, Fish or PowerShell**

```sh
git clone --branch main https://github.com/abhi-k9/wezterm-config.git "$HOME/wezterm-config"
```

**Windows Command Prompt (cmd.exe)**

```bat
git clone --branch main https://github.com/abhi-k9/wezterm-config.git "%USERPROFILE%\wezterm-config"
```

## 3. Install and verify

After the clone succeeds, review [the shared Lua file](../.wezterm.lua)
and any existing home-directory `wezterm.local.lua`. WezTerm runs both
with your account's permissions.

Choose your shell to check the configuration, back up an existing file
and install the new copy. **Save the first backup name** if you want to
restore your previous setup later.

- [Linux or macOS with Bash, Zsh or Fish](setup/APPLY.md#bash-zsh-or-fish)
- [Windows with PowerShell](setup/APPLY.md#powershell)
- [Windows with Command Prompt](setup/APPLY.md#command-prompt)

Look for **APP** on the bottom tab bar when you open WezTerm. Once it
works, you can [add a private profile](setup/PROFILE.md).
