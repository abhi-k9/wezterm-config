# Install the WezTerm configuration

Already installed? [Update the shared file](setup/UPDATE.md) · [Change personal settings](setup/PROFILE.md) · [Troubleshoot](setup/TROUBLESHOOTING.md) · [Roll back or uninstall](setup/UNINSTALL.md) · [Clean up old files](setup/CLEANUP.md)

**WezTerm is the only runtime requirement.** We recommend Git for repeat
updates. You can also [download a ZIP](#download-without-git). Either way,
keep the downloaded files separate from the installed copy.

| What goes where | Windows | Linux and macOS |
| --- | --- | --- |
| Source folder for updates | `%USERPROFILE%\wezterm-config\` | `~/wezterm-config/` |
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

## 1. Check WezTerm

| Task | What you need |
| --- | --- |
| Run this config | [WezTerm](https://wezterm.org/installation.html) `20240203-110809-5046fc22` or newer and your usual shell. WezTerm includes JetBrains Mono, Catppuccin Macchiato and the Lua runtime. |
| Install or update | A browser for the ZIP or [Git](https://git-scm.com/install/) for a checkout. |
| Run the [developer tests](DEVELOPMENT.md#run-the-checks) | WezTerm and Python 3 with its standard library. |

Zellij, Neovim, extra fonts and shell integration are optional.

| Platform | Install WezTerm | Optional Git install |
| --- | --- | --- |
| Windows | `winget install --id wez.wezterm --exact` or the official installer | Git for Windows |
| Linux | Your distribution's package or the official Linux download | Your distribution's Git package |
| macOS | Official download or `brew install --cask wezterm` | Apple's Command Line Tools (`xcode-select --install`) |

- [ ] Run `wezterm --version` in a fresh terminal. Expect `wezterm` and the
  supported release above or newer. If the command is missing,
  [check the executable path](setup/TROUBLESHOOTING.md#wezterm-command-not-found).
- [ ] Choose **one** download method below. Keep any existing
  `wezterm-config` folder safe. For an existing install, [update instead](setup/UPDATE.md).

## 2. Get the files

### Download without Git

1. [Download the ZIP of main](https://github.com/abhi-k9/wezterm-config/archive/refs/heads/main.zip)
   or choose **Code → Download ZIP** on GitHub.
2. Extract the archive. Move the inner folder containing `.wezterm.lua` and
   `wezterm.local.lua` to your home directory and name it `wezterm-config`.
   Show hidden files if necessary. Check that both files are directly inside
   `wezterm-config`, with no extra `wezterm-config-main` folder in between.
3. Continue to [install and verify](#3-install-and-verify).

### Clone once

Run `git --version`. Expect `git version` and a number. If Git is missing,
install it and reopen your shell, or use the [ZIP](#download-without-git).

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
  Confirm the installed copy matches the source. If you replaced a file,
  **save the first backup name** for [restoring your old setup](setup/UNINSTALL.md).
- [ ] [Verify the result](setup/APPLY.md#verify-the-result) in a normally
  opened window. You should see **APP**, switch to **WEZ**, open the launcher
  and return to **APP**. Then you can [add a private profile](setup/PROFILE.md).
