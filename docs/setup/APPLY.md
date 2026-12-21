# Install or replace the shared file

[First install](../SETUP.md) · [Update](UPDATE.md) · [Troubleshoot](TROUBLESHOOTING.md)

After cloning or pulling, choose [Bash, Zsh or Fish](#bash-zsh-or-fish),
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

After `Installed` appears, [verify the result](#verify-the-result).
If the check fails, [review the diagnostics](TROUBLESHOOTING.md#the-keymap-check-failed).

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

After `Installed` appears, [verify the result](#verify-the-result).
If the check fails, [review the diagnostics](TROUBLESHOOTING.md#the-keymap-check-failed).

## Command Prompt

Run each line separately in the same `cmd.exe` window. Stop if a command
fails. We recommend [PowerShell](#powershell) for automatic checks.

**Check the destination.** Look for the exact name `.wezterm.lua`.
It should be an ordinary file or absent. Stop for `<DIR>`, `<SYMLINK>`
or `<JUNCTION>`. On a fresh install, `File Not Found` is expected.

```bat
dir /a "%USERPROFILE%\.wezterm.lua*"
```

**Test a temporary copy.** If the copy asks to overwrite anything, answer
`N` and start this step again with a new ID.

```bat
set "WZ_ID=%RANDOM%-%RANDOM%"
copy /-Y "%USERPROFILE%\wezterm-config\.wezterm.lua" "%USERPROFILE%\.wezterm.lua.new-%WZ_ID%"
wezterm --config-file "%USERPROFILE%\.wezterm.lua.new-%WZ_ID%" show-keys --lua
```

Look for `wezterm_commands = {` under `key_tables`. If it's missing or
WezTerm reports a config error, [stop and check the profile](TROUBLESHOOTING.md#the-keymap-check-failed).

**Back up the current file** if it exists. On first install without a
previous file, skip to the move command. Otherwise, check for one file
copied and save the backup name. If prompted to overwrite, answer `N`
and stop.

```bat
copy /-Y "%USERPROFILE%\.wezterm.lua" "%USERPROFILE%\.wezterm.lua.backup-%WZ_ID%"
echo Saved backup "%USERPROFILE%\.wezterm.lua.backup-%WZ_ID%"
```

**Install the tested copy.** If there was a previous file, confirm the
backup succeeded before answering `Y` to replace `.wezterm.lua`.

```bat
move /-Y "%USERPROFILE%\.wezterm.lua.new-%WZ_ID%" "%USERPROFILE%\.wezterm.lua"
```

## Verify the result

1. On first install, open WezTerm normally from the desktop. After an
   update, [reload the current window](../../README.md#reload-configuration).
2. With the shared defaults, look for Catppuccin Macchiato and **APP** on
   the bottom tab bar. Press **Ctrl+Shift+F12** to switch to **WEZ**.
3. Press **Ctrl+Shift+Space**, release it, then press **p**. The launcher
   should open. Check your profiles, press **Escape** and toggle back to APP.

If the badge is missing, [check the active file](TROUBLESHOOTING.md#find-the-active-file).
Otherwise you're ready to [customize the private profile](PROFILE.md)
or try the [offline keymap](../../cheatsheets/wezterm-keymap.html).
