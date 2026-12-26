# Customize keyboard shortcuts

[Shortcut reference](../INPUT.md) · [Private profile](../setup/PROFILE.md) · [Troubleshooting](../setup/TROUBLESHOOTING.md)

Edit the [installed `wezterm.local.lua`](../setup/PROFILE.md). Keep a
single function and preserve your existing settings and launch entries.
Add the optional third and fourth arguments to the first line as needed.
For example, this profile keeps host copy and passes the paste shortcut
through to the application in APP.

```lua
return function(config, wezterm, app_shortcuts, bindings)
  app_shortcuts.paste = false
end
```

Two-argument profiles still work. `app_shortcuts` and `bindings` are
arguments supplied by this project. Assigning `config.app_shortcuts` or
`config.bindings` would create unknown WezTerm settings.

## Configure APP extensions

All three switches default to `true`. Add the settings you want inside
the existing function.

| Setting | Effect in APP |
| --- | --- |
| `app_shortcuts.copy = false` | Release the host copy shortcut. |
| `app_shortcuts.paste = false` | Release the host paste shortcut. |
| `app_shortcuts.enabled = false` | Release both. Only fullscreen and the mode toggle remain in the shared defaults. |

The switches also cover **Cmd+C** and **Cmd+V** on macOS. WEZ retains both
shortcuts. Explicit global bindings you add take precedence over the generated
APP bindings, even if WezTerm normalizes two key spellings to the same
shortcut. Turning off an extension leaves your own bindings intact.
Misspelled option names and non-boolean values produce errors.

## Remap the toggle or prefix

This example moves the toggle to **Ctrl+Shift+F11** and the WEZ prefix to
**Ctrl+Alt+Space**. Use either line independently.

```lua
bindings.toggle.key = 'F11'
bindings.prefix.mods = 'CTRL|ALT'
```

Change `key` or `mods` in place to preserve the action. The prefix key
is a literal space (`' '`).

## Remap the tab bar shortcut

This line changes the [bottom tab bar shortcut](TABS.md#hide-or-show-the-bottom-tab-bar)
from **Ctrl+Shift+B** to **Ctrl+Shift+G** in WEZ. Add it inside your profile function.

```lua
bindings.tab_bar.key = 'G'
```

## Custom shortcuts

| Where to add a binding | When it takes effect |
| --- | --- |
| `config.key_tables.wezterm` | In WEZ. Recommended for terminal controls. |
| `config.key_tables.wezterm_commands` | After the WEZ prefix. Choose an unused [command key](../INPUT.md#prefix-commands). |
| `config.keys` | Globally, including APP. A matching active table can take priority. |

**Show WEZ shortcuts** and the **CMD** hints use the keys and modifiers
of the shared bindings after your profile runs. Edit a binding in place
to keep its label in sync. The reference describes the shared actions.
It cannot detect new, replaced or removed bindings or changes to actions.

The [public example](../../wezterm.local.lua) includes an optional WEZ
shortcut that asks you to type `clear` before erasing scrollback. That
confirmation protects only the new shortcut. The built-in **Clear scrollback**
palette command still runs immediately.

Keep `config.leader` unset. WezTerm checks a native leader before key tables,
so it could intercept application input even in APP. The shared file rejects
a leader or `disable_default_key_bindings = false`. Remove either legacy
override if an upgrade reports an error.

## Verify your changes

Save one change at a time. Use the checks that match your edit.

- [ ] Run `wezterm show-keys --lua` on the host. Look for your binding
  in the intended table and check for errors. A disabled APP binding
  should disappear from global `keys` but remain in the `wezterm` table.
- [ ] [Reload](../../README.md#reload-configuration) or open a fresh window.
  Expect **APP** with no errors. If the toggle changed, use the new key
  once the file has reloaded.
- [ ] **Remapped toggle** — press the new chord twice. For the example,
  **Ctrl+Shift+F11** takes the badge from **APP** to **WEZ** and back.
- [ ] **Remapped prefix** — in WEZ, press the new chord, release it and
  press `p` within two seconds. The launcher opens. **Escape** dismisses it.
- [ ] **Tab bar** — in WEZ, press the new shortcut twice. The bar and
  badge disappear and then return with **WEZ** still active.
- [ ] **Clipboard settings** — [test with harmless text](TERMINAL.md#clipboard).
  In APP, only enabled host shortcuts should act. An application may
  handle a released key itself. Both shortcuts should still work in WEZ.
- [ ] **Custom shortcut** — try it in its intended mode. For the example
  that clears scrollback, cancel the prompt with **Ctrl+C**. Earlier
  output should still be available.

If the result differs, [check which file loaded](../setup/TROUBLESHOOTING.md#find-the-active-file)
and undo just your last edit before retrying.
