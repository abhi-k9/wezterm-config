# WezTerm configuration

Use your usual shell on Windows, Linux or macOS. The bottom tab bar shows
**APP** while you type. Press **Ctrl+Shift+F12** to switch to **WEZ** for
WezTerm shortcuts, then press it again to return to APP. Zellij and Neovim
are optional.

[Install with Git or a ZIP](docs/SETUP.md) · [Update](docs/setup/UPDATE.md) · [Shortcut reference](docs/INPUT.md) · [Troubleshoot](docs/setup/TROUBLESHOOTING.md) · [Offline cheatsheets](cheatsheets/README.md)

## First five minutes

[Install the configuration](docs/SETUP.md) first. Try these checks in a
new window with the default shortcuts. To tick boxes as you go, open the
[offline Workflows sheet](cheatsheets/README.md#open-the-sheets) in a browser.

- [ ] Find **APP** on the bottom tab bar. If it’s missing, [check which file loaded](docs/setup/TROUBLESHOOTING.md#find-the-active-file).
- [ ] Press **Ctrl+Shift+F12**. The badge changes to **WEZ**.
- [ ] Press **Ctrl+Shift+T**. The profile picker opens. Press **Escape** to
  dismiss it and check that the tab count stayed the same.
- [ ] Press **Ctrl+Shift+F12** again. The badge returns to **APP**.

| I want to… | Start here |
| --- | --- |
| Find a shortcut | In WEZ, press **Ctrl+Shift+P** (**Cmd+Shift+P** on macOS), then choose **Show WEZ shortcuts**. Type to filter. **Escape** closes help. |
| Copy or paste | Copy a selection with **Ctrl+Shift+C**. Paste with **Ctrl+Shift+V**. On macOS use **Cmd+C** or **Cmd+V**. [Clipboard tips](docs/input/TERMINAL.md#clipboard) |
| Open a tab | In WEZ, **Ctrl+Shift+T** (**Cmd+T** on macOS) opens the profile picker. For the default shell, press **Ctrl+Shift+Space**, release, then **c**. [Tabs and workspaces](docs/input/TABS.md) |
| [Switch tabs by name](docs/input/TABS.md#switch-tabs-by-name) | In WEZ, press **Shift+Tab**, type part of the title or folder name and press **Enter**. |
| [Hide or show the bottom tab bar](docs/input/TABS.md#hide-or-show-the-bottom-tab-bar) | In WEZ, press **Ctrl+Shift+B**. The mode moves to the window title. Press the shortcut again to bring back the tabs. |
| Split a pane or change focus | Use the [WEZ prefix commands](docs/INPUT.md#prefix-commands). |
| Find earlier output | [Search and scroll](docs/input/TERMINAL.md#find-earlier-output) in the pane that produced it. |
| Use Zellij and Neovim | [Choose which program receives a key](docs/INPUT.md#using-zellij-and-neovim). |
| Finish work | [Save, detach or close](docs/input/TABS.md#closing-and-persistence) at the right level. |

## Reload configuration

WezTerm watches the installed files for edits. After [downloading an update](docs/setup/UPDATE.md),
[install the updated shared file](docs/setup/APPLY.md) before reloading.

- [ ] If the badge says **APP**, press **Ctrl+Shift+F12**. Wait for **WEZ**.
- [ ] Press **Ctrl+Shift+R** (**Cmd+R** on macOS). The window returns to
  **APP** and your tabs and programs stay open. A hidden bar stays hidden.
- [ ] Try the setting you changed. If it has no effect or a warning appears,
  [check the loaded configuration](docs/setup/TROUBLESHOOTING.md#the-keymap-check-failed).

## Personal settings

Keep your [private profile](docs/setup/PROFILE.md) beside the installed
`.wezterm.lua`. The repository's [wezterm.local.lua](wezterm.local.lua) is
a public example. You can [add launch profiles](docs/setup/PROFILE.md#add-a-launch-profile)
and [customize shortcuts](docs/input/CUSTOMIZE.md) without editing the shared file.
For a more readable display, try [higher contrast](docs/setup/PROFILE.md#use-higher-contrast).

To undo changes, [roll back or uninstall](docs/setup/UNINSTALL.md).
[Cleaning up old files](docs/setup/CLEANUP.md) is optional.

## Developer quick start

[Try the checkout in a separate window](docs/DEVELOPMENT.md), trace how
the config loads and [run the checks](docs/DEVELOPMENT.md#run-the-checks).
