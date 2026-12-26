-- WezTerm evaluates this file on startup and reload. The builder checks
-- config fields against WezTerm's schema. Event callbacks run later in the GUI.
local wezterm = require 'wezterm'
local act = wezterm.action
local config = wezterm.config_builder()
local is_windows = wezterm.target_triple:find('windows') ~= nil
local is_macos = wezterm.target_triple:find('apple') ~= nil

-- Keep personal settings in wezterm.local.lua beside the installed file.
-- It runs after the shared defaults and before the menu and keys are finalized.

-- Fonts --------------------------------------------------------------------
-- JetBrains Mono is bundled with WezTerm. Emoji and Nerd Font symbols use
-- WezTerm's fallback fonts; installing a patched primary font is optional.
config.font = wezterm.font 'JetBrains Mono'
config.font_size = 13.0 -- Points, not pixels; each platform scales for its DPI.
config.line_height = 1.0 -- Multiplier: 1.1 adds vertical breathing room.
config.cell_width = 1.0 -- Multiplier: change carefully; wide cells affect alignment.

-- Uncomment to disable programming ligatures (such as != and ->).
-- This changes font shaping, not the underlying text copied to the clipboard.
-- config.harfbuzz_features = { 'calt=0', 'clig=0', 'liga=0' }

-- Colors and rendering -----------------------------------------------------
-- Built-in theme; try 'Catppuccin Mocha', 'Catppuccin Latte', or another name
-- from https://wezterm.org/colorschemes/index.html. The mode badge below
-- reads the selected scheme's tab colors instead of maintaining a second palette.
config.color_scheme = 'Catppuccin Macchiato'
config.window_background_opacity = 0.95 -- 0 = transparent, 1 = opaque.
-- Leave front_end unset so WezTerm chooses its renderer on each machine.

-- Frame-rate ceilings, not a demand to redraw an idle terminal constantly.
-- Increase to 120/144/240 on a high-refresh display if the extra work is useful.
config.max_fps = 60
config.animation_fps = 60

-- Unfocused splits are slightly dimmer; these are multipliers, not colors.
-- Set both to 1.0 if all panes should have the same appearance.
config.inactive_pane_hsb = { saturation = 0.8, brightness = 0.7 }

-- macOS-only effects are guarded so the shared config stays portable.
if is_macos then
  config.macos_window_background_blur = 0 -- Blur radius; 0 disables blur.
  -- Optional: make the left Option key send Alt sequences to terminal apps.
  -- This also changes how accented/special characters are entered on macOS.
  -- config.send_composed_key_when_left_alt_is_pressed = false
end

-- Window -------------------------------------------------------------------
-- Native controls make dragging, resizing, and closing predictable on each OS.
-- 'RESIZE' alone hides the title bar for a minimal look; window managers may
-- handle decorations differently. FULLSCREEN behavior is OS-controlled.
config.window_decorations = 'TITLE|RESIZE'
config.initial_cols = 120 -- Initial size of a new window in terminal cells.
config.initial_rows = 32 -- Existing windows are not resized on config reload.
config.window_padding = { left = 10, right = 10, top = 8, bottom = 8 } -- Pixels.

-- false keeps the outer window size when changing font size, so the number of
-- rows/columns changes instead. true tries to preserve the terminal grid.
config.adjust_window_size_when_changing_font_size = false
config.hide_mouse_cursor_when_typing = true

-- Tabs ---------------------------------------------------------------------
config.enable_tab_bar = true
config.hide_tab_bar_if_only_one_tab = false
config.tab_bar_at_bottom = true
config.use_fancy_tab_bar = false -- Retro bar with the APP/WEZ badge.
config.show_new_tab_button_in_tab_bar = true
config.tab_max_width = 24 -- Maximum title width in cells for the retro tab bar.
-- Direct shortcuts use positions 1..8 and 9 for the last tab. While waiting
-- for a prefix command, the formatter shows the corresponding 0..9 indices.
-- Split indices keep their original numbering.
config.tab_and_split_indices_are_zero_based = true

-- Cursor, scrollback, and bell ----------------------------------------------
config.default_cursor_style = 'SteadyBlock' -- Also: BlinkingBlock/SteadyBar/BlinkingBar.
config.cursor_blink_rate = 500 -- Milliseconds; only relevant for blinking styles.
-- Terminal apps can request their own cursor style, overriding this default.
config.scrollback_lines = 10000 -- History retained per pane; more uses more RAM.
-- WezTerm hides the scrollbar by default. Show it at the window's right edge;
-- it uses the existing right padding and tracks the active pane's scrollback.
-- Set false locally for a minimal view. In WEZ mode, Shift+PageUp/PageDown
-- scroll this outer history. Use Zellij scroll mode for inner pane history.
config.enable_scroll_bar = true
config.scroll_to_bottom_on_input = true -- Typing returns a scrolled pane to the prompt.
config.audible_bell = 'Disabled' -- Silence BEL; enable with 'SystemBeep'.
-- Optional visual alternative (flash the cursor background on BEL):
-- config.visual_bell = { fade_in_duration_ms = 75, fade_out_duration_ms = 150 }

