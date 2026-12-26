# Clipboard, search and shell editing

[Shortcuts](../INPUT.md) · [Clipboard](#clipboard) · [Scroll and search](#find-earlier-output) · [Keyboard selection](#keyboard-selection) · [Shell editing](#editing-a-command-line)

## Clipboard

For a safe test, run `echo sample-42` at a shell prompt. Use an empty
scratch document for the first paste so you can check the contents safely.

- [ ] Drag over the output. Only `sample-42` should be highlighted. Hold
  **Shift** while dragging if Zellij or Neovim captures the mouse.
- [ ] Press **Ctrl+Shift+C** (**Cmd+C** on macOS). Paste into the scratch
  document. Expect exactly `sample-42` with no prompt or pane borders.
- [ ] Focus a blank prompt in WezTerm and press **Ctrl+Shift+V** (**Cmd+V**
  on macOS). The same text appears at the cursor. Clear it without pressing
  Enter. For Neovim, enter Insert mode before pasting.

For an inner selection, use the editor's clipboard provider or Zellij's
copy action. A WezTerm selection captures the text as drawn.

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

- [ ] In WEZ, press **Ctrl+Shift+F** (**Cmd+F** on macOS). The badge
  reads **FIND**. The search field opens with the current selection, if any.
  **Ctrl+U** empties it.
- [ ] Type a word visible in this pane. Matching text is highlighted.
  If needed, **Ctrl+R** changes the matching mode, including regular expressions.
- [ ] With multiple matches, press **Ctrl+N** and **Ctrl+P**. The active
  match moves forward and back.
- [ ] Press **Escape**. Search closes. Alternatively, **Ctrl+Shift+F12**
  closes search and returns the badge to **APP**.

### Scroll in Zellij

These keys assume [the companion config and default keymap](../INPUT.md#using-zellij-and-neovim).

- [ ] In APP, focus an inner pane with more than one page of output.
  Press **F12** if Locked. From Normal, press **Ctrl+S**. Zellij shows **Scroll**.
- [ ] Page with **Ctrl+B** and **Ctrl+F** or **PageUp** and **PageDown**.
  Only that pane’s history moves. Press `u` or `d` for half a page.
- [ ] In Scroll mode, press **Ctrl+C**. The newest output reappears
  and Zellij shows **Normal**. **Escape** or **Enter** also exit Scroll
  mode. Lock again with F12 for editor shortcuts.

## Keyboard selection

In WEZ, press **Ctrl+Shift+Space**, release it, then press `[` to enter
copy mode. The badge reads **COPY**. You can navigate output here without
editing a command.

| Task | Keys |
| --- | --- |
| Move by character or line | Arrow keys or `h`, `j`, `k`, `l` |
| Move by word | `w` forward, `b` back, `e` to the end |
| Jump within a line | `0` for start, `^` for first content, `$` for last content |
| Jump through history | `g` for oldest, `Shift+G` for newest |
| Start selecting | `v` for characters, `Shift+V` for lines, `Ctrl+V` for a block |
| Finish | `y` copies and closes. `q` closes without copying. |

To check keyboard selection, use the harmless text from the [clipboard test](#clipboard).

- [ ] Move to the first character of `sample-42`. Press `v` and move
  right to the final `2`. The highlight should cover just that text.
- [ ] Press `y`. Copy mode closes. Paste into a scratch document and
  check that you got `sample-42`. The original shell line should be unchanged.

## Editing a command line

Stay in APP at a shell prompt to edit the command itself. If you prefer Vi
keys, choose the setting for your shell.

| Shell | Enable Vi editing |
| --- | --- |
| Bash | `set -o vi` |
| Zsh | `bindkey -v` |
| Fish | `fish_vi_key_bindings` |
| PowerShell with PSReadLine | `Set-PSReadLineOption -EditMode Vi` |

### Try Vi editing in Bash or Zsh

After enabling Vi editing, type `echo red green blue` **without pressing
Enter**. Word boundaries and bindings can vary in other shells.

- [ ] Press **Escape**, then `0ww` (zero, w, w). The cursor lands on
  the `g` of `green`. Press `b` to move back to `red` and `w` to return.
- [ ] Press `dw`. The line reads `echo red blue`. Press `u` to restore
  `echo red green blue`.
- [ ] Press `0ww` again, then `d0`. Only `green blue` remains. Press `u` to undo.
- [ ] Press `0ww`, then `D`. Only `echo red` and the following space
  remain. Press `i` to resume typing or **Ctrl+C** to discard the example.

### Try plain Command Prompt

- [ ] Type `echo red green blue` without pressing Enter. **Ctrl+Left**
  moves to the start of `blue`. **Ctrl+Right** moves back to the end.
- [ ] Press **Ctrl+Left**, then **Ctrl+Home**. Only `blue` remains.
  Press **Escape** to clear the line.
- [ ] Retype the example. Press **Ctrl+Left**, then **Ctrl+End**.
  The line ends after `red green` and a space. **Escape** clears it.

The Windows launch profile uses `cmd.exe /d`, which skips
registry AutoRun hooks. For optional Vi editing with [Clink](https://chrisant996.github.io/clink/clink.html#init-file),
add `set editing-mode vi` to its `.inputrc` and run `clink inject` with
Clink on PATH.
