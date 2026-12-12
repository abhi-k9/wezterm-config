-- WezTerm evaluates this file on startup and reload. The builder checks
-- config fields against WezTerm's schema. Event callbacks run later in the GUI.
local wezterm = require 'wezterm'
local act = wezterm.action
local config = wezterm.config_builder()
local is_windows = wezterm.target_triple:find('windows') ~= nil
local is_macos = wezterm.target_triple:find('apple') ~= nil

-- Shared settings for Linux, Windows, and macOS.
-- Edit these values directly, or override them in wezterm.local.lua beside
-- the installed config. The repository's local file is a tracked public
-- example; keep private overrides in the installed copy outside this checkout.
-- The local function receives the shared defaults and key tables. Once it
-- returns, fill an empty launch menu and apply its APP clipboard preferences.
-- Reference: https://wezterm.org/config/files.html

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
-- Transparency needs compositor support. Text remains opaque; background blur
-- is a separate OS feature. Do not force a renderer (OpenGL/WebGpu) globally:
-- leaving front_end unset lets WezTerm use its default across different GPUs.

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

-- Optional colored frame. Units can be pixels, points, or fractions of a cell.
-- Uncomment if your platform/window manager supports client-side borders.
-- config.window_frame = {
--   border_left_width = '0.4cell', border_right_width = '0.4cell',
--   border_top_height = '0.15cell', border_bottom_height = '0.15cell',
--   border_left_color = '#b7bdf8', border_right_color = '#b7bdf8',
--   border_top_color = '#b7bdf8', border_bottom_color = '#b7bdf8',
-- }

-- Tabs ---------------------------------------------------------------------
config.enable_tab_bar = true
config.hide_tab_bar_if_only_one_tab = false
config.tab_bar_at_bottom = true
config.use_fancy_tab_bar = false -- Retro bar; keep visible for the APP/WEZ badge.
config.show_new_tab_button_in_tab_bar = true
config.tab_max_width = 24 -- Maximum title width in cells for the retro tab bar.
config.tab_and_split_indices_are_zero_based = true -- First tab displays as 0.
-- In WEZ mode, Ctrl+Shift+Space then 0 selects the first outer tab, 1 the
-- second, etc. Direct Ctrl+Shift+1..8 selects the first eight tabs; 9 the last.
-- These commands address WezTerm tabs, not tabs within Zellij.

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
-- Leave default_prog and default_cwd UNSET. WezTerm chooses its platform
-- default shell and new tabs/splits can inherit the active pane's directory.
-- This avoids requiring cmd.exe, PowerShell, bash, or zsh on every machine.
-- To choose a shell locally, set e.g. config.default_prog = { '/bin/zsh', '-l' }
-- in wezterm.local.lua. On Windows an example is { 'pwsh.exe', '-NoLogo' },
-- but PowerShell 7 must be installed before selecting that executable.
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

local function key(key_name, mods, action)
  return { key = key_name, mods = mods, action = action }
end

-- Both modes use the same host clipboard actions. Each caller supplies its
-- own binding list so the local APP switches can be applied independently.
local function add_clipboard_bindings(keys, enable_copy, enable_paste)
  if enable_copy then
    table.insert(keys, key('C', 'CTRL|SHIFT', act.CopyTo 'Clipboard'))
    if is_macos then table.insert(keys, key('c', 'SUPER', act.CopyTo 'Clipboard')) end
  end
  if enable_paste then
    table.insert(keys, key('V', 'CTRL|SHIFT', act.PasteFrom 'Clipboard'))
    if is_macos then table.insert(keys, key('v', 'SUPER', act.PasteFrom 'Clipboard')) end
  end
end

