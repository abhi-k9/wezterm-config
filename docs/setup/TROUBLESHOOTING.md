# Troubleshoot setup

[Setup](../SETUP.md) · [Update](UPDATE.md) · [Roll back](UNINSTALL.md)

| Symptom | First check |
| --- | --- |
| The app opens but `wezterm` fails in a shell | [Find the executable](#wezterm-command-not-found). |
| A copy failed validation or shortcuts reverted to defaults | [Inspect the key tables](#the-keymap-check-failed). |
| The appearance or private menu didn't change | [Find the active file](#find-the-active-file). |
| The bottom tab bar and badge disappeared | Check the mode in the window title. In WEZ, press **Ctrl+Shift+B**. After a reload, [enter WEZ first](../input/TABS.md#hide-or-show-the-bottom-tab-bar). |
| Reload or new tab sends input to the shell | Switch from APP to WEZ with **Ctrl+Shift+F12**, then [retry](../../README.md#reload-configuration). |
| The picker only shows **Default shell** | The final menu is empty. [Add a profile](PROFILE.md#add-a-launch-profile) or check its platform and executable conditions. |
| The palette forgets commands | [Restore the history folder](../input/TABS.md#restore-palette-history). |
| Escape leaves a rename prompt open | **Ctrl+C** cancels even with text in the prompt. **Enter** applies the title. |

## WezTerm command not found

Reopen the terminal after installation. If the command is still missing,
check the actual path. These are common locations.

| Shell | Check the installed executable |
| --- | --- |
| Windows PowerShell | `& "$env:ProgramFiles\WezTerm\wezterm.exe" --version` |
| Windows Command Prompt | `"%ProgramFiles%\WezTerm\wezterm.exe" --version` |
| macOS Bash, Zsh or Fish | `/Applications/WezTerm.app/Contents/MacOS/wezterm --version` |
| Linux Bash, Zsh or Fish | Run the package's executable or the downloaded AppImage by its full path with `--version`. |

- [ ] Run the full-path command for your shell. Expect `wezterm` and a
  build number. If it fails, locate the installed executable or
  [install WezTerm](../SETUP.md#1-check-wezterm).
- [ ] Add the executable’s directory to `PATH` and open a new terminal.
  `wezterm --version` should print the same build. On Linux or macOS,
  also try `sh -c 'wezterm --version'` because the install block runs in
  `sh` and cannot use an interactive shell alias.

Alternatively, substitute the full path for `wezterm` in the commands.
In PowerShell keep the leading `&` before a quoted path.

## The keymap check failed

Read the first error and its filename. A successful exit can still mean
WezTerm used its defaults.

- **During installation**, a failed keymap check leaves the previous file
  in place. Inspect the proposed shared file and the installed [private profile](PROFILE.md).
  The profile must be readable Lua source and return a function. Check
  syntax, runtime errors and [legacy overrides](../input/CUSTOMIZE.md#custom-shortcuts).
  After fixing the issue, repeat the [checked copy](APPLY.md).
- **After installation**, use the commands below. Run one line at a
  time and stop at the first failed check. These inspect the installed file.

**Bash, Zsh, Fish or PowerShell**

```sh
wezterm --config-file "$HOME/.wezterm.lua" show-keys --lua
wezterm --config-file "$HOME/.wezterm.lua" ls-fonts
wezterm --config-file "$HOME/.wezterm.lua" start --always-new-process
```

**Command Prompt**

```bat
wezterm --config-file "%USERPROFILE%\.wezterm.lua" show-keys --lua
wezterm --config-file "%USERPROFILE%\.wezterm.lua" ls-fonts
wezterm --config-file "%USERPROFILE%\.wezterm.lua" start --always-new-process
```

- [ ] **`show-keys --lua`** lists **both** `wezterm = {` and
  `wezterm_commands = {` under `key_tables`, with no configuration error.
- [ ] **`ls-fonts`** lists a primary font. Expect `JetBrains Mono` with
  the shared defaults, or your chosen font if overridden.
- [ ] **`start --always-new-process`** opens a separate window with the
  **APP** badge. This step needs a graphical session. If only this window
  works, [compare the active paths](#find-the-active-file).

### Isolate a private profile error

- [ ] Temporarily rename the home-directory `wezterm.local.lua` to an
  unused name outside Git. Confirm the original filename is now absent.
- [ ] Repeat the failed check. If you’re still installing, rerunning the
  [copy block](APPLY.md) installs the file on success. If the error
  disappears, check the profile. If it persists, check the shared file
  and WezTerm version.
- [ ] Restore the profile under its original name after correcting it.
  [Reload](../../README.md#reload-configuration) and repeat the checks.
  Both tables should appear and your personal settings should return.

## Find the active file

- [ ] Open WezTerm normally. In WEZ press **Ctrl+Shift+L**. The debug
  overlay shows a Lua prompt. If this configuration hasn't loaded, use
  the debug overlay from WezTerm’s default command palette.
- [ ] Evaluate `wezterm.config_file`, then `wezterm.config_dir`. With
  the [recommended layout](../SETUP.md), expect the full path to your
  home-directory `.wezterm.lua` and then your home directory. A path
  inside `wezterm-config` loads the public example. A missing path can
  mean no configuration was found.
- [ ] If the paths differ from what you expect, check launcher arguments,
  `WEZTERM_CONFIG_FILE`, symlinks and the [official search order](https://wezterm.org/config/files.html).
  Check `$XDG_CONFIG_HOME/wezterm/wezterm.lua` and `~/.config/wezterm/wezterm.lua`.
  On Windows also look for `wezterm.lua` beside `wezterm.exe`. Update
  managed files through your dotfile manager. Reopen normally and confirm
  the intended path appears.
- [ ] Check for `wezterm.local.lua` in that directory if using a profile.
  After downloading an update, [copy the shared file](APPLY.md) if needed. Reload and
  check for your expected setting or profile in the launcher.

## A shell, window effect or shortcut is unavailable

Choose the check for your symptom. Reload after editing your private profile.

- [ ] **Shell fails to start** — leave `default_prog` unset unless its
  executable is installed. Open a new default tab. Expect a local prompt
  without a launch error.
- [ ] **Window appearance** — try the [high-contrast profile](PROFILE.md#use-higher-contrast) or set `config.window_background_opacity = 1.0`.
  The background should be opaque. Transparency, blur and decorations
  depend on the OS and compositor.
- [ ] **Mode toggle** — check that **Ctrl+Shift+F12** changes APP and WEZ
  without changing Zellij’s Normal/Locked state. Try holding **Fn**,
  check OS shortcuts or [remap the toggle](../input/CUSTOMIZE.md#remap-the-toggle-or-prefix).
- [ ] **Paste arrives as `^V`** — check `app_shortcuts.enabled` and
  `app_shortcuts.paste`. With both enabled, the [clipboard test](../input/TERMINAL.md#clipboard)
  should paste the same text in APP and WEZ. If it fails, [inspect the
  resolved bindings](../input/CUSTOMIZE.md#verify-your-changes) and
  [check the platform](../DEVELOPMENT.md#verify-on-each-machine).