-- Closing ------------------------------------------------------------------
-- Keep a failed process's pane visible so its diagnostic output can be read.
-- Alternatives: 'Close' always closes; 'Hold' always retains the pane.
config.exit_behavior = 'CloseOnCleanExit'
config.window_close_confirmation = 'AlwaysPrompt'
-- Even an idle shell can have scrollback worth keeping. Apply the native
-- close prompt to live panes, tabs, and windows regardless of process name.
config.skip_close_confirmation_for_processes_named = {}

-- Shells and launch menu ---------------------------------------------------
-- Leave default_prog and default_cwd unset so WezTerm can use the native
-- shell and inherit the active directory. The local example shows overrides.
config.launch_menu = {}
if is_windows then
  -- Windows-provided choices only. /d avoids cmd's registry AutoRun hooks;
  -- /k keeps it open. These are menu choices, not the default for every OS.
  config.launch_menu = {
    { label = 'Command Prompt', args = { 'cmd.exe', '/d', '/k' } },
    { label = 'Windows PowerShell', args = { 'powershell.exe', '-NoLogo' } },
  }
end
-- Both the WEZ new-tab shortcut and the palette's "Open launch profile" use
-- this picker. It reads the final launch_menu when opened and spawns the
-- selected entry in a new tab. Escape dismisses it before anything starts.
local function open_launch_profile()
  return act.ShowLauncherArgs { flags = 'FUZZY|LAUNCH_MENU_ITEMS' }
end

-- Tab names ----------------------------------------------------------------
-- Titles and OSC 7 directories can come from applications. Both the retro bar
-- and InputSelector interpret escape sequences. Only pass single-line text.
local function plain_text(text)
  return (text:gsub('%c', ' '):gsub('\194[\128-\159]', ' '))
end

local function file_path(cwd)
  return cwd and cwd.scheme == 'file' and cwd.file_path or nil
end

-- Share names between the bar's snapshots and the live tab selector. Never
-- set a mux title automatically: an empty title must keep following the pane.
local function tab_name(manual, title, path)
  if manual ~= '' then return plain_text(manual) end
  title = plain_text(title)
  if path then
    local folder = path:match('([^/\\]+)[/\\]*$')
    if folder and not folder:match('^%a:$') then
      folder = plain_text(folder)
      if title == '' then return folder end
      -- Match a directory component, not a substring like "sh" in "bash".
      if title ~= folder and not title:find('/' .. folder, 1, true)
          and not title:find('\\' .. folder, 1, true) and not title:find(folder .. ' ', 1, true) then
        return folder .. ' · ' .. title
      end
    end
  end
  return title
end

local function switch_tab_by_name()
  return act.EmitEvent 'switch-tab-by-name'
end

wezterm.on('switch-tab-by-name', function(window, pane)
  local choices = {}
  for position, tab in ipairs(window:mux_window():tabs()) do
    local active = tab:active_pane()
    if active then
      local manual = tab:get_title()
      local cwd = manual == '' and active:get_current_working_dir() or nil
      local name = tab_name(manual, active:get_title(), file_path(cwd))
      table.insert(choices, { id = tostring(tab:tab_id()), label = position .. ': ' .. name })
    end
  end
  if #choices == 0 then return end
  window:perform_action(act.InputSelector {
    title = 'Switch tab by name', choices = choices, fuzzy = true,
    fuzzy_description = 'Switch tab > ',
    action = act.EmitEvent 'activate-selected-tab',
  }, pane)
end)

wezterm.on('activate-selected-tab', function(window, _, id)
  if not id then return end
  -- Positions can change while the selector is open. Only activate the
  -- original tab, and only if it still belongs to this window.
  for _, tab in ipairs(window:mux_window():tabs()) do
    if tostring(tab:tab_id()) == id then
      tab:activate()
      return
    end
  end
end)

-- Input routing: WezTerm -> Zellij -> Neovim --------------------------------
-- APP is the default in each window and after a config reload. Fullscreen and
-- the mode toggle are always reserved. Optional clipboard shortcuts below also
-- work in APP. Other input follows the normal terminal path to the application
-- (subject to OS/terminal encoding).
-- Never set a native config.leader: it is checked BEFORE key tables and would
-- intercept Escape or another prefix even in APP mode.
config.disable_default_key_bindings = true
config.status_update_interval = 200 -- Milliseconds; poll mode, reuse cached badge text.

