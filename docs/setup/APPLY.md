# Install or replace the shared file

[First install](../SETUP.md) · [Update](UPDATE.md) · [Troubleshoot](TROUBLESHOOTING.md)

With the [source folder](../SETUP.md#2-get-the-files) in place, choose [Bash, Zsh or Fish](#bash-zsh-or-fish),
[PowerShell](#powershell) or [Command Prompt](#command-prompt). Run just
that section, then [verify the result](#verify-the-result).

These steps test a temporary copy beside your installed
`wezterm.local.lua` so WezTerm sees your private settings. WezTerm can
fall back to defaults and still exit successfully. The check looks for
this configuration's `wezterm_commands` table.

Use these commands for a regular home-directory file. For links or custom
paths, [find the active file](TROUBLESHOOTING.md#find-the-active-file) first.
Save any backup name shown so you can [roll back](UNINSTALL.md).

## Bash, Zsh or Fish

On Linux or macOS, paste the entire block, including the final quote.
It runs in `sh` so all three shells use the same checks.

```sh
sh -eu -c '
target="$HOME/.wezterm.lua"
if [ -L "$target" ] || { [ -e "$target" ] && [ ! -f "$target" ]; }; then
    echo "Check the active configuration path before copying." >&2
    exit 1
fi
staged=$(mktemp "$target.new-XXXXXXXX")
cleanup() { rm -f "$staged"; }
trap cleanup EXIT
cp "$HOME/wezterm-config/.wezterm.lua" "$staged"
keys=$(wezterm --config-file "$staged" show-keys --lua)
if ! printf "%s\n" "$keys" | grep "^[[:space:]]*wezterm_commands[[:space:]]*=" >/dev/null; then
    echo "Check the shared config and installed private profile." >&2
    exit 1
fi
if [ -f "$target" ]; then
    backup=$(mktemp "$target.backup-XXXXXXXX")
    cp -p "$target" "$backup"
    echo "Saved backup $backup"
fi
mv "$staged" "$target"
echo "Installed $target"
'
```

- [ ] If a file existed, **Saved backup** gives the path to keep. A first
  install with no previous file skips that message.
- [ ] **Installed** shows the path to `.wezterm.lua` in your home directory.
  If it never appears, [check the first error](TROUBLESHOOTING.md#the-keymap-check-failed).
- [ ] Compare the files below. Matching files produce **no output**.
  If you see a difference or an error, stop and check the paths. Otherwise,
  [verify the result](#verify-the-result).

```sh
cmp "$HOME/wezterm-config/.wezterm.lua" "$HOME/.wezterm.lua"
```

## PowerShell

Paste the entire block in Windows PowerShell or PowerShell 7.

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
            throw 'Check the shared config and installed private profile.'
        }
        if ($exists) {
            $backup = "$target.backup-$([guid]::NewGuid())"
            [IO.File]::Replace($staged, $target, $backup)
            Write-Output "Saved backup $backup"
        } else {
            [IO.File]::Move($staged, $target)
        }
        Write-Output "Installed $target"
    } finally {
        [IO.File]::Delete($staged)
    }
}
```

- [ ] If a file existed, **Saved backup** gives the path to keep. A first
  install with no previous file skips that message.
- [ ] **Installed** shows the path to `.wezterm.lua` in your home directory.
  If it never appears, [check the first error](TROUBLESHOOTING.md#the-keymap-check-failed).
- [ ] Compare the files below. Expect **True**. On **False** or an error,
  stop and check the paths. Otherwise, [verify the result](#verify-the-result).

```powershell
& {
    $ErrorActionPreference = 'Stop'
    $source = Get-FileHash -LiteralPath "$HOME/wezterm-config/.wezterm.lua"
    $installed = Get-FileHash -LiteralPath "$HOME/.wezterm.lua"
    $source.Hash -eq $installed.Hash
}
```

## Command Prompt

Run each line separately in the same `cmd.exe` window. Stop if a command
fails. We recommend [PowerShell](#powershell) for automatic checks.

- [ ] **Check the destination.** The exact name `.wezterm.lua` should
  be an ordinary file or absent. Stop for `<DIR>`, `<SYMLINK>` or
  `<JUNCTION>`. On a fresh install, `File Not Found` is expected.

```bat
dir /a "%USERPROFILE%\.wezterm.lua*"
```

- [ ] **Create a temporary copy.** The `set` command is silent. Expect
  one file copied. If asked to overwrite anything, answer `N` and repeat
  both lines to get a new ID.

```bat
set "WZ_ID=%RANDOM%-%RANDOM%"
copy /-Y "%USERPROFILE%\wezterm-config\.wezterm.lua" "%USERPROFILE%\.wezterm.lua.new-%WZ_ID%"
```

- [ ] **Test that copy.** Look for `wezterm = {` and `wezterm_commands = {`
  under `key_tables`. If either is missing or you see an error,
  [stop and check the profile](TROUBLESHOOTING.md#the-keymap-check-failed).

```bat
wezterm --config-file "%USERPROFILE%\.wezterm.lua.new-%WZ_ID%" show-keys --lua
```

- [ ] **Back up an existing file.** Skip this block if there was no
  `.wezterm.lua`. Expect one file copied. The second line lists the exact
  backup filename to save. If prompted to overwrite, answer `N` and stop.

```bat
copy /-Y "%USERPROFILE%\.wezterm.lua" "%USERPROFILE%\.wezterm.lua.backup-%WZ_ID%"
dir /a /b "%USERPROFILE%\.wezterm.lua.backup-%WZ_ID%"
```

- [ ] **Install the tested copy.** Answer `Y` to replace a previous file
  only after verifying its backup. Expect one file moved.

```bat
move /-Y "%USERPROFILE%\.wezterm.lua.new-%WZ_ID%" "%USERPROFILE%\.wezterm.lua"
```

- [ ] **Compare the files.** Expect `FC: no differences encountered` or its
  localized equivalent. If the files differ, check the paths before continuing.

```bat
fc /b "%USERPROFILE%\wezterm-config\.wezterm.lua" "%USERPROFILE%\.wezterm.lua"
```

## Verify the result

These checks use the shared shortcuts. Substitute any keys you remapped.

- [ ] Open WezTerm normally from the desktop or [reload after an update](../../README.md#reload-configuration).
  Expect no configuration warnings and **APP** on the bar or in the window
  title. The default theme is Catppuccin Macchiato.
- [ ] Press **Ctrl+Shift+F12**. The badge changes to **WEZ**. If F12 is
  a media key, hold **Fn** too.
- [ ] Press **Ctrl+Shift+Space**, release, then press **p** within two
  seconds. The launcher opens with your profiles and tabs. If you miss
  the timeout, repeat the entire sequence.
- [ ] Press **Escape**. The launcher closes without opening another tab.
  Press **Ctrl+Shift+F12** again. The badge returns to **APP**.

If a check fails, [confirm the active file](TROUBLESHOOTING.md#find-the-active-file)
before changing shortcuts. Once the checks pass, try a [private profile](PROFILE.md)
or the [offline keymap](../../cheatsheets/wezterm-keymap.html).
