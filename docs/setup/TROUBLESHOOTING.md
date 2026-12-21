# Troubleshoot setup

[Setup](../SETUP.md) · [Update](UPDATE.md) · [Roll back](UNINSTALL.md)

| Symptom | First check |
| --- | --- |
| The app opens but `wezterm` fails in a shell | [Find the executable](#wezterm-command-not-found). |
| A copy failed validation or shortcuts reverted to defaults | [Inspect the key tables](#the-keymap-check-failed). |
| The appearance or private menu didn't change | [Find the active file](#find-the-active-file). |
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

Add the executable's directory to `PATH` or substitute the full path for
`wezterm` in the commands. In PowerShell keep the leading `&` before a
quoted path. On Linux or macOS the installation block uses `sh`, so a
shell alias alone won't work.

## The keymap check failed

Read the first error and its filename. A successful exit can still mean
WezTerm used its defaults. Look for **both** `wezterm` and `wezterm_commands`
under `key_tables`. These commands inspect the **installed** file.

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

Only the last command needs a graphical session. If validation failed
**before installation**, the new copy hasn't replaced the installed file.
Check the proposed shared file and any adjacent private profile. The
[profile](PROFILE.md) must be readable Lua source and return a function.
Look for syntax errors, runtime errors and [legacy key overrides](../input/CUSTOMIZE.md#custom-shortcuts).

To isolate a private profile problem, temporarily rename the home-directory
`wezterm.local.lua` to an unused name outside Git. Retry the
[checked copy](APPLY.md) if you're ready to install, or rerun `show-keys`
for an existing installation. Restore your profile after correcting it,
then [reload](../../README.md#reload-configuration).

## Find the active file

1. In WEZ, open the debug overlay with **Ctrl+Shift+L**. Evaluate
   `wezterm.config_file` and `wezterm.config_dir` separately. If this
   configuration hasn't loaded, use the debug overlay from WezTerm's
   default command palette.
2. Compare the paths with the [recommended layout](../SETUP.md). If you
   pulled changes but skipped the [copy step](APPLY.md), Git updated only
   the checkout. Starting with the checkout's `--config-file` loads its
   public example instead of your home-directory profile.
3. If the [explicit path](#the-keymap-check-failed) works but normal startup
   differs, check launcher arguments, `WEZTERM_CONFIG_FILE`, symlinks and
   the [official search order](https://wezterm.org/config/files.html).
   Check `$XDG_CONFIG_HOME/wezterm/wezterm.lua` and
   `~/.config/wezterm/wezterm.lua`. On Windows also look for `wezterm.lua`
   beside `wezterm.exe`. Update managed files through your dotfile manager
   and leave unrelated configs intact.
4. Check for `wezterm.local.lua` in the active directory. Reload after
   creating it and check any platform or program availability conditions.

## A shell, window effect or shortcut is unavailable

- Keep `default_prog` unset unless the executable is installed on this
  machine. A Windows launch command requires Windows tools.
- Transparency, blur and decorations depend on the OS and compositor.
  Try `config.window_background_opacity = 1.0` in your private profile.
- Check the APP/WEZ badge and Zellij's Normal/Locked indicator separately.
  F12 may require **Fn**. Check OS shortcuts and [remap the toggle](../input/CUSTOMIZE.md#remap-the-toggle-or-prefix)
  if necessary.
- If paste arrives as `^V`, check `app_shortcuts.enabled` and
  `app_shortcuts.paste`. Inspect `config.keys` and the
  [WEZ table](../input/CUSTOMIZE.md#custom-shortcuts) for conflicts, then check the
  resolved bindings with `show-keys --lua`. See [clipboard behavior](../input/TERMINAL.md#clipboard)
  and [platform checks](../DEVELOPMENT.md#verify-on-each-machine).