-- APP shortcut extensions --------------------------------------------------
-- These are ordinary Lua options, not WezTerm config fields. Edit true/false
-- here, or accept a third argument in the installed local function and set
-- app_shortcuts.enabled/copy/paste there. Existing two-argument profiles work.
local app_shortcut_defaults = {
  -- Master switch: false leaves only fullscreen and the mode toggle in APP.
  -- WEZ keeps its clipboard shortcuts regardless of these three options.
  enabled = true,
  -- Ctrl+Shift+c (also Cmd+c on macOS) copies a WezTerm selection to the host
  -- clipboard. Select text first; this does not yank a Neovim buffer selection.
  -- Plain Ctrl+c still reaches the application to interrupt a command.
  copy = true,
  -- Ctrl+Shift+v (also Cmd+v on macOS) pastes the host clipboard into the focused
  -- terminal/Zellij pane without changing modes. Plain Ctrl+v remains an app key.
  paste = true,
}

-- Help groups hold references to the actual keys. Keep this metadata out of
-- WezTerm's binding schema and resolve labels after private edits.
local groups = {}
local function key(key_name, mods, action, group)
  local binding = { key = key_name, mods = mods, action = action }
  if group then
    groups[group] = groups[group] or {}
    table.insert(groups[group], binding)
  end
  return binding
end

-- Both modes use the same host clipboard actions. Each caller supplies its
-- own binding list so the local APP switches can be applied independently.
local function add_clipboard_bindings(keys, enable_copy, enable_paste, show_help)
  if enable_copy then
    table.insert(keys, key('C', 'CTRL|SHIFT', act.CopyTo 'Clipboard', show_help and 'clipboard'))
    if is_macos then
      table.insert(keys, key('c', 'SUPER', act.CopyTo 'Clipboard', show_help and 'mac_clipboard'))
    end
  end
  if enable_paste then
    table.insert(keys, key('V', 'CTRL|SHIFT', act.PasteFrom 'Clipboard', show_help and 'clipboard'))
    if is_macos then
      table.insert(keys, key('v', 'SUPER', act.PasteFrom 'Clipboard', show_help and 'mac_clipboard'))
    end
  end
end

-- APP is represented by an empty key-table stack. Entering WEZ pushes a
-- persistent table onto the current window's stack. Named tables fall
-- through to the global fullscreen, toggle, and enabled APP clipboard shortcuts.
-- Clearing the stack also exits a pending command prefix. CopyMode Close is
-- harmless outside the copy/search UI and releases that UI when returning APP.
local function activate_wez(window, pane)
  window:perform_action(act.ActivateKeyTable {
    name = 'wezterm', one_shot = false, until_unknown = false,
    prevent_fallback = false,
  }, pane)
end

wezterm.on('toggle-input-mode', function(window, pane)
  if window:active_key_table() then
    window:perform_action(act.Multiple {
      act.CopyMode 'Close',
      act.ClearKeyTableStack,
    }, pane)
  else
    activate_wez(window, pane)
  end
end)

-- The retro bar and its badge share one window setting. Keep other overrides.
wezterm.on('toggle-tab-bar', function(window, pane)
  local overrides = window:get_config_overrides() or {}
  overrides.enable_tab_bar = not window:effective_config().enable_tab_bar
  window:set_config_overrides(overrides)
  -- WezTerm 20240203 clears the key stack when applying overrides. Stay in
  -- WEZ so the same shortcut works again while the badge is hidden.
  if not window:active_key_table() then
    activate_wez(window, pane)
  end
end)

-- Give private profiles references to the actual bindings. A profile can edit
-- the key and modifiers by name, even if it also inserts other shortcuts.
local bindings = {
  toggle = key('F12', 'CTRL|SHIFT', act.EmitEvent 'toggle-input-mode'),
  tab_bar = key('B', 'CTRL|SHIFT', act.EmitEvent 'toggle-tab-bar'),
  -- A literal space matches the mapped character across keyboard backends.
  prefix = key(' ', 'CTRL|SHIFT', act.ActivateKeyTable {
    -- one_shot consumes one command. Allow modifier presses for | and ?.
    name = 'wezterm_commands', one_shot = true, until_unknown = false,
    timeout_milliseconds = 2000, prevent_fallback = false,
  }),
}

config.keys = {
  key('Enter', 'ALT', act.ToggleFullScreen, 'fullscreen'),
  bindings.toggle,
}
-- APP clipboard entries are added after local overrides so their options apply.