-- APP is represented by an empty key-table stack. Entering WEZ pushes a
-- persistent table onto the current window's stack. Named tables fall
-- through to the global fullscreen, toggle, and enabled APP clipboard shortcuts.
-- Clearing the stack also exits a pending command prefix. CopyMode Close is
-- harmless outside the copy/search UI and releases that UI when returning APP.
wezterm.on('toggle-input-mode', function(window, pane)
  if window:active_key_table() then
    window:perform_action(act.Multiple {
      act.CopyMode 'Close',
      act.ClearKeyTableStack,
    }, pane)
  else
    window:perform_action(act.ActivateKeyTable {
      name = 'wezterm', one_shot = false, until_unknown = false,
      prevent_fallback = false,
    }, pane)
  end
end)

-- Give private profiles references to the actual bindings. A profile can edit
-- the key and modifiers by name, even if it also inserts other shortcuts.
local bindings = {
  toggle = key('F12', 'CTRL|SHIFT', act.EmitEvent 'toggle-input-mode'),
  -- A literal space matches the mapped character across keyboard backends.
  prefix = key(' ', 'CTRL|SHIFT', act.ActivateKeyTable {
    -- one_shot consumes one command. Allow modifier presses for | and ?.
    name = 'wezterm_commands', one_shot = true, until_unknown = false,
    timeout_milliseconds = 2000, prevent_fallback = false,
  }),
}

config.keys = {
  key('Enter', 'ALT', act.ToggleFullScreen),
  bindings.toggle,
}
-- APP clipboard entries are added after local overrides so their options apply.

-- WEZ enables an explicit outer-terminal keymap. Plain F12 is deliberately
-- absent: it reaches Zellij in both modes. Ordinary Escape is also unbound.
-- Unmatched keys fall through to the application; WEZ is not a typing lock.
local wez_keys = {
  bindings.prefix,
  key('F', 'CTRL|SHIFT', act.Search 'CurrentSelectionOrEmptyString'),
  key('P', 'CTRL|SHIFT', act.ActivateCommandPalette),
  key('R', 'CTRL|SHIFT', act.ReloadConfiguration),
  key('L', 'CTRL|SHIFT', act.ShowDebugOverlay),
  -- Physical positions keep Shift+number/symbol chords from becoming !/)/_
  -- before matching. Labels refer to the usual number row and +/- positions.
  key('phys:Equal', 'CTRL|SHIFT', act.IncreaseFontSize),
  key('phys:Minus', 'CTRL|SHIFT', act.DecreaseFontSize),
  key('phys:0', 'CTRL|SHIFT', act.ResetFontSize),
  key('T', 'CTRL|SHIFT', open_launch_profile()),
  key('N', 'CTRL|SHIFT', act.SpawnWindow),
  key('W', 'CTRL|SHIFT', act.CloseCurrentTab { confirm = true }),
  key('Tab', 'CTRL', act.ActivateTabRelative(1)),
  key('Tab', 'CTRL|SHIFT', act.ActivateTabRelative(-1)),
  key('PageUp', 'SHIFT', act.ScrollByPage(-1)),
  key('PageDown', 'SHIFT', act.ScrollByPage(1)),
}
-- Direct number shortcuts start at 1. ActivateTab takes a zero-based index
-- and treats -1 as the last tab. The macOS Cmd shortcuts use the same mapping.
local function add_tab_shortcuts(mods)
  for index = 1, 9 do
    local target = index == 9 and -1 or index - 1
    table.insert(wez_keys, key('phys:' .. index, mods, act.ActivateTab(target)))
  end
end
add_tab_shortcuts('CTRL|SHIFT')

-- Clipboard shortcuts are always available in WEZ, even when disabled in APP.
add_clipboard_bindings(wez_keys, true, true)

-- Other macOS Cmd equivalents are explicit WEZ-only bindings.
-- OS-owned shortcuts/menu actions remain OS-controlled.
if is_macos then
  for _, binding in ipairs {
    key('f', 'SUPER', act.Search 'CurrentSelectionOrEmptyString'),
    key('p', 'SUPER|SHIFT', act.ActivateCommandPalette),
    key('r', 'SUPER', act.ReloadConfiguration),
    key('phys:Equal', 'SUPER', act.IncreaseFontSize),
    key('phys:Equal', 'SUPER|SHIFT', act.IncreaseFontSize),
    key('phys:Minus', 'SUPER', act.DecreaseFontSize),
    key('phys:0', 'SUPER', act.ResetFontSize),
    key('t', 'SUPER', open_launch_profile()),
    key('n', 'SUPER', act.SpawnWindow),
    key('w', 'SUPER', act.CloseCurrentTab { confirm = true }),
  } do
    table.insert(wez_keys, binding)
  end
  add_tab_shortcuts('SUPER')
