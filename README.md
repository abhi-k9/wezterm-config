# WezTerm configuration

Use your usual shell on Windows, Linux or macOS. The bottom tab bar shows
**APP** while you type. Press **Ctrl+Shift+F12** to switch to **WEZ** for
WezTerm shortcuts, then press it again to return to APP. Zellij and Neovim
are optional.

[Install](docs/SETUP.md) · [Update](docs/setup/UPDATE.md) · [Shortcut reference](docs/INPUT.md) · [Troubleshoot](docs/setup/TROUBLESHOOTING.md) · [Offline cheatsheets](cheatsheets/README.md)

## First five minutes

| I want to… | Start here |
| --- | --- |
| Copy or paste | Copy a selection with **Ctrl+Shift+C**. Paste with **Ctrl+Shift+V**. On macOS use **Cmd+C** or **Cmd+V**. [Clipboard tips](docs/input/TERMINAL.md#clipboard) |
| Open a tab | In WEZ, **Ctrl+Shift+T** (**Cmd+T** on macOS) opens the profile picker. For the default shell, press **Ctrl+Shift+Space**, release, then **c**. [Tabs and workspaces](docs/input/TABS.md) |
| Split a pane or change focus | Use the [WEZ prefix commands](docs/INPUT.md#prefix-commands). |
| Find earlier output | [Search and scroll](docs/input/TERMINAL.md#find-earlier-output) in the pane that produced it. |
| Use Zellij and Neovim | [Choose which program receives a key](docs/INPUT.md#using-zellij-and-neovim). |
| Finish work | [Save, detach or close](docs/input/TABS.md#closing-and-persistence) at the right level. |

## Reload configuration

1. If the badge says **APP**, press **Ctrl+Shift+F12** to enter **WEZ**.
2. Press **Ctrl+Shift+R** (**Cmd+R** on macOS). The badge returns to **APP**.
   Your tabs and running programs stay open.

WezTerm watches the installed files for edits. After a Git pull,
[install the updated shared file](docs/setup/APPLY.md) before reloading.

## Personal settings

Keep your [private profile](docs/setup/PROFILE.md) beside the installed
`.wezterm.lua`. The repository's [wezterm.local.lua](wezterm.local.lua) is
a public example. You can [add launch profiles](docs/setup/PROFILE.md#add-a-launch-profile)
and [customize shortcuts](docs/input/CUSTOMIZE.md) without editing the shared file.

To undo changes, [roll back or uninstall](docs/setup/UNINSTALL.md).
[Cleaning up old files](docs/setup/CLEANUP.md) is optional.

## Developer quick start

[Try the checkout in a separate window](docs/DEVELOPMENT.md), trace how
the config loads and [run the checks](docs/DEVELOPMENT.md#run-the-checks).