-- WEZ enables an explicit outer-terminal keymap. Plain F12 is deliberately
-- absent: it reaches Zellij in both modes. Ordinary Escape is also unbound.
-- Unmatched keys fall through to the application; WEZ is not a typing lock.
local wez_keys = {
  bindings.prefix,
  bindings.tab_bar,
  key('F', 'CTRL|SHIFT', act.Search 'CurrentSelectionOrEmptyString', 'tools'),
  key('P', 'CTRL|SHIFT', act.ActivateCommandPalette, 'tools'),
  key('R', 'CTRL|SHIFT', act.ReloadConfiguration, 'config'),
  key('L', 'CTRL|SHIFT', act.ShowDebugOverlay, 'config'),
  -- Physical positions keep Shift+number/symbol chords from becoming !/)/_
  -- before matching. Labels refer to the usual number row and +/- positions.
  key('phys:Equal', 'CTRL|SHIFT', act.IncreaseFontSize, 'fonts'),
  key('phys:Minus', 'CTRL|SHIFT', act.DecreaseFontSize, 'fonts'),
  key('phys:0', 'CTRL|SHIFT', act.ResetFontSize, 'fonts'),
  key('T', 'CTRL|SHIFT', open_launch_profile(), 'tabs'),
  key('N', 'CTRL|SHIFT', act.SpawnWindow, 'tabs'),
  key('W', 'CTRL|SHIFT', act.CloseCurrentTab { confirm = true }, 'tabs'),
  key('Tab', 'CTRL', act.ActivateTabRelative(1), 'cycle'),
  key('Tab', 'CTRL|SHIFT', act.ActivateTabRelative(-1), 'cycle'),
  key('Tab', 'SHIFT', switch_tab_by_name(), 'switch'),
  key('PageUp', 'SHIFT', act.ScrollByPage(-1), 'scroll'),
  key('PageDown', 'SHIFT', act.ScrollByPage(1), 'scroll'),
}
-- Direct number shortcuts start at 1. ActivateTab takes a zero-based index
-- and treats -1 as the last tab. The macOS Cmd shortcuts use the same mapping.
local function add_tab_shortcuts(mods, group)
  for index = 1, 9 do
    local target = index == 9 and -1 or index - 1
    table.insert(wez_keys, key('phys:' .. index, mods, act.ActivateTab(target), group))
  end
end
add_tab_shortcuts('CTRL|SHIFT', 'numbers')

-- Clipboard shortcuts are always available in WEZ, even when disabled in APP.
add_clipboard_bindings(wez_keys, true, true, true)

-- Other macOS Cmd equivalents are explicit WEZ-only bindings.
-- OS-owned shortcuts/menu actions remain OS-controlled.
if is_macos then
  for _, binding in ipairs {
    key('f', 'SUPER', act.Search 'CurrentSelectionOrEmptyString', 'mac_clipboard'),
    key('p', 'SUPER|SHIFT', act.ActivateCommandPalette, 'mac_tools'),
    key('r', 'SUPER', act.ReloadConfiguration, 'mac_tools'),
    key('phys:Equal', 'SUPER', act.IncreaseFontSize, 'mac_fonts'),
    key('phys:Equal', 'SUPER|SHIFT', act.IncreaseFontSize),
    key('phys:Minus', 'SUPER', act.DecreaseFontSize, 'mac_fonts'),
    key('phys:0', 'SUPER', act.ResetFontSize, 'mac_fonts'),
    key('t', 'SUPER', open_launch_profile(), 'mac_tabs'),
    key('n', 'SUPER', act.SpawnWindow, 'mac_tabs'),
    key('w', 'SUPER', act.CloseCurrentTab { confirm = true }, 'mac_tabs'),
  } do
    table.insert(wez_keys, binding)
  end
  add_tab_shortcuts('SUPER', 'mac_numbers')
end

-- The prompt returns asynchronously. Target the pane that opened it, even
-- if another tab has focus by then. A closed pane has no tab to rename.
local function rename_tab(_, pane, title)
  if title == nil then return end -- Cancel. An empty title restores automatic naming.
  local tab = pane:tab()
  if tab then tab:set_title(title) end
end

-- Allocate the callback once, before any private callbacks, so prompts can
-- survive reloads. Stable brief labels preserve WezTerm's palette history.
local palette_entries = {
  { brief = 'Toggle bottom tab bar', action = act.EmitEvent 'toggle-tab-bar' },
  { brief = 'Show WEZ shortcuts', action = act.EmitEvent 'show-wez-shortcuts' },
  { brief = 'Switch tab by name', action = switch_tab_by_name() },
  { brief = 'Switch workspace by name', action = act.ShowLauncherArgs { flags = 'FUZZY|WORKSPACES' } },
  { brief = 'Open launch profile', action = open_launch_profile() },
  {
    brief = 'Split pane to the left',
    action = act.SplitPane { direction = 'Left', command = { domain = 'CurrentPaneDomain' } },
  },
  {
    brief = 'Split pane above',
    action = act.SplitPane { direction = 'Up', command = { domain = 'CurrentPaneDomain' } },
  },
  {
    brief = 'Rename tab',
    action = act.PromptInputLine {
      description = 'Enter a tab title (empty restores automatic naming, Ctrl+C cancels)',
      action = wezterm.action_callback(rename_tab),
    },
  },
}
wezterm.on('augment-command-palette', function()
  return palette_entries
end)