end

-- Each action_callback allocates a new event ID. Register it once at config
-- load so an open prompt has a handler after reload, even before the palette
-- opens again. Stable brief labels preserve WezTerm's palette history.
local palette_entries = {
  { brief = 'Switch tab by name', action = act.ShowLauncherArgs { flags = 'FUZZY|TABS' } },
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
      action = wezterm.action_callback(function(window, pane, title)
        -- Cancellation supplies nil. An empty string resets the title.
        if title ~= nil then window:active_tab():set_title(title) end
      end),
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
  key('Escape', 'NONE', act.SendKey { key = 'Escape', mods = 'NONE' }),
  -- Fast path for the domain's default program. Ctrl+Shift+T offers profiles.
  key('c', 'NONE', act.SpawnTab 'CurrentPaneDomain'),
  key('x', 'NONE', act.CloseCurrentPane { confirm = true }),
  key('b', 'NONE', act.ActivateTabRelative(-1)),
  key('n', 'NONE', act.ActivateTabRelative(1)),
  key('|', 'SHIFT', act.SplitHorizontal { domain = 'CurrentPaneDomain' }),
  key('-', 'NONE', act.SplitVertical { domain = 'CurrentPaneDomain' }),
  key('h', 'NONE', act.ActivatePaneDirection 'Left'),
  key('j', 'NONE', act.ActivatePaneDirection 'Down'),
  key('k', 'NONE', act.ActivatePaneDirection 'Up'),
  key('l', 'NONE', act.ActivatePaneDirection 'Right'),
  key('LeftArrow', 'NONE', act.AdjustPaneSize { 'Left', 5 }),
  key('RightArrow', 'NONE', act.AdjustPaneSize { 'Right', 5 }),
  key('DownArrow', 'NONE', act.AdjustPaneSize { 'Down', 5 }),
  key('UpArrow', 'NONE', act.AdjustPaneSize { 'Up', 5 }),
  key('z', 'NONE', act.TogglePaneZoomState),
  key('f', 'NONE', act.PaneSelect),
  key('p', 'NONE', act.ShowLauncherArgs { flags = 'LAUNCH_MENU_ITEMS|TABS|WORKSPACES' }),
  key('w', 'NONE', act.ShowLauncherArgs { flags = 'WORKSPACES' }),
  key('r', 'NONE', act.ReloadConfiguration),
  key('s', 'NONE', act.Search 'CurrentSelectionOrEmptyString'),
  key('[', 'NONE', act.ActivateCopyMode),
  key('?', 'SHIFT', act.ActivateCommandPalette),
}
-- After the prefix, each digit matches the index displayed in the tab bar.
for index = 0, 9 do
  table.insert(commands, key(tostring(index), 'NONE', act.ActivateTab(index)))
end
config.key_tables = { wezterm = wez_keys, wezterm_commands = commands }

-- Visible per-window input state. Only read the full effective config when
-- filling the cache or after a config/override change. A quiet window reuses
-- the prepared text instead of rebuilding the palette and ANSI formatting.
-- Bound the cache so closed windows cannot accumulate entries indefinitely.
local badge_cache, badge_slots, next_badge_slot = {}, {}, 1
local badge_cache_limit = 64
local function format_badges(palette)
  local tab = (palette.tab_bar or {}).active_tab or {}
  local foreground = palette.foreground or '#cad3f5'
  local background = palette.background or '#24273a'
  local formatted = {}
  for _, label in ipairs { ' APP ', ' WEZ ', ' WEZ · CMD ' } do
    local is_wez = label ~= ' APP '
    formatted[label] = wezterm.format {
      { Background = { Color = is_wez and (tab.bg_color or foreground) or background } },
      { Foreground = { Color = is_wez and (tab.fg_color or background) or foreground } },
      { Attribute = { Intensity = 'Bold' } },
      { Text = label },
    }
  end
  return formatted
