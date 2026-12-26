# Keep personal settings in a private profile

[Setup](../SETUP.md) · [Update](UPDATE.md) · [High contrast](#use-higher-contrast) · [Add a launch profile](#add-a-launch-profile)

The shared configuration works without a private profile. To change fonts,
shortcuts or the launch menu on one computer, edit `wezterm.local.lua`
beside the **installed** `.wezterm.lua`. The [public example](../../wezterm.local.lua)
in `wezterm-config` is the same for Git and ZIP installs. Keep personal paths
and commands out of that folder.

## Create the file once

- [ ] [Find the active directory](TROUBLESHOOTING.md#find-the-active-file).
  For these commands, it should be your home directory. If it already
  contains `wezterm.local.lua`, keep it and [edit that file](#edit-your-settings).
- [ ] Otherwise, copy the example using **one** block below. Bash, Zsh,
  Fish and PowerShell normally finish silently. Command Prompt reports one
  file copied. If asked to overwrite anything, answer `N`.

**Bash, Zsh or Fish**

```sh
sh -c '
profile="$HOME/wezterm.local.lua"
if [ ! -e "$profile" ] && [ ! -L "$profile" ]; then
    cp -n "$HOME/wezterm-config/wezterm.local.lua" "$profile"
fi
'
```

**PowerShell**

```powershell
$profilePath = Join-Path $HOME 'wezterm.local.lua'
if (-not (Test-Path -LiteralPath $profilePath)) {
    [IO.File]::Copy((Join-Path $HOME 'wezterm-config\wezterm.local.lua'), $profilePath)
}
```

**Command Prompt**

```bat
if not exist "%USERPROFILE%\wezterm.local.lua" copy /-Y "%USERPROFILE%\wezterm-config\wezterm.local.lua" "%USERPROFILE%\wezterm.local.lua"
```

- [ ] Open the copy beside the installed `.wezterm.lua`. The new file
  contains `return function(config, wezterm, app_shortcuts, bindings)`
  and commented examples. Your terminal appearance should still be unchanged.

## Edit your settings

Use a text editor and save as UTF-8. A UTF-8 BOM is fine. Use the exact
name `wezterm.local.lua`. WezTerm ignores `wezterm.local.*.lua` variants
and files ending in `.txt`.

The file must return a function that changes `config` in place. If you
copied the example, remove the `--` before the two settings **inside**
its existing function. Keep the function header and final `end`. Only
use the complete block below if you are starting with an empty file.

```lua
return function(config, wezterm)
  config.font_size = 16
  config.window_background_opacity = 1.0
end
```

The optional third and fourth arguments let you [configure APP shortcuts](../input/CUSTOMIZE.md#configure-app-extensions)
and [remap the toggle or prefix](../input/CUSTOMIZE.md#remap-the-toggle-or-prefix).
Leave `default_prog` unset to keep the platform shell, or choose a program
installed on this computer.

- [ ] Save the file and [reload](../../README.md#reload-configuration).
  The badge returns to **APP** without a Lua error. WezTerm watches later edits.
- [ ] For the example above, open a fresh window. Text should be larger
  than the shared 13-point default and the background should be opaque.
  If the settings have no effect, [check the filename and directory](TROUBLESHOOTING.md#find-the-active-file).
  If you see an error, [check the profile](TROUBLESHOOTING.md#the-keymap-check-failed).

## Use higher contrast

For white text on an opaque black background with less dimming in inactive
panes, uncomment these three lines inside the example's function. If you
already set `config.colors`, merge the two fields into that table.

```lua
config.colors = { foreground = '#ffffff', background = '#000000' }
config.window_background_opacity = 1.0
config.inactive_pane_hsb = { saturation = 1.0, brightness = 0.95 }
```

[Reload](../../README.md#reload-configuration) and split a pane to compare.
The mode labels remain readable without relying on color. Programs that set
their own colors may also need a theme change. Comment the lines out again
to restore the shared settings.

## Add a launch profile

To open a local shell in your home directory, add this block **inside**
the function, before its closing `end`. Appending preserves existing choices.

```lua
table.insert(config.launch_menu, {
  label = 'Home shell',
  domain = { DomainName = 'local' },
  cwd = wezterm.home_dir,
})
```

`label` is the searchable name. `domain` selects where the program runs
and `cwd` sets its starting directory. For a specific program, add `args`
with the executable first and each argument in its own string.

- [ ] Save and reload. Press **Ctrl+Shift+F12** for **WEZ**, then
  **Ctrl+Shift+T** (**Cmd+T** on macOS). Type **Home shell**. The picker
  should show that entry. If it’s missing, [check which file loaded](TROUBLESHOOTING.md#find-the-active-file).
- [ ] Select it and press **Enter**. A new tab opens with your local shell.
- [ ] Check the starting directory with `pwd` in Bash, Zsh or Fish,
  `Get-Location` in PowerShell or `cd` in Command Prompt. Expect your
  home directory. If it differs, check `cwd` and any shell startup commands
  that change directories.