-- A one-shot command prefix exists only in WEZ mode. It returns to WEZ after
-- one action or 2 seconds. An unknown key cancels the prefix and follows the
-- normal WEZ routing. Escape cancels it AND sends one literal Escape onward.
-- There is no automatic switch based on a process name or Zellij's lock state.
local commands = {
  key('Escape', 'NONE', act.SendKey { key = 'Escape', mods = 'NONE' }, 'escape'),
  -- Fast path for the domain's default program. Ctrl+Shift+T offers profiles.
  key('c', 'NONE', act.SpawnTab 'CurrentPaneDomain', 'new_tab'),
  key('x', 'NONE', act.CloseCurrentPane { confirm = true }, 'close'),
  key('b', 'NONE', act.ActivateTabRelative(-1), 'cycle_prefix'),
  key('n', 'NONE', act.ActivateTabRelative(1), 'cycle_prefix'),
  key('|', 'SHIFT', act.SplitHorizontal { domain = 'CurrentPaneDomain' }, 'split'),
  key('-', 'NONE', act.SplitVertical { domain = 'CurrentPaneDomain' }, 'split'),
  key('h', 'NONE', act.ActivatePaneDirection 'Left', 'focus'),
  key('j', 'NONE', act.ActivatePaneDirection 'Down', 'focus'),
  key('k', 'NONE', act.ActivatePaneDirection 'Up', 'focus'),
  key('l', 'NONE', act.ActivatePaneDirection 'Right', 'focus'),
  key('LeftArrow', 'NONE', act.AdjustPaneSize { 'Left', 5 }, 'resize'),
  key('RightArrow', 'NONE', act.AdjustPaneSize { 'Right', 5 }, 'resize'),
  key('DownArrow', 'NONE', act.AdjustPaneSize { 'Down', 5 }, 'resize'),
  key('UpArrow', 'NONE', act.AdjustPaneSize { 'Up', 5 }, 'resize'),
  key('z', 'NONE', act.TogglePaneZoomState, 'zoom'),
  key('f', 'NONE', act.PaneSelect, 'select'),
  key('p', 'NONE', act.ShowLauncherArgs { flags = 'LAUNCH_MENU_ITEMS|TABS|WORKSPACES' }, 'launcher'),
  key('w', 'NONE', act.ShowLauncherArgs { flags = 'WORKSPACES' }, 'workspace'),
  key('r', 'NONE', act.ReloadConfiguration, 'reload'),
  key('s', 'NONE', act.Search 'CurrentSelectionOrEmptyString', 'search'),
  key('[', 'NONE', act.ActivateCopyMode, 'search'),
  key('?', 'SHIFT', act.ActivateCommandPalette, 'palette'),
}
-- After the prefix, each digit matches the index displayed in the tab bar.
for index = 0, 9 do
  table.insert(commands, key(tostring(index), 'NONE', act.ActivateTab(index), 'indices'))
end
config.key_tables = { wezterm = wez_keys, wezterm_commands = commands }

-- Render compact sequences, e.g. Ctrl+Shift+T / N / W. Prefix symbols
-- already include Shift on the keyboard, so display the symbol itself.
local key_labels = { [' '] = 'Space', ['phys:Equal'] = '=', ['phys:Minus'] = '-' }
local mod_labels = { CTRL = 'Ctrl', SHIFT = 'Shift', SUPER = 'Cmd', ALT = 'Alt' }
local function chord(binding, previous, raw_mods)
  local name = key_labels[binding.key] or binding.key:gsub('^phys:', '')
  local mods = binding.mods or 'NONE'
  if mods == 'NONE' or (mods == 'SHIFT' and name:match('^%p$')) then return name end
  if not raw_mods then name = name:gsub('^%l$', string.upper) end
  if mods == previous then return name end
  if not raw_mods then mods = mods:gsub('%u+', mod_labels) end
  return mods:gsub('|', '+') .. '+' .. name
end

local function group_label(group, separator)
  local labels, previous = {}, nil
  for _, binding in ipairs(groups[group]) do
    table.insert(labels, chord(binding, previous))
    previous = binding.mods
  end
  return table.concat(labels, separator or ' / ')
end