end

local function update_badge(window)
  local id = window:window_id()
  local state = badge_cache[id]
  if not state then
    -- Look up windows by ID, but reuse slots in a fixed cycle. A window
    -- evicted here rebuilds its own colors on its next status update.
    local old_id = badge_slots[next_badge_slot]
    if old_id then badge_cache[old_id] = nil end
    state = {}
    badge_cache[id] = state
    badge_slots[next_badge_slot] = id
    next_badge_slot = next_badge_slot % badge_cache_limit + 1
  end

  local name = window:active_key_table()
  -- active_key_table also reports copy_mode/search_mode while their UI owns
  -- input. Keep the badge WEZ there, instead of misleadingly showing APP.
  local mode = name == 'wezterm_commands' and ' WEZ · CMD ' or (name and ' WEZ ' or ' APP ')
  if not state.formatted then
    state.formatted = format_badges(window:effective_config().resolved_palette)
  end
  state.text = state.formatted[mode]
  -- GUI calls can yield. Prefer a newer badge if a reload replaced this entry
  -- while we were reading its palette. Never publish the old palette back into
  -- the cache. An evicted entry can still submit text to keep polling alive.
  local current = badge_cache[id]
  -- WezTerm 20240203 schedules the next status poll through this call, including
  -- when text is unchanged. Keep it; WezTerm itself skips redundant redraws.
  window:set_left_status((current and current.text) or state.text)
end
wezterm.on('update-status', update_badge)
-- Includes per-window set_config_overrides changes as well as file reloads.
-- Refresh immediately even if the mode itself did not change.
wezterm.on('window-config-reloaded', function(window)
  local id = window:window_id()
  if badge_cache[id] then badge_cache[id] = {} end
  update_badge(window)
end)

-- Optional private overrides -----------------------------------------------
-- Fixed filename beside the loaded config, on all platforms. Explicit loadfile
-- avoids accidentally finding an unrelated Lua module on package.path.
-- The checkout includes a no-op example under this name. Home installations
-- can use their own private copy or omit it entirely.
-- The local file returns a function that edits config in place. Its optional
-- arguments let it customize APP options and the toggle/prefix bindings.
-- Earlier profiles ignore the extra arguments.
-- After creating the local file for the first time, enter WEZ with
-- Ctrl+Shift+F12, then reload with Ctrl+Shift+r (Cmd+r on macOS). A new
-- local file may not be watchable until this first manual reload.
-- Preserve the defaults as the list of valid names, even if a profile deletes
-- an option or adds a misspelling.
local app_shortcuts = {}
for name, default in pairs(app_shortcut_defaults) do
  app_shortcuts[name] = default
end

local local_path = wezterm.config_dir .. '/wezterm.local.lua'
wezterm.add_to_config_reload_watch_list(local_path)
-- io.open supplies an OS error number. Only ENOENT (2) means the optional
-- profile is absent. Report read failures separately from Lua load errors.
local local_file, read_error, read_code = io.open(local_path, 'r')
if local_file then
  local_file:close()
  local chunk, load_error = loadfile(local_path)
  assert(chunk, load_error)
  local apply_local = chunk()
  assert(type(apply_local) == 'function', 'wezterm.local.lua must return function(config, wezterm)')
  apply_local(config, wezterm, app_shortcuts, bindings)
elseif read_code ~= 2 then
  error('Cannot read wezterm.local.lua: ' .. tostring(read_error))
end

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

-- Build the optional global entries only after the local file has set its
-- preferences. Keep these options outside config: unknown WezTerm fields fail
-- schema validation. Extra Lua function arguments do not break older profiles.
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
