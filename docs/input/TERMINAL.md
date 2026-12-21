# Clipboard, search and shell editing

[Shortcuts](../INPUT.md) · [Clipboard](#clipboard) · [Scroll and search](#find-earlier-output) · [Keyboard selection](#keyboard-selection) · [Shell editing](#editing-a-command-line)

## Clipboard

- **Copy visible text.** Drag to make a WezTerm selection, then press
  **Ctrl+Shift+C** (**Cmd+C** on macOS). Hold **Shift** while dragging
  if Zellij or Neovim captures the mouse.
- **Paste from the host.** Focus the destination pane and press
  **Ctrl+Shift+V** (**Cmd+V** on macOS). In Neovim, enter Insert mode first.
- **Copy an editor selection.** Use the editor's clipboard provider or
  Zellij's copy action for an inner selection. A WezTerm selection captures
  the text as drawn, including any pane borders you select.

These host shortcuts work in APP by default. If you [disabled one](CUSTOMIZE.md#configure-app-extensions),
switch to WEZ with **Ctrl+Shift+F12** to use it. Plain **Ctrl+C** can still
interrupt a command and **Ctrl+V** can still start a Neovim block selection.
Some terminal protocols encode a forwarded **Ctrl+Shift+V** as `^V`.

For SSH or WSL, test with non-sensitive text. An application can write to
the host clipboard via OSC 52 if each layer allows it. This project leaves
Neovim's clipboard provider and Zellij settings to you.

## Find earlier output

| Where did the output appear? | Start here |
| --- | --- |
| Shell directly in WezTerm | Enter WEZ with `Ctrl+Shift+F12`. Use `Shift+PageUp` or `Shift+PageDown`. On compact Mac keyboards use `Shift+Fn+↑` or `Shift+Fn+↓`. |
| Shell inside Zellij | Focus the inner pane and use [Zellij Scroll mode](#scroll-in-zellij). |
| Neovim buffer | Use Neovim's own navigation and search. |

The scrollbar on the right follows the active **WezTerm** pane. Each pane
retains up to 10,000 lines of scrollback by default. Full-screen programs often
use the alternate screen, so their previous output may be absent from
WezTerm history. Save important logs to a file.

### Search in WezTerm

In WEZ, press **Ctrl+Shift+F** (**Cmd+F** on macOS). Search starts with
the current selection if there is one. **Ctrl+U** clears the query.

- **Ctrl+R** cycles through matching modes, including regular expressions.
- **Ctrl+N** and **Ctrl+P** jump to the next and previous matches.
- **Escape** closes search. **Ctrl+Shift+F12** closes it and returns to APP.

### Scroll in Zellij

These keys assume [the companion config and default keymap](../INPUT.md#using-zellij-and-neovim).

1. In APP, press **F12** if Zellij is Locked. From Normal, press **Ctrl+S**.
2. Page with **Ctrl+B** and **Ctrl+F** or **PageUp** and **PageDown**.
   Press `u` or `d` for half a page.
3. **Ctrl+C** goes to the bottom and returns to Normal. **Escape** or
   **Enter** also exits Scroll mode. Lock again with F12 for editor shortcuts.

## Keyboard selection

In WEZ, press **Ctrl+Shift+Space**, release it, then press `[` to enter
copy mode. You can navigate output here without editing a command.

| Task | Keys |
| --- | --- |
| Move by character or line | Arrow keys or `h`, `j`, `k`, `l` |
| Move by word | `w` forward, `b` back, `e` to the end |
| Jump within a line | `0` for start, `^` for first content, `$` for last content |
| Jump through history | `g` for oldest, `Shift+G` for newest |
| Start selecting | `v` for characters, `Shift+V` for lines, `Ctrl+V` for a block |
| Finish | `y` copies and closes. `q` closes without copying. |

## Editing a command line

Stay in APP at a shell prompt to edit the command itself. If you prefer Vi
keys, choose the setting for your shell.

| Shell | Enable Vi editing |
| --- | --- |
| Bash | `set -o vi` |
| Zsh | `bindkey -v` |
| Fish | `fish_vi_key_bindings` |
| PowerShell with PSReadLine | `Set-PSReadLineOption -EditMode Vi` |

In Bash or Zsh, type `echo red green blue` without pressing Enter.
Press **Escape**, then `0ww` to reach **green** and `dw` to delete it.
Use `u` to undo, `d0` to delete to the start, `D` to delete to the end
or `i` to resume typing. Word boundaries can vary by shell.

In **Command Prompt**, use **Ctrl+Left/Right** to move by word,
**Ctrl+Home/End** to delete toward the start or end and **Escape** to
clear the line. The Windows launch profile uses `cmd.exe /d`, which skips
registry AutoRun hooks. For optional Vi editing with [Clink](https://chrisant996.github.io/clink/clink.html#init-file),
add `set editing-mode vi` to its `.inputrc` and run `clink inject` with
Clink on PATH.