local function number_label(group)
  local keys = groups[group]
  -- Collapse only a consecutive range. A remapped digit needs its own label.
  local first = group == 'indices' and 0 or 1
  for i, binding in ipairs(keys) do
    if binding.key:gsub('^phys:', '') ~= tostring(i - 1 + first)
        or binding.mods ~= keys[1].mods then return group_label(group) end
  end
  if first == 0 then return chord(keys[1]) .. '..' .. chord(keys[#keys]) end
  return chord(keys[1]) .. '..' .. chord(keys[8], keys[1].mods) .. ' / ' .. chord(keys[9], keys[1].mods)
end

local hints = {}
local function build_reference()
  local choices = {}
  local function row(keys, description)
    table.insert(choices, { label = keys .. '   ' .. description })
  end
  row(chord(bindings.toggle, nil, true), 'Toggle APP / WEZ')
  row(chord(bindings.tab_bar, nil, true), 'Toggle bottom tab bar')
  row(chord(bindings.prefix, nil, true), 'Prefix (release, then press one key within 2s)')
  row(group_label('switch'), 'Switch tab by name')
  row(group_label('cycle'), 'Next / previous tab')
  row(number_label('numbers'), 'Tab 1..8 / last tab')
  row(group_label('tabs'), 'Launch profile / new window / close tab')
  row(group_label('clipboard'), 'Copy / paste')
  row(group_label('tools'), 'Find / command palette')
  row(group_label('config'), 'Reload / debug overlay')
  row(group_label('fonts'), 'Larger / smaller / reset font')
  row(group_label('scroll'), 'Scroll history')
  if is_macos then
    row(number_label('mac_numbers'), 'Tab 1..8 / last tab')
    row(group_label('mac_tabs'), 'Launch profile / new window / close tab')
    row(group_label('mac_clipboard'), 'Copy / paste / find')
    row(group_label('mac_tools'), 'Command palette / reload')
    row(group_label('mac_fonts'), 'Larger / smaller / reset font')
  end
  row(group_label('fullscreen'), 'Toggle fullscreen')

  local function prefix(keys, description) row('Prefix  ' .. keys, description) end
  local new_tab, launcher, palette = group_label('new_tab'), group_label('launcher'), group_label('palette')
  local resize = group_label('resize')
  if resize == 'LeftArrow / RightArrow / DownArrow / UpArrow' then resize = 'arrows' end
  prefix(new_tab .. ' / ' .. group_label('cycle_prefix'), 'New default tab / previous / next')
  prefix(number_label('indices'), 'Tab index during CMD (0 is first)')
  prefix(group_label('split'), 'Split right / below')
  prefix(group_label('focus', ' ') .. ' / ' .. resize, 'Focus / resize pane')
  prefix(group_label('select') .. ' / ' .. group_label('zoom') .. ' / ' .. group_label('close'),
    'Select / zoom / close pane')
  prefix(launcher .. ' / ' .. group_label('workspace'), 'Launcher / workspaces')
  prefix(group_label('search'), 'Search / copy mode')
  prefix(palette .. ' / ' .. group_label('reload'), 'Command palette / reload')
  prefix(group_label('escape'), 'Cancel and send Escape to application')

  -- Build the longest hint first. UTF-8 remaps can occupy multiple cells.
  local function hint(text)
    table.insert(hints, { text = text, width = wezterm.column_width(text) })
  end
  local start = ' ' .. new_tab .. ' Tab   '
  local finish = launcher .. ' Launcher   ' .. palette .. ' Palette '
  hint(start .. chord(groups.split[1]) .. ' Right   ' .. chord(groups.split[2]) .. ' Below   '
    .. group_label('focus', '') .. ' Focus   ' .. finish)
  hint(start .. group_label('split') .. ' Split   ' .. finish)
  hint(start .. palette .. ' Palette ')

  return act.InputSelector {
    title = 'WEZ shortcuts', choices = choices, fuzzy = true,
    fuzzy_description = 'WEZ shortcuts (Esc closes) > ',
    action = act.EmitEvent 'dismiss-wez-shortcuts',
  }
end

-- InputSelector requires a callback even for a read-only list.
wezterm.on('dismiss-wez-shortcuts', function() end)

-- Status and titles ---------------------------------------------------------
-- These are per Lua configuration, not per window. Keep IDs and scalar data,
-- never window or pane handles. A fixed FIFO bounds memory after tabs close.
local function bounded_cache(limit)
  local entries, slots, next_slot = {}, {}, 1
  local function put(id, value)
    if not entries[id] then
      local old = slots[next_slot]
      if old then entries[old] = nil end
      slots[next_slot] = id
      next_slot = next_slot % limit + 1
    end
    entries[id] = value
    return value
  end
  return entries, put
end

local windows, save_window = bounded_cache(64)
local titles, save_title = bounded_cache(256)
local modes = {
  app = { label = 'APP' },
  wezterm = { label = 'WEZ' },
  wezterm_commands = { label = 'CMD', ansi = 4, fallback = '#eed49f', prefix = true },
  copy_mode = { label = 'COPY', ansi = 3, fallback = '#a6da95' },
  search_mode = { label = 'FIND', ansi = 7, fallback = '#91d7e3' },
}
local badge_width, button_width = 6, 4
local min_tab_width, max_workspace_width = 12, 20

local function format_badges(palette)
  local fg, bg = palette.foreground or '#cad3f5', palette.background or '#24273a'
  local tab = (palette.tab_bar or {}).active_tab or {}
  local ansi = palette.ansi or {}
  local dark, light = wezterm.color.parse('#000000'), wezterm.color.parse('#ffffff')
  local formatted = {}
  for _, mode in pairs(modes) do
    local foreground, background = fg, bg
    if mode == modes.wezterm then
      foreground, background = tab.fg_color or bg, tab.bg_color or fg
    elseif mode.ansi then
      -- Keep accents readable on both dark and light themes.
      background = ansi[mode.ansi] or mode.fallback
      local fill = wezterm.color.parse(background)
      foreground = fill:contrast_ratio(dark) > fill:contrast_ratio(light) and '#000000' or '#ffffff'
    end
    formatted[mode] = wezterm.format {
      { Background = { Color = background } },
      { Foreground = { Color = foreground } },
      { Attribute = { Intensity = 'Bold' } },
      { Text = wezterm.pad_right(' ' .. mode.label, badge_width) },
    }
  end
  return formatted
end

-- Optional private formatters receive the same inputs as the shared formatters.
local ui = {}
local function status_detail(mode, workspace, available)
  if mode.prefix then
    for _, hint in ipairs(hints) do
      if hint.width <= available then return hint.text end
    end
  elseif workspace and available >= 8 then
    local name = plain_text(workspace)
    local width = math.min(available - 4, max_workspace_width)
    if wezterm.column_width(name) > width then
      name = wezterm.truncate_right(name, width - 1) .. '…'
    end
    return ' [' .. name .. '] '
  end
  return ''
end

-- All layout arithmetic is in terminal cells. The retro bar fits the tabs
-- before it accounts for the two status fields, so reserve their space here.
local function layout(cols, count, mode, workspace)
  local room = math.max(0, cols - badge_width - button_width)
  local available = math.max(0, room - min_tab_width * count)
  local detail = status_detail(mode, workspace, available)
  if ui.right_status then
    local custom = ui.right_status(mode.label, workspace, available, detail)
    detail = wezterm.truncate_right(plain_text(custom), available)
  end
  return detail, room - wezterm.column_width(detail)
end

local function bar_hidden(effective, count)
  return effective.enable_tab_bar == false or (effective.hide_tab_bar_if_only_one_tab and count == 1)
end

local function update_layout(id, state)
  if bar_hidden(state, state.count) then
    state.detail, state.cols = '', nil
    return
  end
  -- active_key_table() can yield while the window closes. Resolve the ID
  -- once we resume. All reads below are synchronous mux snapshots.
  local exists, mux = pcall(wezterm.mux.get_window, id)
  if not exists then return end
  local tab = mux:active_tab()
  if not tab then return end
  local cols, workspace = tab:get_size().cols, mux:get_workspace()
  if workspace == state.default_workspace then workspace = nil end
  -- The window title event supplies the count even when the bar is hidden.
  -- Only a cold start before the first title event needs to enumerate tabs.
  local count = state.count or #mux:tabs()
  state.count = count
  if state.cols == cols and state.layout_count == count
      and state.workspace == workspace and state.layout_mode == state.mode then return end
  state.detail, state.tab_space = layout(cols, count, state.mode, workspace)
  state.cols, state.layout_count = cols, count
  state.workspace, state.layout_mode = workspace, state.mode
end

-- Compare the actual input strings. A shell can change directory without
-- changing its title or pane ID. Cache neither URL userdata nor a clipped name.
local function cached_name(tab, pane, generation)
  local manual = tab.tab_title
  local title = manual == '' and pane and pane.title or ''
  local cwd = manual == '' and pane and pane.current_working_dir or nil
  local path = file_path(cwd)
  local cached = titles[tab.tab_id]
  local pane_id = pane and pane.pane_id
  if cached and cached.generation == generation and cached.pane == pane_id and cached.manual == manual
      and cached.title == title and cached.path == path then
    return cached.name, cached.width
  end
  local name = tab_name(manual, title, path)
  local width = wezterm.column_width(name)
  -- Don't retain arbitrarily large application-supplied strings.
  if #manual + #title + #(path or '') <= 4096 then
    save_title(tab.tab_id, {
      generation = generation, pane = pane_id, manual = manual, title = title,
      path = path, name = name, width = width,
    })
  end
  return name, width
end

-- Both formatters run synchronously. Read the mode from the last status
-- event because calling async window methods here would block the GUI.
local function format_tab(tab, tabs, panes, effective, hover, max_width)
  if bar_hidden(effective, #tabs) then return '' end
  if ui.tab_title then return ui.tab_title(tab, tabs, panes, effective, hover, max_width) end
  local state = windows[tab.window_id]
  if state and state.tab_space and #tabs > 0 then
    max_width = math.min(max_width, math.max(1, math.floor(state.tab_space / #tabs)))
  end
  local index = tab.tab_index + (state and state.mode.prefix and 0 or 1)
  local prefix = effective.show_tab_index_in_tab_bar and (index .. ': ') or ''
  -- This prefix is ASCII. Skip even the directory lookup if only digits fit.
  if max_width <= #prefix then return prefix:sub(1, max_width) end
  local padding = max_width >= 8 and not effective.use_fancy_tab_bar and ' ' or ''
  local name, width = cached_name(tab, tab.active_pane, state and state.generation)
  local label = padding .. prefix .. name .. padding
  if #prefix + 2 * #padding + width <= max_width then return label end
  return wezterm.truncate_right(label, max_width)
end

local function format_window(tab, pane, tabs, panes, effective)
  if not tab or not pane then return end
  local state = windows[tab.window_id]
  if state then state.count = #tabs end
  if ui.window_title then return ui.window_title(tab, pane, tabs, panes, effective) end
  if not bar_hidden(effective, #tabs) then return end
  local mode = state and state.mode or modes.app
  local zoom = pane.is_zoomed and '[Z] ' or ''
  local position = #tabs > 1 and string.format('[%d/%d] ', tab.tab_index + 1, #tabs) or ''
  local name = tab.tab_title ~= '' and tab.tab_title or pane.title
  return '[' .. mode.label .. '] ' .. zoom .. position .. plain_text(name)
end
wezterm.on('format-tab-title', format_tab)
wezterm.on('format-window-title', format_window)

local function update_status(window, reload)
  local id = window:window_id()
  local state = windows[id]
  if reload or not state then
    -- Retain the displayed mode while effective_config yields. Replacing
    -- the entry also isolates any in-flight read of the old palette.
    state = save_window(id, {
      generation = {}, -- Invalidate this window's cached names on their next use.
      mode = state and state.mode or modes.app,
      count = state and state.count,
      published = state and state.published,
    })
  end
  if not state.formatted then
    local effective = window:effective_config()
    state.formatted = format_badges(effective.resolved_palette)
    state.default_workspace = effective.default_workspace or 'default'
    state.enable_tab_bar = effective.enable_tab_bar
    state.hide_tab_bar_if_only_one_tab = effective.hide_tab_bar_if_only_one_tab
  end
  local name = window:active_key_table()
  -- A reload that took over while we yielded owns the next write.
  if windows[id] and windows[id] ~= state then return end
  state.mode = modes[name] or (name and modes.wezterm or modes.app)
  update_layout(id, state)
  -- WezTerm 20240203 schedules the next poll even for an unchanged left
  -- status. Keep that heartbeat so the prefix can time out on a quiet window.
  window:set_left_status(state.formatted[state.mode])
  local detail = state.detail or ''
  if detail ~= state.published then
    window:set_right_status(detail)
    state.published = detail
  end
end
wezterm.on('update-status', function(window) update_status(window, false) end)
wezterm.on('window-config-reloaded', function(window) update_status(window, true) end)

-- Optional private overrides -----------------------------------------------
-- Keep the option names for validation even if a profile deletes a field.
local app_shortcuts = {}
for name, default in pairs(app_shortcut_defaults) do
  app_shortcuts[name] = default
end

local function apply_local_profile(path)
  wezterm.add_to_config_reload_watch_list(path)
  -- Load source only from the active configuration directory. Lua's text
  -- loader handles UTF-8 BOMs and reports syntax errors with the filename.
  local chunk, load_error = loadfile(path, 't')
  if not chunk then
    -- loadfile omits errno. Only a missing profile (ENOENT) is optional.
    local file, read_error, code = io.open(path, 'r')
    if code == 2 then return end
    if not file then error('Cannot read wezterm.local.lua: ' .. tostring(read_error)) end
    file:close()
    error(load_error, 0)
  end

  local apply_local = chunk()
  assert(type(apply_local) == 'function', 'wezterm.local.lua must return function(config, wezterm)')
  apply_local(config, wezterm, app_shortcuts, bindings, ui)
end
apply_local_profile(wezterm.config_dir .. '/wezterm.local.lua')

for name, value in pairs(ui) do
  assert(name == 'tab_title' or name == 'window_title' or name == 'right_status',
    'Unknown ui option: ' .. tostring(name))
  assert(type(value) == 'function', 'ui.' .. name .. ' must be a function')
end

local reference = build_reference()
wezterm.on('show-wez-shortcuts', function(window, pane)
  window:perform_action(reference, pane)
end)

-- Give the picker a usable choice when neither the platform nor the local
-- file supplies a profile. Omitted args use the domain's default program.
if not config.launch_menu or #config.launch_menu == 0 then
  config.launch_menu = { { label = 'Default shell', domain = 'CurrentPaneDomain' } }
end

-- Catch legacy local-template overrides that would silently defeat APP mode.
assert(config.leader == nil,
  'Remove config.leader from wezterm.local.lua; use the WEZ command key table instead')
assert(config.disable_default_key_bindings == true,
  'APP routing requires disable_default_key_bindings = true; add keys to the WEZ table')

-- Validate both missing options and misspellings before generating bindings.
for name in pairs(app_shortcut_defaults) do
  assert(type(app_shortcuts[name]) == 'boolean',
    'app_shortcuts.' .. name .. ' must be true or false')
end
for name in pairs(app_shortcuts) do
  assert(app_shortcut_defaults[name] ~= nil,
    'Unknown app_shortcuts option: ' .. tostring(name))
end
if app_shortcuts.enabled then
  -- WezTerm resolves duplicate chords in declaration order: the last wins.
  -- Put generated defaults first so explicit local bindings take precedence,
  -- including WezTerm's own modifier aliases and Shift normalization rules.
  local keys = {}
  add_clipboard_bindings(keys, app_shortcuts.copy, app_shortcuts.paste)
  for _, binding in ipairs(config.keys) do table.insert(keys, binding) end
  config.keys = keys
end

return config
