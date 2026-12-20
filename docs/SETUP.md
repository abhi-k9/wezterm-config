# Setup on Windows, Linux, and macOS

Install the shared configuration in your home directory. Keep the Git
checkout in a separate subfolder so updates can preserve private settings.

Choose [Windows](#windows-powershell), [Linux](#linux), or [macOS](#macos).
For an existing checkout, follow [routine updates](#routine-updates).

## Before you begin

- Install [Git](https://git-scm.com/downloads) and
  [WezTerm](https://wezterm.org/installation.html). This configuration targets
  WezTerm `20240203-110809-5046fc22` or newer.
- Confirm `git --version` and `wezterm --version` work in a terminal. Reopen the
  terminal after installing if its PATH has not refreshed. See
  [executable locations](#wezterm-command-not-found) if the GUI is installed
  but the command is unavailable.
- These steps assume a regular home-directory file. Check the active
  [configuration location](#the-appearance-or-private-menu-did-not-change)
  first if you use symlinks or an XDG directory. Lua profiles run with your
  account's permissions. Inspect unfamiliar code before loading it.

## Windows (PowerShell)

If WinGet is available, WezTerm can be installed with:

```powershell
winget install --id wez.wezterm --exact
```

Alternatively, use the installer linked from the official installation page.
Install Git for Windows as well if `git --version` is unavailable.

Clone into a new subfolder.

```powershell
git clone --branch main https://github.com/abhi-k9/wezterm-config.git "$HOME\wezterm-config"
if ($LASTEXITCODE -ne 0) { throw 'Clone failed.' }
```

### Install on Windows

Test a temporary copy beside your installed profile before replacing the
active file. WezTerm can return success after falling back to its defaults,
so the block checks for the shared command table. It backs up an existing
file and leaves your private profile in place.

```powershell
& {
    $ErrorActionPreference = 'Stop'
    $source = Join-Path $HOME 'wezterm-config\.wezterm.lua'
    $target = Join-Path $HOME '.wezterm.lua'
    $exists = Test-Path -LiteralPath $target
    if ($exists) {
        $file = Get-Item -LiteralPath $target -Force
        if ($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw 'Check the active configuration path before copying.'
        }
    }
    $staged = "$target.new-$([guid]::NewGuid())"
    try {
        [IO.File]::Copy($source, $staged)
        $keys = wezterm --config-file $staged show-keys --lua
        if ($LASTEXITCODE -ne 0 -or -not ($keys -match '^\s*wezterm_commands\s*=')) {
            throw 'Check the shared config and installed private profile before installing.'
        }
        if ($exists) {
            [IO.File]::Replace($staged, $target, "$target.backup-$([guid]::NewGuid())")
        } else {
            [IO.File]::Move($staged, $target)
        }
    } finally {
        [IO.File]::Delete($staged)
    }
}
```

Continue with the [optional profile](#optional-private-profile) or
[validate the installed config](#validate-and-start).

## Linux

Install Git and WezTerm through your distribution or the official Linux
packages. Follow [the shared installation steps](#install-on-linux-or-macos)
in Bash or Zsh.

## macOS

Install WezTerm from the official download or with `brew install --cask wezterm`.
Apple's Command Line Tools include Git (`xcode-select --install`).

### Install on Linux or macOS

Clone into a new subfolder. Skip this step when updating.

```sh
git clone --branch main https://github.com/abhi-k9/wezterm-config.git "$HOME/wezterm-config"
```

Once the clone or update succeeds, run the following block in Bash or Zsh.
It checks the resolved keymap with your installed private profile, backs up
an existing file, and replaces the active config in one rename so auto-reload
sees the complete file.

```sh
(
    set -e
    source_file="$HOME/wezterm-config/.wezterm.lua"
    target="$HOME/.wezterm.lua"
    if [ -L "$target" ] || { [ -e "$target" ] && [ ! -f "$target" ]; }; then
        echo "Check the active configuration path before copying." >&2
        exit 1
    fi
    staged=$(mktemp "$target.new-XXXXXXXX")
    trap 'rm -f "$staged"' EXIT
    cp "$source_file" "$staged"
    keys=$(wezterm --config-file "$staged" show-keys --lua)
    if ! printf '%s\n' "$keys" | grep '^[[:space:]]*wezterm_commands[[:space:]]*=' >/dev/null; then
        echo "Check the shared config and installed private profile before installing." >&2
        exit 1
    fi
    if [ -f "$target" ]; then
        backup=$(mktemp "$target.backup-XXXXXXXX")
        cp -p "$target" "$backup"
    fi
    mv "$staged" "$target"
)
```

## Optional private profile

The [public example](../wezterm.local.lua) is tracked and has every override
commented out. Make personal edits in the installed copy beside the active
`.wezterm.lua`. The examples below create that copy only if it is missing.
If you already have a trusted profile there, keep it.

Windows / PowerShell:

```powershell
$profilePath = Join-Path $HOME 'wezterm.local.lua'
if (-not (Test-Path -LiteralPath $profilePath)) {
    [IO.File]::Copy((Join-Path $HOME 'wezterm-config\wezterm.local.lua'), $profilePath)
}
```

Linux / macOS:

```sh
if [ ! -e "$HOME/wezterm.local.lua" ] && [ ! -L "$HOME/wezterm.local.lua" ]; then
    cp -n "$HOME/wezterm-config/wezterm.local.lua" "$HOME/wezterm.local.lua"
fi
```

Use the exact filename `wezterm.local.lua`. The file must return a function
that edits `config` in place. Lua source with a UTF-8 BOM is supported.
The first two arguments are `config` and `wezterm`.
Optional arguments let you [configure APP shortcuts](INPUT.md#configure-app-extensions)
and [remap the toggle or prefix](INPUT.md#remap-the-toggle-or-prefix).
Only the adjacent profile loads. The checkout reads its public example,
and ignored `wezterm.local.*.lua` variants stay inactive.

[Reload](../README.md#reload-configuration) after creating the file. WezTerm
watches subsequent edits. A missing profile is optional. Check any read,
syntax, return-type or runtime errors before proceeding.

### Add a launch profile

A launch profile is one item in `config.launch_menu`. For a working example,
add this block **inside the existing function** in your installed
`wezterm.local.lua`. It opens your default local shell in your home directory
and works on Linux, macOS, and Windows.

```lua
table.insert(config.launch_menu, {
  label = 'Home shell',
  domain = { DomainName = 'local' },
  cwd = wezterm.home_dir,
})
```

`label` is the name you search for. `domain` selects where the program runs,
and `cwd` sets its starting directory. To launch a particular program, add
an `args` list with the executable first and each argument in its own string.

After reloading the config, press `Ctrl+Shift+F12` to enter WEZ, then
`Ctrl+Shift+T` (`Cmd+T` on macOS). Type **Home shell** and press Enter.
If the entry is missing, [check which config WezTerm loaded](#the-appearance-or-private-menu-did-not-change).

## Validate and start

Check the installed home-directory config explicitly:

Windows / PowerShell:

```powershell
wezterm --config-file "$HOME\.wezterm.lua" show-keys --lua
wezterm --config-file "$HOME\.wezterm.lua" ls-fonts
wezterm --config-file "$HOME\.wezterm.lua" start --always-new-process
```

Linux / macOS:

```sh
wezterm --config-file "$HOME/.wezterm.lua" show-keys --lua
wezterm --config-file "$HOME/.wezterm.lua" ls-fonts
wezterm --config-file "$HOME/.wezterm.lua" start --always-new-process
```

Also open WezTerm normally from your desktop/app launcher to confirm it finds the
same home-directory config. Configuration tools may fall back to defaults after
an error, so inspect diagnostics as well as the command's exit status.

Expect Catppuccin Macchiato, a bottom tab bar, and an **APP** badge with
the shared defaults. Press Ctrl+Shift+F12 to enter WEZ, then Ctrl+Shift+Space,
release, and press `p` for the launcher. Escape dismisses it. Toggle back to
APP. See [platform checks](INPUT.md#verify-on-each-machine) and the
[offline keymap](../cheatsheets/wezterm-keymap.html).

## Update the shared config

### Routine updates

Before pulling, move any private `wezterm.local.lua` from an older checkout
outside Git. That name now belongs to the public example. If you have an
installed private file too, back up both and merge settings manually.
Preserve any edits to the installed shared file before replacing it.

**Windows / PowerShell**

```powershell
git -C "$HOME\wezterm-config" pull --ff-only
if ($LASTEXITCODE -ne 0) { throw 'Update failed.' }
```

**Linux / macOS**

```sh
git -C "$HOME/wezterm-config" pull --ff-only
```

After a successful pull, repeat the install block for
[Windows](#install-on-windows) or [Linux and macOS](#install-on-linux-or-macos),
skipping the clone. Only the shared file needs updating. Then
[reload](../README.md#reload-configuration) and [validate](#validate-and-start)
the installed configuration with your private settings.

## Troubleshooting

| Symptom | Likely cause | What to check |
| --- | --- | --- |
| Reload or new tab sends input to the shell | The window is in APP | Press `Ctrl+Shift+F12` if the badge says APP, then retry in WEZ. [Reload steps](../README.md#reload-configuration) |
| Updated settings or profiles are missing | The checkout and active files differ | Check `wezterm.config_file` and `wezterm.config_dir` in the debug overlay. [File locations](#the-appearance-or-private-menu-did-not-change) |
| The picker shows only **Default shell** | The final launch menu is empty | [Add a profile](#add-a-launch-profile) or check its platform and tool availability checks. |
| The command palette forgets previous choices | WezTerm cannot save its history | Check for `Error while saving recents` and [restore the history folder](INPUT.md#restore-palette-history). |
| Escape leaves a rename prompt open | The prompt contains text | Press `Ctrl+C` to cancel or Enter to apply the title. |
| The mode badge is missing and shortcuts revert to defaults | WezTerm may have rejected the config | [Validate the active file](#validate-and-start). Check for both `wezterm` and `wezterm_commands` under `key_tables` in the output. |

### WezTerm command not found

Reopen your terminal after installation, or use the actual executable's full
path. Common application locations are:

Windows / PowerShell (adjust if installed elsewhere):

```powershell
& "$env:ProgramFiles\WezTerm\wezterm.exe" --version
```

macOS (a normal application-folder install):

```sh
/Applications/WezTerm.app/Contents/MacOS/wezterm --version
```

Use that full path in place of `wezterm` in the other commands. On Linux, use
your installed package's executable or the downloaded AppImage's actual path.

### The appearance or private menu did not change

1. Confirm the active filenames and locations from the table below.
2. Check that you copied the shared config after pulling. Edits in the checkout
   do not automatically change the installed home-directory copy.
3. Try an explicit `--config-file` command from [validation](#validate-and-start).
4. If the explicit config works but normal startup differs, inspect your other
   config files and launch arguments. WezTerm also searches locations such as
   `$XDG_CONFIG_HOME/wezterm/wezterm.lua` and `~/.config/wezterm/wezterm.lua` on
   Unix. See the official [search order](https://wezterm.org/config/files.html).
5. Toggle WEZ and open the debug overlay (`Ctrl+Shift+l`), then inspect
   `wezterm.config_file` and `wezterm.config_dir` to find the loaded file and the
   directory used for `wezterm.local.lua`. This is also useful with symlinks.
6. Reload after creating a new local file, and check errors or the file's platform
   and availability guards if a profile is still absent.

| Role | Windows | Linux / macOS |
| --- | --- | --- |
| Git checkout | `%USERPROFILE%\wezterm-config\` | `~/wezterm-config/` |
| Active shared config | `%USERPROFILE%\.wezterm.lua` | `~/.wezterm.lua` |
| Active private profile | `%USERPROFILE%\wezterm.local.lua` | `~/wezterm.local.lua` |

### A shell or window effect is unavailable

Keep `default_prog` unset unless the selected executable is installed on that
machine. A Windows-only profile cannot initialize Windows tools on Linux/macOS.
Window transparency, blur, and decorations depend on the OS/compositor; use
`window_background_opacity = 1.0` locally if needed. Starting a GUI requires a
graphical session; `show-keys` can still inspect configuration without opening
a window.

### A key is consumed or the badge is unexpected

Check the APP/WEZ badge and Zellij's Normal/Locked indicator independently.
A keyboard's F12 position may require Fn. Check OS shortcuts if the toggle
has no effect. The [public example](../wezterm.local.lua) shows how to
change the chord.

If a shortcut reaches the wrong program, inspect global `config.keys` entries
and the [WEZ table](INPUT.md#custom-shortcuts). For example, a disabled APP
paste shortcut can arrive as `^V`. Check `app_shortcuts.enabled` and
`app_shortcuts.paste`, then recheck `show-keys --lua` for conflicting
bindings. See [clipboard behavior](INPUT.md#clipboard).
